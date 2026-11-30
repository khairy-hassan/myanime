import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/api_exception.dart';
import '../models/anime.dart';
import '../router.dart';
import '../services/anime_service.dart';
import '../services/favourites_service.dart';
import '../widgets/anime_card.dart';
import '../widgets/app_drawer.dart';
import '../widgets/message_view.dart';

/// The Kitsu "filter[status]" values the Home page can show.
enum StatusFilter {
  all('All', null),
  current('Airing', 'current'),
  upcoming('Upcoming', 'upcoming'),
  finished('Finished', 'finished');

  final String label;
  final String? apiValue;

  const StatusFilter(this.label, this.apiValue);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  final List<Anime> _animes = [];
  Set<String> _favouriteIds = {};

  var _offset = 0;
  var _hasMore = true;
  var _isLoading = false;
  String? _error; // only used when there is nothing to show yet
  var _query = '';
  var _status = StatusFilter.all;

  /// Bumped on every new first-page load (search, filter, refresh).
  /// An old response that arrives late is ignored.
  var _generation = 0;

  @override
  void initState() {
    super.initState();
    debugPrint('Home: initState');
    _favouriteIds = FavouritesService.getIds().toSet();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ───────────────────────── Loading ─────────────────────────

  /// Loads page 1. With [keepItems] (pull to refresh) the old list stays on
  /// screen until the new one arrives.
  Future<void> _loadFirstPage({bool keepItems = false}) async {
    final generation = ++_generation;
    setState(() {
      if (!keepItems) _animes.clear();
      _offset = 0;
      _hasMore = true;
      _error = null;
      _isLoading = true;
    });
    await _fetch(generation, firstPage: true);
  }

  Future<void> _loadNextPage() async {
    // No double requests, and stop at the end (no links.next).
    if (_isLoading || !_hasMore || _animes.isEmpty) return;
    setState(() => _isLoading = true);
    await _fetch(_generation, firstPage: false);
  }

  Future<void> _fetch(int generation, {required bool firstPage}) async {
    try {
      final page = await AnimeService.fetchAnime(
        offset: _offset,
        text: _query,
        status: _status.apiValue,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        if (firstPage) _animes.clear();
        _animes.addAll(page.items);
        _offset += AnimeService.pageSize;
        _hasMore = page.hasNext;
        _isLoading = false;
      });
      // If the page does not fill the screen there is nothing to scroll,
      // so check once after layout whether we should load more.
      WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
    } on ApiException catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _isLoading = false;
        if (_animes.isEmpty) _error = e.message;
      });
      if (_animes.isNotEmpty) {
        // Page 2+ (or a refresh) failed: keep the list, show a SnackBar.
        // Scrolling again calls _loadNextPage, which retries.
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) _loadNextPage();
  }

  // ───────────────────────── Search & filter ─────────────────────────

  void _onSearchChanged(String value) {
    setState(() {}); // show / hide the clear button
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 500),
      () => _search(value),
    );
  }

  void _search(String value) {
    _searchDebounce?.cancel();
    final query = value.trim();
    if (query == _query) return;
    _query = query;
    _loadFirstPage();
  }

  void _clearSearch() {
    _searchController.clear();
    _search('');
  }

  void _setStatus(StatusFilter status) {
    if (status == _status) return;
    _status = status;
    _loadFirstPage();
  }

  // ───────────────────────── Favourites ─────────────────────────

  Future<void> _toggleFavourite(Anime anime) async {
    final isFav = await FavouritesService.toggle(anime.id);
    if (!mounted) return;
    setState(() {
      isFav ? _favouriteIds.add(anime.id) : _favouriteIds.remove(anime.id);
    });
  }

  /// Part C, Test 2: Home stays alive under a pushed page, so its
  /// _favouriteIds becomes an old copy. Reading them again after pop fixes it.
  Future<void> _openFavourites() async {
    await context.push(AppRoutes.favourites);
    if (!mounted) return;
    setState(() => _favouriteIds = FavouritesService.getIds().toSet());
  }

  // ───────────────────────── UI ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MyAnime'),
        actions: [
          IconButton(
            tooltip: 'Favourites (push)',
            icon: const Icon(Icons.favorite),
            onPressed: _openFavourites,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: _onSearchChanged,
                  onSubmitted: _search,
                  decoration: InputDecoration(
                    hintText: 'Search anime',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            icon: const Icon(Icons.clear),
                            onPressed: _clearSearch,
                          ),
                    isDense: true,
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final status in StatusFilter.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(status.label),
                          selected: status == _status,
                          onSelected: (_) => _setStatus(status),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      drawer: const AppDrawer(currentRoute: AppRoutes.home),
      body: RefreshIndicator(
        onRefresh: () => _loadFirstPage(keepItems: true),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_animes.isEmpty) {
      if (_isLoading) return const Center(child: CircularProgressIndicator());
      if (_error != null) {
        return MessageView(
          message: _error!,
          icon: Icons.wifi_off,
          onRetry: _loadFirstPage,
        );
      }
      return MessageView(
        message: _query.isEmpty
            ? 'No anime found.'
            : 'No results for "$_query"',
        icon: Icons.search_off,
      );
    }

    return CustomScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(8),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              childAspectRatio: 0.52,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: _animes.length,
            itemBuilder: (context, index) {
              final anime = _animes[index];
              return AnimeCard(
                anime: anime,
                isFavourite: _favouriteIds.contains(anime.id),
                onFavouritePressed: () => _toggleFavourite(anime),
              );
            },
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : !_hasMore
                      ? Text(
                          'You reached the end',
                          style: Theme.of(context).textTheme.bodySmall,
                        )
                      : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}

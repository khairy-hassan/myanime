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

class FavPage extends StatefulWidget {
  const FavPage({super.key});

  @override
  State<FavPage> createState() => _FavPageState();
}

class _FavPageState extends State<FavPage> {
  List<Anime> _animes = [];
  var _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// ALL favourites in ONE request: GET /anime?filter[id]=1,5,11
  Future<void> _load() async {
    final ids = FavouritesService.getIds();
    if (ids.isEmpty) {
      setState(() {
        _animes = [];
        _isLoading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final animes = await AnimeService.fetchByIds(ids);
      if (!mounted) return;
      setState(() {
        _animes = animes;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _remove(Anime anime) async {
    // Remove from the screen right away, then save.
    setState(() => _animes.removeWhere((a) => a.id == anime.id));
    await FavouritesService.remove(anime.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Removed "${anime.title}" from favourites')),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favourites'),
        // Opened with context.push (Part C, Test 2): show a back button
        // instead of the drawer icon.
        leading: context.canPop() ? const BackButton() : null,
      ),
      drawer: const AppDrawer(currentRoute: AppRoutes.favourites),
      body: RefreshIndicator(onRefresh: _load, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return MessageView(message: _error!, icon: Icons.wifi_off, onRetry: _load);
    }
    if (_animes.isEmpty) {
      return const MessageView(
        message: 'No favourites yet',
        icon: Icons.favorite_border,
      );
    }
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(8),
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
          isFavourite: true,
          onFavouritePressed: () => _remove(anime),
        );
      },
    );
  }
}

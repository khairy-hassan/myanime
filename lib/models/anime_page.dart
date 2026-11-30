import 'anime.dart';

/// One page of results from GET /anime.
class AnimePage {
  final List<Anime> items;

  /// true when the response had links.next: there are more pages to load.
  final bool hasNext;

  /// meta.count: how many anime match in total (0 = no results).
  final int total;

  const AnimePage({
    required this.items,
    required this.hasNext,
    required this.total,
  });
}

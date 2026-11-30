/// One anime, built from one item of Kitsu's "data" array.
///
/// Real data is not perfect: upcoming anime have "averageRating": null,
/// "episodeCount": null, empty descriptions, and sometimes no poster.
/// So every field we read is checked, and the UI gets ready-to-show labels.
class Anime {
  final String id;
  final String title;
  final String description;
  final String? posterUrl;

  /// Kitsu sends the rating as a String, e.g. "82.31". null = not rated yet.
  final String? averageRating;

  /// Kitsu sends the episode count as a number. null = unknown yet.
  final int? episodeCount;

  const Anime({
    required this.id,
    required this.title,
    required this.description,
    required this.posterUrl,
    required this.averageRating,
    required this.episodeCount,
  });

  /// The fields this model reads. Used in fields[anime]=...
  static const apiFields =
      'canonicalTitle,description,averageRating,posterImage,episodeCount';

  String get ratingLabel => averageRating ?? 'N/A';

  String get episodesLabel =>
      episodeCount == null ? '? eps' : '$episodeCount eps';

  /// Throws [FormatException] only when the item has no usable id.
  /// Every other missing or wrong field gets a safe fallback.
  factory Anime.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Anime without an id');
    }

    final attrs = json['attributes'];
    final a = attrs is Map<String, dynamic> ? attrs : const <String, dynamic>{};

    final title = _string(a['canonicalTitle']) ?? 'Untitled';
    final description = _string(a['description']) ?? 'No description';

    String? posterUrl;
    final poster = a['posterImage'];
    if (poster is Map) {
      posterUrl = _string(poster['medium']) ??
          _string(poster['small']) ??
          _string(poster['original']);
    }

    final rating = a['averageRating'];
    final averageRating = rating is String && rating.trim().isNotEmpty
        ? rating
        : (rating is num ? rating.toString() : null);

    final episodes = a['episodeCount'];
    final episodeCount = episodes is num ? episodes.toInt() : null;

    return Anime(
      id: id,
      title: title,
      description: description,
      posterUrl: posterUrl,
      averageRating: averageRating,
      episodeCount: episodeCount,
    );
  }

  /// A non-empty trimmed String, or null.
  static String? _string(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

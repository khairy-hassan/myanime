import 'package:flutter_test/flutter_test.dart';
import 'package:myanime_1/models/anime.dart';

void main() {
  test('Anime.fromJson reads a complete item', () {
    final anime = Anime.fromJson({
      'id': '1',
      'attributes': {
        'canonicalTitle': 'Cowboy Bebop',
        'description': 'Space bounty hunters.',
        'averageRating': '82.31',
        'episodeCount': 26,
        'posterImage': {'medium': 'https://example.com/1.jpg'},
      },
    });
    expect(anime.title, 'Cowboy Bebop');
    expect(anime.ratingLabel, '82.31');
    expect(anime.episodeCount, 26);
    expect(anime.posterUrl, 'https://example.com/1.jpg');
  });

  test('Anime.fromJson survives an upcoming anime full of nulls', () {
    final anime = Anime.fromJson({
      'id': '48903',
      'attributes': {
        'canonicalTitle': null,
        'description': '',
        'averageRating': null,
        'episodeCount': null,
        'posterImage': null,
      },
    });
    expect(anime.title, 'Untitled');
    expect(anime.description, 'No description');
    expect(anime.ratingLabel, 'N/A');
    expect(anime.episodesLabel, '? eps');
    expect(anime.posterUrl, isNull);
  });

  test('Anime.fromJson survives missing attributes', () {
    final anime = Anime.fromJson({'id': '7'});
    expect(anime.id, '7');
    expect(anime.ratingLabel, 'N/A');
  });

  test('Anime.fromJson rejects an item without an id', () {
    expect(() => Anime.fromJson({'attributes': {}}), throwsFormatException);
  });
}

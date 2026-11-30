import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../models/anime.dart';
import '../models/anime_page.dart';

/// All the Kitsu anime requests of the app.
class AnimeService {
  AnimeService._();

  /// The maximum page size Kitsu allows. 25 would give a 400:
  /// "Limit exceeds maximum page size of 20."
  static const pageSize = 20;

  static Dio get _dio => ApiClient.dio;

  /// GET /anime with pagination, optional text search and status filter.
  static Future<AnimePage> fetchAnime({
    int offset = 0,
    String? text,
    String? status,
  }) async {
    final query = <String, dynamic>{
      'page[limit]': pageSize,
      'page[offset]': offset,
      'fields[anime]': Anime.apiFields,
      if (text != null && text.trim().isNotEmpty) 'filter[text]': text.trim(),
      'filter[status]': ?status,
    };
    final body = await _get('/anime', query);
    return AnimePage(
      items: _parseList(body['data']),
      hasNext: _hasNext(body),
      total: _count(body),
    );
  }

  /// GET /anime?filter[id]=1,5,11 : many anime in ONE request.
  /// Kitsu sends at most 20 per page, so more than 20 ids need more pages.
  static Future<List<Anime>> fetchByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final result = <Anime>[];
    for (var start = 0; start < ids.length; start += pageSize) {
      final chunk = ids.sublist(
        start,
        start + pageSize > ids.length ? ids.length : start + pageSize,
      );
      final body = await _get('/anime', {
        'filter[id]': chunk.join(','),
        'page[limit]': pageSize,
        'fields[anime]': Anime.apiFields,
      });
      result.addAll(_parseList(body['data']));
    }

    // Keep the same order as the saved ids.
    final byId = {for (final a in result) a.id: a};
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
  }

  static Future<Map<String, dynamic>> _get(
    String path,
    Map<String, dynamic> query,
  ) async {
    try {
      final response = await _dio.get(path, queryParameters: query);
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ApiException('The server sent data in an unexpected format.');
      }
      return data;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// One broken item must never break the whole page: it is skipped.
  static List<Anime> _parseList(dynamic data) {
    if (data is! List) return [];
    final animes = <Anime>[];
    for (final item in data) {
      try {
        if (item is Map<String, dynamic>) animes.add(Anime.fromJson(item));
      } catch (e) {
        debugPrint('Skipped a broken anime: $e');
      }
    }
    return animes;
  }

  static bool _hasNext(Map<String, dynamic> body) {
    final links = body['links'];
    return links is Map && links['next'] is String;
  }

  static int _count(Map<String, dynamic> body) {
    final meta = body['meta'];
    final count = meta is Map ? meta['count'] : null;
    return count is num ? count.toInt() : 0;
  }
}

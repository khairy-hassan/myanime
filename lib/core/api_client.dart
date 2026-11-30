import 'package:dio/dio.dart';

/// The ONE Dio client of the app.
///
/// Every shared setting (base URL, timeouts, headers) lives here, so no
/// service ever writes a header or a timeout inside a single request.
class ApiClient {
  ApiClient._();

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: 'https://kitsu.app/api/edge',

      // How long to wait while opening the connection to the server.
      connectTimeout: const Duration(seconds: 10),

      // How long to wait for the server to send the response back.
      receiveTimeout: const Duration(seconds: 15),

      // How long to wait while uploading a request body.
      sendTimeout: const Duration(seconds: 10),

      // Kitsu speaks JSON:API. Any other Accept header gives 406.
      headers: {
        'Accept': 'application/vnd.api+json',
        'Content-Type': 'application/vnd.api+json',
      },
    ),
  );
}

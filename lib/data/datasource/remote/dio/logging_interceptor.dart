import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class LoggingInterceptor extends InterceptorsWrapper {
  int maxCharactersPerLine = 200;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!kDebugMode) {
      return super.onRequest(options, handler);
    }
    debugPrint("--> ${options.method} ${options.uri}");
    if (options.headers.isNotEmpty) {
      final Map<String, dynamic> safeHeaders =
          Map<String, dynamic>.from(options.headers);
      if (safeHeaders.containsKey('Authorization')) {
        safeHeaders['Authorization'] = 'Bearer [REDACTED]';
      }
      debugPrint("Headers:");
      _printLargeContent(safeHeaders.toString());
    }
    if (options.queryParameters.isNotEmpty) {
      debugPrint("Query:");
      _printLargeContent(options.queryParameters.toString());
    }
    if (options.data != null) {
      debugPrint("Body:");
      _printLargeContent(_formatRequestBody(options.data));
    }
    debugPrint("--> END ${options.method}");
    return super.onRequest(options, handler);
  }

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    if (!kDebugMode) {
      return super.onResponse(response, handler);
    }
    debugPrint(
      "<-- ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.path}",
    );
    debugPrint("<-- END HTTP");
    return super.onResponse(response, handler);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (kDebugMode) {
      debugPrint(
        "ERROR[${err.response?.statusCode}] => PATH: ${err.requestOptions.path}",
      );
    }
    return super.onError(err, handler);
  }

  String _formatRequestBody(dynamic data) {
    if (data is FormData) {
      final Map<String, dynamic> map = <String, dynamic>{};
      for (final field in data.fields) {
        map[field.key] = field.value;
      }
      if (data.files.isNotEmpty) {
        map['files'] = data.files.map((e) => e.key).toList();
      }
      return map.toString();
    }
    return data.toString();
  }

  void _printLargeContent(String content) {
    if (!kDebugMode) return;
    if (content.length > maxCharactersPerLine) {
      final int iterations = (content.length / maxCharactersPerLine).ceil();
      for (int i = 0; i < iterations; i++) {
        final int startingIndex = i * maxCharactersPerLine;
        int endingIndex = startingIndex + maxCharactersPerLine;
        if (endingIndex > content.length) {
          endingIndex = content.length;
        }
        debugPrint(content.substring(startingIndex, endingIndex));
      }
    } else {
      debugPrint(content);
    }
  }
}

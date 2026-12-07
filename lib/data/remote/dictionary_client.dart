import 'package:dio/dio.dart';

import '../../core/app_exception.dart';

class DictionaryClient {
  DictionaryClient([Dio? dio])
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
            ));

  static const _baseUrl = 'https://api.dictionaryapi.dev/api/v2/entries/en';

  final Dio _dio;

  /// The first definition of [word]. Throws [AppException] on failure.
  Future<String> lookUp(String word) async {
    try {
      final response = await _dio.get<dynamic>(
          '$_baseUrl/${Uri.encodeComponent(word.trim())}');
      return _firstDefinition(response.data);
    } on DioException catch (e) {
      throw _toAppException(e);
    }
  }

  // Expected: [ { meanings: [ { definitions: [ { definition: "..." } ] } ] } ]
  String _firstDefinition(Object? data) {
    if (data
        case [
          {
            'meanings': [
              {
                'definitions': [{'definition': final String text}, ...]
              },
              ...
            ]
          },
          ...
        ] when text.trim().isNotEmpty) {
      return text.trim();
    }
    throw const AppException('The dictionary sent an unexpected response.',
        type: ErrorType.server);
  }

  AppException _toAppException(DioException e) {
    if (e.response?.statusCode == 404) {
      return const AppException('No definition found for that word.',
          type: ErrorType.notFound);
    }
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError =>
        const AppException(
            'Could not reach the dictionary. Check your connection.',
            type: ErrorType.network),
      _ => const AppException('The dictionary is not available right now.',
          type: ErrorType.server),
    };
  }
}

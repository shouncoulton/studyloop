import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyloop/core/app_exception.dart';
import 'package:studyloop/data/remote/dictionary_client.dart';

/// Answers every request with a fixed response, so no real network is used.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.status, this.body);

  final int status;
  final String body;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString(body, status, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      });

  @override
  void close({bool force = false}) {}
}

void main() {
  DictionaryClient client(int status, String body) =>
      DictionaryClient(Dio()..httpClientAdapter = FakeAdapter(status, body));

  Matcher failsWith(ErrorType type) => throwsA(
      isA<AppException>().having((e) => e.type, 'type', type));

  test('returns the first definition', () async {
    const body = '[{"meanings":[{"definitions":[{"definition":"A fruit."}]}]}]';

    expect(await client(200, body).lookUp('apple'), 'A fruit.');
  });

  test('an unknown word is reported as not found', () {
    expect(client(404, '{}').lookUp('qwzx'), failsWith(ErrorType.notFound));
  });

  test('a server error is reported', () {
    expect(client(500, '{}').lookUp('apple'), failsWith(ErrorType.server));
  });

  test('an unexpected response does not crash', () {
    expect(client(200, '[]').lookUp('apple'), failsWith(ErrorType.server));
  });
}

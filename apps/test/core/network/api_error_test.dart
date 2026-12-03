import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/network/api_error.dart';

DioException _answer(int status, Object? body) {
  final request = RequestOptions(path: '/squads');
  return DioException(
    requestOptions: request,
    response: Response(requestOptions: request, statusCode: status, data: body),
    type: DioExceptionType.badResponse,
  );
}

void main() {
  test('reads the reason a 4xx answer gives, as text or as a problem response', () {
    expect(serverMessage(_answer(400, 'Squad is full')), 'Squad is full');
    expect(serverMessage(_answer(400, {'title': 'Invalid', 'detail': 'The end must be after the start.'})),
        'The end must be after the start.');
    expect(serverMessage(_answer(403, {'title': 'Forbidden'})), 'Forbidden');
  });

  test('says nothing for a server error, an empty answer, or no answer at all', () {
    expect(serverMessage(_answer(500, 'System.NullReferenceException at ...')), isNull,
        reason: 'a crash is not a reason to show a person');
    expect(serverMessage(_answer(400, '  ')), isNull);
    expect(serverMessage(DioException(requestOptions: RequestOptions(path: '/'), type: DioExceptionType.connectionTimeout)),
        isNull);
    expect(serverMessage(StateError('Not connected')), isNull);
  });
}

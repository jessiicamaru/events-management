import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/network/api_service.dart';
import 'package:habit_tracker/features/assistant/domain/assistant_models.dart';

/// Answers every request with one status and JSON body, through Dio's real error path.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.statusCode, this.body);

  final int statusCode;
  final Object body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      ResponseBody.fromString(
        jsonEncode(body),
        statusCode,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}

ApiService _api(int statusCode, Object body) =>
    ApiService(Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = _StubAdapter(statusCode, body));

Future<AssistantFailure?> _failureOf(Future<Object?> call) async {
  try {
    await call;
    return null;
  } on AssistantException catch (e) {
    return e.failure;
  }
}

void main() {
  group('acting on a proposal', () {
    test('a 409 titled Stale means the session changed since', () async {
      final api = _api(409, {'title': 'Stale', 'status': 409});

      expect(await _failureOf(api.applyAssistantProposal('m1')), AssistantFailure.proposalStale);
    });

    test('any other 409 problem means undo would take the user\'s own work with it', () async {
      final api = _api(409, {'title': 'HasActivity', 'status': 409});

      expect(await _failureOf(api.undoAssistantProposal('p1')), AssistantFailure.proposalHasActivity);
    });

    test('a 409 carrying the proposal is not an error: the card redraws from it', () async {
      final api = _api(409, {
        'id': 'm1',
        'status': 'applied',
        'kind': 'move',
        'title': 'Chạy bộ',
        'start': '19:00',
        'end': '19:45',
        'days': <int>[],
        'firstDate': '2026-09-29',
      });

      final proposal = await api.applyAssistantProposal('m1');

      expect(proposal.status, AssistantProposalStatus.applied);
      expect(proposal.kind, AssistantProposalKind.move);
    });

    test('a 422 means the calendar refused the change', () async {
      final api = _api(422, {'title': 'Refused', 'status': 422});

      expect(await _failureOf(api.applyAssistantProposal('d1')), AssistantFailure.proposalRefused);
    });
  });
}

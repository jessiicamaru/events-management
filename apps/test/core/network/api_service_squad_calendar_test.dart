import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/network/api_service.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';

/// Records each request and answers it with [body].
class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.body);

  final Object body;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(jsonEncode(body), 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingAdapter adapter;

  ApiService api(Object body) {
    adapter = _RecordingAdapter(body);
    return ApiService(Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter);
  }

  test('asks for one range of sessions in UTC, and one squad\'s when named', () async {
    final sessions = await api([
      {
        'eventId': 'e1',
        'squadId': 's1',
        'squadName': 'Chạy sáng',
        'title': 'Chạy',
        'start': '2026-09-27T23:00:00Z',
        'end': '2026-09-27T23:45:00Z',
        'occurrenceDate': '2026-09-28',
        'createdByUserId': 'u1',
        'memberCount': 2,
      },
    ]).fetchSquadSessions(from: DateTime.utc(2026, 9, 28), to: DateTime.utc(2026, 10, 5), squadId: 's1');

    final request = adapter.requests.single;
    expect(request.path, '/squad-events');
    expect(request.queryParameters, {
      'from': '2026-09-28T00:00:00.000Z',
      'to': '2026-10-05T00:00:00.000Z',
      'squadId': 's1',
    });
    expect(sessions.single.squadName, 'Chạy sáng');
  });

  test('checks in to a session by its day, and reads back the XP it granted', () async {
    final xp = await api({'id': 'e1', 'awardedXp': 10}).checkInSquadSession('e1', '2026-09-28');

    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/squad-events/e1/check-ins/2026-09-28');
    expect(xp, 10);
  });

  test('ticks a task by posting, and takes the tick back by deleting', () async {
    final service = api({'id': 'e1', 'awardedXp': 0});

    await service.setSquadTaskDone('e1', 't1', '2026-09-28', done: true);
    await service.setSquadTaskDone('e1', 't1', '2026-09-28', done: false);

    expect(adapter.requests.map((r) => '${r.method} ${r.path}'), [
      'POST /squad-events/e1/tasks/t1/checks/2026-09-28',
      'DELETE /squad-events/e1/tasks/t1/checks/2026-09-28',
    ]);
  });

  test('deletes one day of a series only when the day is given', () async {
    final service = api({'id': 'e1', 'awardedXp': 0});

    await service.deleteSquadEvent('e1', occurrenceDate: '2026-09-28');
    await service.deleteSquadEvent('e1');

    expect(adapter.requests.map((r) => r.queryParameters), [
      {'occurrenceDate': '2026-09-28'},
      <String, dynamic>{},
    ]);
  });

  test('creates in the squad it names, and updates without one', () async {
    final service = api({'id': 'e1', 'awardedXp': 0});
    final draft = SquadEventDraft(title: 'Chạy', startTime: DateTime.utc(2026, 9, 29, 6), endTime: DateTime.utc(2026, 9, 29, 7));

    await service.createSquadEvent('s1', draft);
    await service.updateSquadEvent('e1', draft);

    expect(adapter.requests[0].path, '/squad-events');
    expect((adapter.requests[0].data as Map)['squadId'], 's1');
    expect(adapter.requests[1].method, 'PUT');
    expect(adapter.requests[1].path, '/squad-events/e1');
    expect((adapter.requests[1].data as Map).containsKey('squadId'), isFalse);
  });
}

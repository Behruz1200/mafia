import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mafia_app/features/rooms/data/http_room_repository.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Records what the app sends; the server never answers.
class _Sink implements WebSocketSink {
  final frames = <Map<String, Object?>>[];

  @override
  void add(Object? data) =>
      frames.add(jsonDecode(data! as String) as Map<String, Object?>);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Socket implements WebSocketChannel {
  final server = StreamController<Object?>();
  @override
  final _Sink sink = _Sink();
  @override
  Stream<Object?> get stream => server.stream;
  @override
  Future<void> get ready => Future.value();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Socket socket;
  late HttpRoomRepository repo;

  setUp(() {
    socket = _Socket();
    repo = HttpRoomRepository(
      baseUrl: Uri.parse('https://api.example.test'),
      accessToken: () => 'token',
      client: MockClient((_) async => http.Response('{}', 200)),
      connect: (_) => socket,
    );
  });

  List<String> sent() => [
    for (final f in socket.sink.frames)
      if (f['t'] != 'ping') '${f['t']} ${f['roomId']}',
  ];

  test('a room nobody follows any more is no longer watched', () async {
    // The home screen peeks at the room it last had open.
    final peek = repo.watchRoom('old').listen((_) {});
    await Future<void>.delayed(Duration.zero);
    await peek.cancel();
    expect(repo.watchedRooms, isEmpty);

    // Then a new room opens with several parts of the screen following it.
    final subs = [
      repo.watchRoom('new').listen((_) {}),
      repo.watchPublicState('new').listen((_) {}),
      repo.watchChat('new').listen((_) {}),
    ];
    await Future<void>.delayed(Duration.zero);
    expect(repo.watchedRooms, {'new'});

    // Back in front: only the open room is asked for again, so the server
    // has no reason to answer `not_in_room` for the old one.
    socket.sink.frames.clear();
    repo.wake();
    expect(sent(), ['watchRoom new']);

    // One part closing does not stop the others.
    await subs.removeAt(0).cancel();
    expect(repo.watchedRooms, {'new'});

    // The room screen closes.
    socket.sink.frames.clear();
    for (final s in subs) {
      await s.cancel();
    }
    expect(repo.watchedRooms, isEmpty);
    expect(sent(), ['unwatchRoom new']);
  });

  test('leaving sends one unwatch, not two', () async {
    final sub = repo.watchRoom('r').listen((_) {});
    await Future<void>.delayed(Duration.zero);
    socket.sink.frames.clear();

    await repo.leave('r');
    await sub.cancel();

    expect(sent(), ['unwatchRoom r']);
  });
}

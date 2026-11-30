import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:contracts/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_app/core/last_room.dart';
import 'package:mafia_app/features/game/game_providers.dart';
import 'package:mafia_app/features/game/game_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

const _gone =
    'You are no longer in that room, so you are back on the home screen.';
const _oldText = 'You are no longer in this room.';

/// A home page with a button that opens the room, like the app.
Widget _home() => Builder(
  builder: (context) => Scaffold(
    body: Center(
      child: FilledButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const GameScreen(roomId: 'room_1'),
          ),
        ),
        child: const Text('HOME'),
      ),
    ),
  ),
);

void main() {
  late StreamController<SocketError> errors;
  late MemoryLastRoomStore lastRoom;
  late List<RoomId> asked;
  bool? seated;

  setUp(() {
    errors = StreamController<SocketError>.broadcast();
    lastRoom = MemoryLastRoomStore();
    asked = [];
    seated = true;
  });
  tearDown(() => errors.close());

  Future<FakeRoomRepository> open(WidgetTester tester) async {
    final repo = await pumpGameUi(
      tester,
      _home(),
      errors: errors.stream,
      overrides: [
        myUserIdProvider.overrideWithValue('user_0'),
        lastRoomStoreProvider.overrideWithValue(lastRoom),
        seatCheckProvider.overrideWithValue((id) async {
          asked.add(id);
          return seated;
        }),
      ],
    );
    await tester.tap(find.text('HOME'));
    await tester.pumpAndSettle();
    repo.emitPublic(samplePublicState(phase: GamePhase.lobby));
    await tester.pumpAndSettle();
    expect(find.text('K7QF2'), findsOneWidget);
    expect(lastRoom.roomId, 'room_1');
    return repo;
  }

  testWidgets('a stray "not in room" while still seated shows nothing', (
    tester,
  ) async {
    await open(tester);

    errors.add(const SocketError('not_in_room'));
    await tester.pumpAndSettle();

    expect(asked, ['room_1']);
    expect(find.text(_oldText), findsNothing);
    expect(find.text(_gone), findsNothing);
    expect(find.text('K7QF2'), findsOneWidget);
  });

  testWidgets('cannot tell (offline): stays in the room, says nothing', (
    tester,
  ) async {
    await open(tester);
    seated = null;

    errors.add(const SocketError('not_in_room'));
    await tester.pumpAndSettle();

    expect(find.text(_oldText), findsNothing);
    expect(find.text('K7QF2'), findsOneWidget);
  });

  testWidgets('really out of the room: back home once, with one note', (
    tester,
  ) async {
    await open(tester);
    seated = false;

    errors
      ..add(const SocketError('not_in_room'))
      ..add(const SocketError('not_in_room'));
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('K7QF2'), findsNothing);
    expect(find.text(_gone), findsOneWidget);
    expect(lastRoom.roomId, isNull);
  });

  testWidgets('the server sends the room without me: back home', (
    tester,
  ) async {
    final repo = await open(tester);
    final r = repo.room;
    repo.emitRoom(
      Room(
        id: r.id,
        inviteCode: r.inviteCode,
        hostId: 'user_1',
        status: r.status,
        settings: r.settings,
        memberIds: [
          for (final id in r.memberIds)
            if (id != 'user_0') id,
        ],
        memberNames: r.memberNames,
        currentMatchId: r.currentMatchId,
        createdAt: r.createdAt,
        notBackIds: r.notBackIds,
        offlineIds: r.offlineIds,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsOneWidget);
    expect(find.text(_gone), findsOneWidget);
    expect(lastRoom.roomId, isNull);
    expect(asked, isEmpty);
  });

  testWidgets('other refusals still say why', (tester) async {
    await open(tester);

    errors.add(const SocketError('not_host'));
    await tester.pumpAndSettle();

    expect(asked, isEmpty);
    expect(find.text('K7QF2'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });
}

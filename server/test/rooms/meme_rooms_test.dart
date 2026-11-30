import 'package:contracts/contracts.dart';
import 'package:fake_async/fake_async.dart';
import 'package:server/rooms/room_error.dart';
import 'package:test/test.dart';

import 'support.dart';

Matcher roomError(String code) =>
    isA<RoomError>().having((e) => e.code, 'code', code);

void fake(void Function(FakeAsync a) body) => fakeAsync((a) {
  body(a);
  a.flushMicrotasks();
});

const users = ['u0', 'u1', 'u2', 'u3', 'u4', 'u5'];

RoomSettings memeRoom({int stake = 0, int min = 3}) => RoomSettings(
  minPlayers: min,
  maxPlayers: MemeRules.maxPlayers,
  stake: stake,
  game: GameKind.meme,
);

void main() {
  Room fill(Rig rig, FakeAsync a, RoomSettings settings, {int n = 4}) {
    late Room room;
    rig.service.create('u0', settings).then((r) => room = r);
    a.flushMicrotasks();
    for (final u in users.sublist(1, n)) {
      rig.service.join(u, room.inviteCode);
      a.flushMicrotasks();
    }
    for (final u in users.sublist(0, n)) {
      rig.service.watch(rig.socket(u).conn, room.id);
    }
    a.flushMicrotasks();
    return rig.service.room(room.id)!;
  }

  MemeTable table(Rig rig, UserId u) =>
      rig.sockets[u]!.last<PublicStateUpdated>()!.state.meme!;
  MemeHand hand(Rig rig, UserId u) =>
      rig.sockets[u]!.last<PrivateStateUpdated>()!.state.meme!;

  test('a staked meme match: hands, votes, and the top half wins', () {
    fake((a) {
      final rig = Rig(coins: {for (final u in users) u: 500});
      final room = fill(rig, a, memeRoom(stake: 100));
      expect(room.settings.game, GameKind.meme);
      rig.service.act('u0', room.id, const StartMatch(actorId: 'u0'));
      a.flushMicrotasks();
      expect(rig.wallet.availableOf('u1'), 400);
      expect(table(rig, 'u1').stage, MemeStage.pick);
      expect(hand(rig, 'u1').cards, hasLength(MemeRules.handSize));

      // u1 and u2 get every vote, every round.
      const favourites = ['u1', 'u2'];
      for (var round = 1; round <= MemeRules.rounds; round++) {
        for (final u in users.take(4)) {
          rig.service.act(
            u,
            room.id,
            PlayMeme(actorId: u, cardId: hand(rig, u).cards.first),
          );
          a.flushMicrotasks();
        }
        expect(table(rig, 'u0').stage, MemeStage.vote);
        final entryOf = {
          for (final u in users.take(4)) u: hand(rig, u).myEntry!,
        };
        for (final u in users.take(4)) {
          final pick = favourites.firstWhere((f) => f != u);
          rig.service.act(
            u,
            room.id,
            VoteMeme(actorId: u, entry: entryOf[pick]!),
          );
          a.flushMicrotasks();
        }
        expect(table(rig, 'u0').stage, MemeStage.reveal);
        a.elapse(MemeRules.reveal);
        a.flushMicrotasks();
      }

      final end = rig.sockets['u3']!.last<MatchEnded>()!.result;
      expect(end.cancelled, isFalse);
      expect(end.winners.toSet(), {'u1', 'u2'});
      // Pot 400, house 10% = 40, 360 / 2 winners = 180 each.
      expect(rig.wallet.availableOf('u1'), 580);
      expect(rig.wallet.availableOf('u2'), 580);
      expect(rig.wallet.availableOf('u0'), 400);
      expect(table(rig, 'u0').stage, MemeStage.ended);
      expect(rig.service.room(room.id)!.status, RoomStatus.open);
      rig.service.dispose();
    });
  });

  test('a slow table moves on by the clock', () {
    fake((a) {
      final rig = Rig();
      final room = fill(rig, a, memeRoom(), n: 3);
      rig.service.act('u0', room.id, const StartMatch(actorId: 'u0'));
      a.flushMicrotasks();
      a.elapse(MemeRules.pick);
      a.flushMicrotasks();
      // Nobody played: straight to the (empty) round result, then round 2.
      expect(table(rig, 'u0').stage, MemeStage.reveal);
      a.elapse(MemeRules.reveal);
      a.flushMicrotasks();
      expect(table(rig, 'u0').round, 2);
      expect(table(rig, 'u0').stage, MemeStage.pick);
      rig.service.dispose();
    });
  });

  test('meme rooms keep their own rules', () {
    fake((a) {
      final rig = Rig();
      Object? err;
      rig.service
          .create('u0', const RoomSettings(maxPlayers: 12, game: GameKind.meme))
          .then<void>((_) {}, onError: (Object e) => err = e);
      a.flushMicrotasks();
      expect(err, roomError('invalid_settings'));

      final room = fill(rig, a, memeRoom(), n: 3);
      err = null;
      rig.service
          .setRoles('u0', room.id, const {Role.mafia: 1})
          .catchError((Object e) => err = e);
      a.flushMicrotasks();
      expect(err, roomError('roles_locked'));
      rig.service.dispose();
    });
  });

  test('the host picks the kinds of cards between matches', () {
    fake((a) {
      final rig = Rig();
      final room = fill(rig, a, memeRoom(), n: 3);
      Object? err;
      void set(UserId u, List<MemeCategory> c) {
        err = null;
        rig.service
            .setMemeCategories(u, room.id, c)
            .then<void>((_) {}, onError: (Object e) => err = e);
        a.flushMicrotasks();
      }

      set('u1', [MemeCategory.faces]);
      expect(err, roomError('not_host'));
      // Kinds without cards yet are dropped; nothing left is refused.
      final empty = [
        for (final c in MemeCategory.values)
          if (!MemeDeck.ready.contains(c)) c,
      ];
      if (empty.isNotEmpty) {
        set('u0', empty);
        expect(err, roomError('meme_categories_empty'));
      }
      set('u0', MemeCategory.values);
      expect(err, isNull);
      expect(
        rig.service.room(room.id)!.settings.memeCategories,
        MemeDeck.ready,
      );
      rig.service.act('u0', room.id, const StartMatch(actorId: 'u0'));
      a.flushMicrotasks();
      set('u0', [MemeCategory.faces]);
      expect(err, roomError('room_in_match'));
      rig.service.dispose();
    });
  });

  test('quick match keeps Mafia and meme tables apart', () {
    fake((a) {
      final rig = Rig();
      late Room meme;
      late Room mafia;
      late Room meme2;
      rig.service.quickMatch('u0', game: GameKind.meme).then((r) => meme = r);
      a.flushMicrotasks();
      rig.service.quickMatch('u1').then((r) => mafia = r);
      a.flushMicrotasks();
      rig.service.quickMatch('u2', game: GameKind.meme).then((r) => meme2 = r);
      a.flushMicrotasks();
      expect(meme.settings.game, GameKind.meme);
      expect(meme.settings.maxPlayers, MemeRules.maxPlayers);
      expect(mafia.settings.game, GameKind.mafia);
      expect(mafia.id, isNot(meme.id));
      expect(meme2.id, meme.id);
      rig.service.dispose();
    });
  });
}

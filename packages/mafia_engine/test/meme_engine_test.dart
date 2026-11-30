import 'package:contracts/contracts.dart';
import 'package:contracts/testing.dart';
import 'package:mafia_engine/mafia_engine.dart';
import 'package:test/test.dart';

const memes = MemeEngine();

/// Drives one meme match and keeps the clock.
class MemeTableDriver {
  MemeTableDriver({int players = 4, int seed = 3, int stake = 100})
    : now = fixtureNow,
      state = memes.newMatch(
        roomId: 'room_1',
        matchId: 'match_1',
        players: samplePlayers(players),
        settings: RoomSettings(
          minPlayers: 3,
          maxPlayers: 8,
          stake: stake,
          game: GameKind.meme,
        ),
        seed: seed,
        now: fixtureNow,
      );

  GameState state;
  DateTime now;
  MatchResult? result;

  MemeTable get table => state.public.meme!;
  List<UserId> get ids => [for (final p in state.public.players) p.userId];
  MemeHand hand(UserId u) => memes.privateView(state, u).meme!;

  void act(GameAction a) {
    switch (memes.apply(state, a, now: now)) {
      case Accepted(:final state, :final matchResult):
        this.state = state;
        if (matchResult != null) result = matchResult;
      case Rejected(:final code):
        fail('${a.type} rejected: $code');
    }
  }

  String reject(GameAction a) => switch (memes.apply(state, a, now: now)) {
    Rejected(:final code) => code,
    Accepted() => fail('${a.type} was accepted'),
  };

  void timeout() {
    now = state.public.phaseEndsAt ?? now;
    act(const PhaseTimeout());
  }

  void playAll() {
    for (final p in state.public.alive) {
      act(PlayMeme(actorId: p.userId, cardId: hand(p.userId).cards.first));
    }
  }

  /// Everyone votes for the entry owned by [favourite] (who votes for the
  /// next entry along).
  void voteFor(UserId favourite) {
    final owners = [
      for (final p in state.public.alive) (p.userId, hand(p.userId).myEntry),
    ];
    final target = hand(favourite).myEntry!;
    for (final (u, mine) in owners) {
      final pick = u == favourite ? (mine! + 1) % table.entries.length : target;
      act(VoteMeme(actorId: u, entry: pick));
    }
  }
}

void main() {
  test('deals a hand of 6 different cards to everyone and starts picking', () {
    final t = MemeTableDriver(players: 5);
    expect(t.state.public.phase, GamePhase.day);
    expect(t.table.stage, MemeStage.pick);
    expect(t.table.round, 1);
    for (final u in t.ids) {
      final cards = t.hand(u).cards;
      expect(cards, hasLength(MemeRules.handSize));
      expect(cards.toSet(), hasLength(MemeRules.handSize));
      expect(cards.every(MemeDeck.cards.contains), isTrue);
      expect(t.state.roles[u], Role.civilian);
    }
    expect(memes.privateView(t.state, t.ids.first).allowedActions, [
      'playMeme',
    ]);
  });

  test('a card must be in your hand; you may change it while picking', () {
    final t = MemeTableDriver();
    final u = t.ids.first;
    final missing = MemeDeck.cards.firstWhere(
      (c) => !t.hand(u).cards.contains(c),
    );
    expect(t.reject(PlayMeme(actorId: u, cardId: missing)), 'not_in_hand');
    t.act(PlayMeme(actorId: u, cardId: t.hand(u).cards[0]));
    t.act(PlayMeme(actorId: u, cardId: t.hand(u).cards[1]));
    expect(t.hand(u).playedCard, t.hand(u).cards[1]);
    expect(t.table.played, [u]);
    expect(t.table.entries, isEmpty, reason: 'nothing shown while picking');
  });

  test(
    'voting starts as soon as everyone played; cards show without names',
    () {
      final t = MemeTableDriver();
      t.playAll();
      expect(t.state.public.phase, GamePhase.voting);
      expect(t.table.stage, MemeStage.vote);
      expect(t.table.entries, hasLength(4));
      expect(t.table.entries.every((e) => e.ownerId == null), isTrue);
      for (final u in t.ids) {
        final mine = t.hand(u).myEntry!;
        expect(t.reject(VoteMeme(actorId: u, entry: mine)), 'own_entry');
      }
      expect(t.reject(VoteMeme(actorId: t.ids.first, entry: 9)), 'bad_entry');
    },
  );

  test('each vote is a point; hands are refilled after the round', () {
    final t = MemeTableDriver();
    final star = t.ids[2];
    final played = {for (final u in t.ids) u: t.hand(u).cards.first};
    t.playAll();
    t.voteFor(star);
    expect(t.state.public.phase, GamePhase.roleReveal);
    expect(t.table.stage, MemeStage.reveal);
    expect(t.table.scores[star], 3);
    expect(t.table.entries.every((e) => e.ownerId != null), isTrue);
    final starEntry = t.table.entries.firstWhere((e) => e.ownerId == star);
    expect(starEntry.votes, 3);
    expect(starEntry.cardId, played[star]);
    for (final u in t.ids) {
      expect(t.hand(u).cards, hasLength(MemeRules.handSize));
      expect(t.hand(u).cards, isNot(contains(played[u])));
    }
    t.timeout();
    expect(t.table.stage, MemeStage.pick);
    expect(t.table.round, 2);
    expect(t.table.scores[star], 3, reason: 'points carry over');
    expect(t.table.played, isEmpty);
  });

  test('timers move the game on when people are slow', () {
    final t = MemeTableDriver();
    t.act(PlayMeme(actorId: t.ids[0], cardId: t.hand(t.ids[0]).cards.first));
    t.act(PlayMeme(actorId: t.ids[1], cardId: t.hand(t.ids[1]).cards.first));
    expect(t.reject(const PhaseTimeout()), 'too_early');
    t.timeout();
    expect(t.table.stage, MemeStage.vote);
    expect(t.table.entries, hasLength(2));
    t.timeout();
    expect(t.table.stage, MemeStage.reveal);
    expect(t.table.scores.values.every((s) => s == 0), isTrue);
  });

  test('with fewer than two cards there is no vote', () {
    final t = MemeTableDriver();
    t.act(PlayMeme(actorId: t.ids[0], cardId: t.hand(t.ids[0]).cards.first));
    t.timeout();
    expect(t.table.stage, MemeStage.reveal);
    expect(t.table.entries.single.ownerId, t.ids[0]);
  });

  test('after 8 rounds the better half of the table wins', () {
    final t = MemeTableDriver(players: 6);
    final top = [t.ids[1], t.ids[4], t.ids[5]];
    for (var r = 0; r < MemeRules.rounds; r++) {
      t.playAll();
      t.voteFor(top[r % 3]);
      if (r < MemeRules.rounds - 1) t.timeout();
    }
    expect(t.result, isNull);
    t.timeout();
    expect(t.state.public.phase, GamePhase.ended);
    expect(t.table.stage, MemeStage.ended);
    final res = t.result!;
    expect(res.cancelled, isFalse);
    expect(res.winningTeam, isNull);
    expect(res.stake, 100);
    expect(res.winners.toSet(), top.toSet());
    expect(res.losers.toSet(), t.ids.toSet().difference(top.toSet()));
    expect(t.table.winners.toSet(), top.toSet());
  });

  test('top half: ties at the cut-off all win; everyone tied is a draw', () {
    expect(
      MemeEngine.topHalf(
        everyone: ['a', 'b', 'c', 'd', 'e', 'f'],
        stillIn: ['a', 'b', 'c', 'd', 'e', 'f'],
        scores: {'a': 9, 'b': 7, 'c': 5, 'd': 5, 'e': 1, 'f': 0},
      ),
      ['a', 'b', 'c', 'd'],
    );
    expect(
      MemeEngine.topHalf(
        everyone: ['a', 'b', 'c'],
        stillIn: ['a', 'b', 'c'],
        scores: {'a': 2, 'b': 4, 'c': 1},
      ),
      ['b'],
    );
    final t = MemeTableDriver(players: 4);
    for (var r = 0; r < MemeRules.rounds; r++) {
      t.timeout(); // nobody plays
      t.timeout();
    }
    expect(t.result!.cancelled, isTrue, reason: 'all on 0 points: stakes back');
    expect(t.table.winners, isEmpty);
  });

  test('a player who leaves is out and loses; the rest go on', () {
    final t = MemeTableDriver(players: 4);
    final quitter = t.ids[3];
    t.act(PlayMeme(actorId: quitter, cardId: t.hand(quitter).cards.first));
    t.act(PlayerLeft(userId: quitter));
    expect(t.table.played, isEmpty, reason: 'their card is taken back');
    expect(
      t.reject(PlayMeme(actorId: quitter, cardId: t.hand(quitter).cards[0])),
      'already_left',
    );
    // The three still in finish the round without waiting for them.
    t.playAll();
    expect(t.table.stage, MemeStage.vote);
    expect(t.table.entries, hasLength(3));
  });

  test('the match ends when fewer than two players are left', () {
    final t = MemeTableDriver(players: 3);
    t.act(PlayerLeft(userId: t.ids[0]));
    expect(t.result, isNull);
    t.act(PlayerLeft(userId: t.ids[1]));
    final res = t.result!;
    expect(res.winners, [t.ids[2]]);
    expect(res.forfeited.toSet(), {t.ids[0], t.ids[1]});
  });

  test('Mafia moves are refused, and Mafia refuses meme moves', () {
    final t = MemeTableDriver();
    expect(
      t.reject(CastVote(actorId: t.ids.first, targetId: t.ids[1])),
      'wrong_game',
    );
    final mafia = const MafiaEngine().newMatch(
      roomId: 'r',
      matchId: 'm',
      players: samplePlayers(6),
      settings: const RoomSettings(),
      seed: 1,
      now: fixtureNow,
    );
    expect(
      const MafiaEngine().apply(
        mafia,
        const PlayMeme(actorId: 'u', cardId: 'joy'),
        now: fixtureNow,
      ),
      isA<Rejected>(),
    );
  });

  test('cards come from the room\'s kinds; empty kinds fall back', () {
    expect(MemeDeck.poolOf([MemeCategory.faces]), MemeDeck.cards);
    expect(
      MemeDeck.poolOf([MemeCategory.photos]),
      MemeDeck.photos.isEmpty ? MemeDeck.cards : MemeDeck.photos,
    );
    expect(MemeDeck.ready, contains(MemeCategory.faces));
    final settings = RoomSettings.fromJson(
      const RoomSettings(
        minPlayers: 3,
        maxPlayers: 8,
        game: GameKind.meme,
        memeCategories: [MemeCategory.cute, MemeCategory.faces],
      ).toJson(),
    );
    expect(settings.memeCategories, [MemeCategory.cute, MemeCategory.faces]);
    expect(
      RoomSettings.fromJson({
        ...const RoomSettings().toJson(),
        'memeCategories': ['nope'],
      }).memeCategories,
      [MemeCategory.faces],
      reason: 'unknown kinds from a newer app are ignored',
    );
    final state = memes.newMatch(
      roomId: 'r',
      matchId: 'm',
      players: samplePlayers(4),
      settings: settings,
      seed: 5,
      now: fixtureNow,
    );
    final pool = MemeDeck.poolOf(settings.memeCategories);
    for (final p in state.public.players) {
      expect(
        memes.privateView(state, p.userId).meme!.cards.every(pool.contains),
        isTrue,
      );
    }
  });

  test('state survives a JSON round trip (stored matches replay)', () {
    final t = MemeTableDriver();
    t.playAll();
    final again = GameState.fromJson(t.state.toJson());
    expect(again.public.meme!.entries, hasLength(4));
    final u = t.ids.first;
    expect(memes.privateView(again, u).meme!.myEntry, t.hand(u).myEntry);
  });
}

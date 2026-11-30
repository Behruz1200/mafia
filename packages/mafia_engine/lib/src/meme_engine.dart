import 'package:contracts/contracts.dart';

import 'event_keys.dart';
import 'rng.dart';

/// The rules of the meme party game (see `MemeRules`) as a pure state
/// machine, run by the game server like [MafiaEngine]-style engines.
///
/// Each round: everyone still in the game plays one card from their hand
/// ([GamePhase.day], `MemeStage.pick`); the cards are shown without names
/// and everyone votes for the funniest, never their own
/// ([GamePhase.voting]); then names and votes are shown and each vote is a
/// point ([GamePhase.roleReveal], `MemeStage.reveal`). A stage ends when its
/// timer runs out or as soon as everyone has played or voted.
///
/// After the last round the better half of the table wins: the top
/// `players ~/ 2` by points, everyone tied at the cut-off included; they
/// split the pot. If everyone ties it is a draw and stakes go back.
/// Players who leave are out, score nothing more and lose their stake.
///
/// Players still in the game are the ones with [Player.isAlive] true.
/// Their hands and the plays of the round live in [GameState.engineData].
class MemeEngine implements GameEngine {
  const MemeEngine();

  static const wrongGame = 'wrong_game';
  static const notInHand = 'not_in_hand';
  static const badEntry = 'bad_entry';
  static const ownEntry = 'own_entry';

  // ---------------------------------------------------------------- deal

  @override
  GameState newMatch({
    required RoomId roomId,
    required MatchId matchId,
    required List<Player> players,
    required RoomSettings settings,
    required int seed,
    required DateTime now,
  }) {
    final ids = {for (final p in players) p.userId};
    if (ids.length != players.length) {
      throw ArgumentError('players must have distinct user ids');
    }
    final seated = [...players]..sort((a, b) => a.seat.compareTo(b.seat));
    final rng = SeededRandom(seed);
    final pool = MemeDeck.poolOf(settings.memeCategories);
    final prompts = [for (var i = 0; i < MemeDeck.prompts; i++) i];
    rng.shuffle(prompts);
    final mem = _Memory(
      pile: [],
      hands: {for (final p in seated) p.userId: <String>[]},
      prompts: prompts.take(MemeRules.rounds).toList(),
      plays: {},
      owners: [],
      votes: {},
    );
    for (var i = 0; i < MemeRules.handSize; i++) {
      for (final p in seated) {
        _draw(mem, p.userId, seed, 0, pool);
      }
    }
    return GameState(
      public: PublicGameState(
        roomId: roomId,
        matchId: matchId,
        phase: GamePhase.day,
        round: 1,
        phaseEndsAt: now.add(MemeRules.pick),
        players: [
          for (final p in seated) p.copyWith(isAlive: true, isConnected: true),
        ],
        meme: MemeTable(
          stage: MemeStage.pick,
          round: 1,
          promptId: mem.prompts.first,
          scores: {for (final p in seated) p.userId: 0},
        ),
      ),
      roles: {for (final p in seated) p.userId: Role.civilian},
      settings: settings,
      seed: seed,
      engineData: mem.toJson(),
    );
  }

  /// Gives [u] one card from the pile, refilling the pile with every card
  /// (a fresh shuffle) when it runs out. A hand never holds the same card
  /// twice. [pool] is every card of the room's categories.
  void _draw(_Memory m, UserId u, int seed, int round, List<String> pool) {
    final hand = m.hands[u]!;
    for (var refills = 0; refills < 3; refills++) {
      final at = m.pile.indexWhere((c) => !hand.contains(c));
      if (at >= 0) {
        hand.add(m.pile.removeAt(at));
        return;
      }
      final fresh = [...pool];
      SeededRandom(seed ^ (round * 7919 + m.refills++ * 104729)).shuffle(fresh);
      m.pile.addAll(fresh);
    }
  }

  // --------------------------------------------------------------- apply

  @override
  ApplyResult apply(
    GameState state,
    GameAction action, {
    required DateTime now,
  }) {
    final table = state.public.meme;
    if (table == null) return const Rejected(wrongGame);
    if (state.public.phase == GamePhase.ended) {
      return const Rejected(RejectCodes.matchEnded);
    }
    return switch (action) {
      PlayMeme() => _play(state, table, action, now),
      VoteMeme() => _vote(state, table, action, now),
      PhaseTimeout() => _timeout(state, table, now),
      PlayerLeft() => _left(state, table, action, now),
      StartMatch() ||
      NightKill() ||
      NightHeal() ||
      NightCheck() ||
      NightGuard() ||
      NightSleep() ||
      CastVote() ||
      SkipPhase() ||
      SayLastWord() => const Rejected(wrongGame),
    };
  }

  ApplyResult _play(GameState s, MemeTable t, PlayMeme a, DateTime now) {
    if (t.stage != MemeStage.pick) {
      return const Rejected(RejectCodes.wrongPhase);
    }
    final actor = _player(s, a.actorId);
    if (actor == null) return const Rejected(RejectCodes.unknownPlayer);
    if (!actor.isAlive) return const Rejected(RejectCodes.alreadyLeft);
    final m = _Memory.fromJson(s.engineData);
    if (!m.hands[a.actorId]!.contains(a.cardId)) {
      return const Rejected(notInHand);
    }
    // Changing your mind before the others are done is fine.
    m.plays[a.actorId] = a.cardId;
    final next = _with(s, m, table: _copy(t, played: _playedIn(s, m)));
    return _allIn(next, m) ? _endPick(next, now) : Accepted(next);
  }

  ApplyResult _vote(GameState s, MemeTable t, VoteMeme a, DateTime now) {
    if (t.stage != MemeStage.vote) {
      return const Rejected(RejectCodes.wrongPhase);
    }
    final actor = _player(s, a.actorId);
    if (actor == null) return const Rejected(RejectCodes.unknownPlayer);
    if (!actor.isAlive) return const Rejected(RejectCodes.alreadyLeft);
    final m = _Memory.fromJson(s.engineData);
    if (a.entry < 0 || a.entry >= m.owners.length) {
      return const Rejected(badEntry);
    }
    if (m.owners[a.entry] == a.actorId) return const Rejected(ownEntry);
    m.votes[a.actorId] = a.entry;
    final next = _with(s, m, table: _copy(t, voted: _votedIn(s, m)));
    return _allIn(next, m) ? Accepted(_reveal(next, now)) : Accepted(next);
  }

  ApplyResult _timeout(GameState s, MemeTable t, DateTime now) {
    final endsAt = s.public.phaseEndsAt;
    if (endsAt != null && now.isBefore(endsAt)) {
      return const Rejected(RejectCodes.tooEarly);
    }
    return switch (t.stage) {
      MemeStage.pick => _endPick(s, now),
      MemeStage.vote => Accepted(_reveal(s, now)),
      MemeStage.reveal => _nextRound(s, now),
      MemeStage.ended => const Rejected(RejectCodes.matchEnded),
    };
  }

  ApplyResult _left(GameState s, MemeTable t, PlayerLeft a, DateTime now) {
    final p = _player(s, a.userId);
    if (p == null) return const Rejected(RejectCodes.unknownPlayer);
    if (!p.isAlive) return const Rejected(RejectCodes.alreadyLeft);
    final m = _Memory.fromJson(s.engineData);
    // A card they played but nobody has seen yet goes away with them.
    if (t.stage == MemeStage.pick) m.plays.remove(a.userId);
    final out = GameState(
      public: _public(
        s.public,
        players: [
          for (final q in s.public.players)
            q.userId == a.userId ? q.copyWith(isAlive: false) : q,
        ],
        table: t,
      ),
      roles: s.roles,
      settings: s.settings,
      seed: s.seed,
      engineData: m.toJson(),
    );
    final next = _with(
      out,
      m,
      table: _copy(t, played: _playedIn(out, m), voted: _votedIn(out, m)),
    );
    if (next.public.alive.length < 2) return _end(next, now);
    if (t.stage == MemeStage.pick && _allIn(next, m)) {
      return _endPick(next, now);
    }
    if (t.stage == MemeStage.vote && _allIn(next, m)) {
      return Accepted(_reveal(next, now));
    }
    return Accepted(next);
  }

  // -------------------------------------------------------------- stages

  /// Everyone still in has played (pick) or voted (vote).
  bool _allIn(GameState s, _Memory m) {
    final t = s.public.meme!;
    final alive = [for (final p in s.public.alive) p.userId];
    return switch (t.stage) {
      MemeStage.pick => alive.every(m.plays.containsKey),
      MemeStage.vote => alive.every(m.votes.containsKey),
      _ => false,
    };
  }

  /// Picking is over: show the cards without names, or go straight to the
  /// result when there is nothing to vote on.
  ApplyResult _endPick(GameState s, DateTime now) {
    final m = _Memory.fromJson(s.engineData);
    final t = s.public.meme!;
    final owners = [...m.plays.keys]
      ..sort()
      ..retainWhere((u) => _player(s, u) != null);
    SeededRandom(s.seed ^ (t.round * 31337)).shuffle(owners);
    m
      ..owners = owners
      ..votes = {};
    final entries = [for (final u in owners) MemeEntry(cardId: m.plays[u]!)];
    // A vote needs at least one card that is not your own.
    if (owners.length < 2) {
      final next = _with(s, m, table: _copy(t, entries: entries));
      return Accepted(_reveal(next, now));
    }
    return Accepted(
      _with(
        s,
        m,
        phase: GamePhase.voting,
        endsAt: now.add(MemeRules.vote),
        table: _copy(t, stage: MemeStage.vote, entries: entries, voted: []),
      ),
    );
  }

  /// Counts the votes, shows who played what, and refills hands.
  GameState _reveal(GameState s, DateTime now) {
    final m = _Memory.fromJson(s.engineData);
    final t = s.public.meme!;
    final counts = List<int>.filled(m.owners.length, 0);
    for (final e in m.votes.values) {
      if (e >= 0 && e < counts.length) counts[e]++;
    }
    final scores = {...t.scores};
    for (final (i, u) in m.owners.indexed) {
      // Points only for players still in the game.
      if (_player(s, u)?.isAlive ?? false) {
        scores[u] = (scores[u] ?? 0) + counts[i];
      }
    }
    for (final MapEntry(key: u, value: card) in m.plays.entries) {
      final hand = m.hands[u];
      if (hand == null) continue;
      hand.remove(card);
      if (_player(s, u)?.isAlive ?? false) {
        _draw(
          m,
          u,
          s.seed,
          t.round,
          MemeDeck.poolOf(s.settings.memeCategories),
        );
      }
    }
    return _with(
      s,
      m,
      phase: GamePhase.roleReveal,
      endsAt: now.add(MemeRules.reveal),
      table: _copy(
        t,
        stage: MemeStage.reveal,
        scores: scores,
        entries: [
          for (final (i, u) in m.owners.indexed)
            MemeEntry(cardId: m.plays[u]!, ownerId: u, votes: counts[i]),
        ],
      ),
    );
  }

  ApplyResult _nextRound(GameState s, DateTime now) {
    final t = s.public.meme!;
    if (t.round >= t.rounds) return _end(s, now);
    final m = _Memory.fromJson(s.engineData)
      ..plays = {}
      ..owners = []
      ..votes = {};
    final round = t.round + 1;
    return Accepted(
      _with(
        s,
        m,
        phase: GamePhase.day,
        round: round,
        endsAt: now.add(MemeRules.pick),
        table: MemeTable(
          stage: MemeStage.pick,
          round: round,
          rounds: t.rounds,
          promptId: m.prompts[(round - 1) % m.prompts.length],
          scores: t.scores,
        ),
      ),
    );
  }

  ApplyResult _end(GameState s, DateTime now) {
    final t = s.public.meme!;
    final everyone = [for (final p in s.public.players) p.userId];
    final left = [
      for (final p in s.public.players)
        if (!p.isAlive) p.userId,
    ];
    final winners = topHalf(
      everyone: everyone,
      stillIn: [for (final p in s.public.alive) p.userId],
      scores: t.scores,
    );
    final draw = winners.length == everyone.length;
    final next = GameState(
      public: _public(
        s.public,
        phase: GamePhase.ended,
        endsAt: null,
        table: _copy(t, stage: MemeStage.ended, winners: draw ? [] : winners),
      ),
      roles: s.roles,
      settings: s.settings,
      seed: s.seed,
      engineData: s.engineData,
    );
    return Accepted(
      next,
      matchResult: MatchResult(
        roomId: s.public.roomId,
        matchId: s.public.matchId,
        stake: s.settings.stake,
        // Everyone tied: nobody wins or loses, stakes go back.
        winners: draw ? const [] : winners,
        losers: draw
            ? const []
            : [
                for (final u in everyone)
                  if (!winners.contains(u)) u,
              ],
        forfeited: draw ? const [] : left,
        endedAt: now,
      ),
    );
  }

  /// The better half of the table: the top `everyone.length ~/ 2` players
  /// still in by points (at least one), with everyone tied at the cut-off.
  static List<UserId> topHalf({
    required List<UserId> everyone,
    required List<UserId> stillIn,
    required Map<UserId, int> scores,
  }) {
    if (stillIn.isEmpty) return const [];
    final ranked = [...stillIn]
      ..sort((a, b) => (scores[b] ?? 0).compareTo(scores[a] ?? 0));
    var k = everyone.length ~/ 2;
    if (k < 1) k = 1;
    if (k > ranked.length) k = ranked.length;
    final cut = scores[ranked[k - 1]] ?? 0;
    return [
      for (final u in everyone)
        if (stillIn.contains(u) && (scores[u] ?? 0) >= cut) u,
    ];
  }

  // -------------------------------------------------------------- private

  @override
  PrivatePlayerState privateView(GameState state, UserId userId) {
    final t = state.public.meme;
    final m = _Memory.fromJson(state.engineData);
    final me = _player(state, userId);
    final inGame = me?.isAlive ?? false;
    final mine = m.owners.indexOf(userId);
    return PrivatePlayerState(
      userId: userId,
      role: Role.civilian,
      allowedActions: [
        if (inGame && t?.stage == MemeStage.pick) 'playMeme',
        if (inGame && t?.stage == MemeStage.vote) 'voteMeme',
      ],
      meme: MemeHand(
        cards: m.hands[userId] ?? const [],
        playedCard: t?.stage == MemeStage.ended ? null : m.plays[userId],
        myEntry: mine < 0 ? null : mine,
        votedEntry: m.votes[userId],
      ),
    );
  }

  // ------------------------------------------------------------- helpers

  Player? _player(GameState s, UserId u) {
    for (final p in s.public.players) {
      if (p.userId == u) return p;
    }
    return null;
  }

  List<UserId> _playedIn(GameState s, _Memory m) => [
    for (final p in s.public.players)
      if (m.plays.containsKey(p.userId)) p.userId,
  ];

  List<UserId> _votedIn(GameState s, _Memory m) => [
    for (final p in s.public.players)
      if (m.votes.containsKey(p.userId)) p.userId,
  ];

  GameState _with(
    GameState s,
    _Memory m, {
    required MemeTable table,
    GamePhase? phase,
    int? round,
    DateTime? endsAt,
  }) => GameState(
    public: _public(
      s.public,
      phase: phase,
      round: round,
      endsAt: endsAt ?? s.public.phaseEndsAt,
      table: table,
    ),
    roles: s.roles,
    settings: s.settings,
    seed: s.seed,
    engineData: m.toJson(),
  );

  PublicGameState _public(
    PublicGameState p, {
    required MemeTable table,
    GamePhase? phase,
    int? round,
    Object? endsAt = _keep,
    List<Player>? players,
  }) => PublicGameState(
    roomId: p.roomId,
    matchId: p.matchId,
    phase: phase ?? p.phase,
    round: round ?? p.round,
    phaseEndsAt: identical(endsAt, _keep) ? p.phaseEndsAt : endsAt as DateTime?,
    players: players ?? p.players,
    log: p.log,
    meme: table,
  );

  static const _keep = Object();

  MemeTable _copy(
    MemeTable t, {
    MemeStage? stage,
    List<UserId>? played,
    List<MemeEntry>? entries,
    List<UserId>? voted,
    Map<UserId, int>? scores,
    List<UserId>? winners,
  }) => MemeTable(
    stage: stage ?? t.stage,
    round: t.round,
    rounds: t.rounds,
    promptId: t.promptId,
    played: played ?? t.played,
    entries: entries ?? t.entries,
    voted: voted ?? t.voted,
    scores: scores ?? t.scores,
    winners: winners ?? t.winners,
  );
}

/// The hidden part of a meme match, kept in [GameState.engineData].
class _Memory {
  _Memory({
    required this.pile,
    required this.hands,
    required this.prompts,
    required this.plays,
    required this.owners,
    required this.votes,
    this.refills = 0,
  });

  final List<String> pile;
  final Map<UserId, List<String>> hands;
  final List<int> prompts;

  /// This round: who played which card.
  Map<UserId, String> plays;

  /// During voting and the reveal: the owner of each entry, by index.
  List<UserId> owners;

  /// This round: who voted for which entry.
  Map<UserId, int> votes;

  /// How many times the pile was refilled, so each refill shuffles anew.
  int refills;

  Json toJson() => {
    'pile': pile,
    'hands': hands,
    'prompts': prompts,
    'plays': plays,
    'owners': owners,
    'votes': votes,
    'refills': refills,
  };

  factory _Memory.fromJson(Json j) => _Memory(
    pile: decodeStringList(j['pile']),
    hands: {
      for (final e in ((j['hands'] as Map?) ?? const {}).entries)
        e.key as String: decodeStringList(e.value),
    },
    prompts: [for (final p in (j['prompts'] as List? ?? const [])) p as int],
    plays: {
      for (final e in ((j['plays'] as Map?) ?? const {}).entries)
        e.key as String: e.value as String,
    },
    owners: decodeStringList(j['owners']),
    votes: {
      for (final e in ((j['votes'] as Map?) ?? const {}).entries)
        e.key as String: e.value as int,
    },
    refills: j['refills'] as int? ?? 0,
  );

  static List<String> decodeStringList(Object? v) => [
    for (final e in (v as List? ?? const [])) e as String,
  ];
}

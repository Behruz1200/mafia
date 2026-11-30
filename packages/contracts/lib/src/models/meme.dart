import '../json.dart';
import 'ids.dart';

/// The meme party game, the app's second game next to Mafia.
///
/// Each round a funny situation is shown, every player plays one meme card
/// from their hand, then everyone votes for the funniest card (never their
/// own). Each vote is a point. After [MemeRules.rounds] rounds the most
/// points wins. The cards and situations are our own: the server only
/// knows their ids ([MemeDeck]); the app draws the faces and holds the
/// texts in every language.
abstract final class MemeRules {
  static const minPlayers = 3;
  static const maxPlayers = 8;
  static const handSize = 6;
  static const rounds = 8;

  /// Picking a card.
  static const pick = Duration(seconds: 40);

  /// Voting for the funniest card.
  static const vote = Duration(seconds: 25);

  /// Showing who played what and the points, before the next round.
  static const reveal = Duration(seconds: 8);
}

/// The kinds of meme cards a table can play with. The host picks one or
/// more in the waiting room (`RoomSettings.memeCategories`). Stored by
/// name: add new ones at the end.
enum MemeCategory {
  /// Photos of made-up people reacting.
  photos,

  /// Our drawn cartoon faces ([MemeDeck.cards]).
  faces,

  /// Made-up cartoon creatures reacting.
  images,

  /// Funny animals.
  cute,
}

/// Every card and situation id. Ids are stored in match records: add new
/// ones at the end and never rename.
abstract final class MemeDeck {
  /// The cards of [c]. Empty while that category has no pictures yet.
  static List<String> cardsOf(MemeCategory c) => switch (c) {
    MemeCategory.faces => cards,
    MemeCategory.photos => photos,
    MemeCategory.images => images,
    MemeCategory.cute => cute,
  };

  /// Categories that have cards to play with.
  static List<MemeCategory> get ready => [
    for (final c in MemeCategory.values)
      if (cardsOf(c).isNotEmpty) c,
  ];

  /// Every card of [categories] that has cards, or the drawn faces when
  /// none do.
  static List<String> poolOf(Iterable<MemeCategory> categories) {
    final pool = [
      for (final c in MemeCategory.values)
        if (categories.contains(c)) ...cardsOf(c),
    ];
    return pool.isEmpty ? cards : pool;
  }

  /// Photos of made-up people (pictures in the app's assets).
  static const photos = <String>[];

  /// Made-up cartoon creatures (pictures in the app's assets).
  static const images = <String>[];

  /// Funny animals (pictures in the app's assets).
  static const cute = <String>[];

  /// The drawn faces ([MemeCategory.faces]).
  static const cards = <String>[
    'suspicious', 'panic', 'cool', 'joy', 'sleepy', //
    'done', 'wow', 'meh', 'hurt', 'love', //
    'furious', 'fine', 'evil', 'silly', 'what', //
    'zen', 'awkward', 'winning', 'sure', 'gameover', //
    'nervous', 'genius', 'didyousee', 'cryinside', 'disappointed', //
    'takemoney', 'blank', 'boring', 'proud', 'whodid', //
    'natural', 'dealwithit', 'plottwist', 'loading', 'knewit', //
    'hehe', 'whyme', 'whatever', 'hype', 'no', //
  ];

  /// Situations are numbered 0 to [prompts] - 1; the app has the texts.
  static const prompts = 60;
}

/// Where a meme round is.
enum MemeStage {
  /// Everyone picks a card for the situation.
  pick,

  /// The played cards are shown without names; everyone votes.
  vote,

  /// Names and votes are shown; the next round starts soon.
  reveal,

  /// All rounds played; [MemeTable.winners] are set.
  ended,
}

/// One card played this round. During [MemeStage.vote] the owner is
/// hidden ([ownerId] null) and [votes] is 0; from [MemeStage.reveal] on
/// both are filled in.
class MemeEntry {
  const MemeEntry({required this.cardId, this.ownerId, this.votes = 0});

  final String cardId;
  final UserId? ownerId;
  final int votes;

  Json toJson() => {'cardId': cardId, 'ownerId': ownerId, 'votes': votes};

  factory MemeEntry.fromJson(Json j) => MemeEntry(
    cardId: j['cardId']! as String,
    ownerId: j['ownerId'] as String?,
    votes: j['votes'] as int? ?? 0,
  );
}

/// The meme game's table as everyone sees it
/// (`PublicGameState.meme`). Null in Mafia matches.
class MemeTable {
  const MemeTable({
    required this.stage,
    required this.round,
    required this.promptId,
    this.rounds = MemeRules.rounds,
    this.played = const [],
    this.entries = const [],
    this.voted = const [],
    this.scores = const {},
    this.winners = const [],
  });

  final MemeStage stage;

  /// 1-based.
  final int round;
  final int rounds;

  /// Index of this round's situation, 0 to `MemeDeck.prompts` - 1.
  final int promptId;

  /// Who has played a card this round (not which card).
  final List<UserId> played;

  /// The cards played, in a shuffled order. Empty while picking. Votes go
  /// to an entry by its index here (`VoteMeme.entry`).
  final List<MemeEntry> entries;

  /// Who has voted this round (not for what).
  final List<UserId> voted;

  /// Points so far, every player in the match.
  final Map<UserId, int> scores;

  /// Set at [MemeStage.ended]: the players with the most points.
  final List<UserId> winners;

  Json toJson() => {
    'stage': stage.name,
    'round': round,
    'rounds': rounds,
    'promptId': promptId,
    'played': played,
    'entries': [for (final e in entries) e.toJson()],
    'voted': voted,
    'scores': scores,
    'winners': winners,
  };

  factory MemeTable.fromJson(Json j) => MemeTable(
    stage: decodeEnum(MemeStage.values, j['stage']),
    round: j['round']! as int,
    rounds: j['rounds'] as int? ?? MemeRules.rounds,
    promptId: j['promptId']! as int,
    played: decodeStrings(j['played']),
    entries: decodeList(j['entries'], MemeEntry.fromJson),
    voted: decodeStrings(j['voted']),
    scores: {
      for (final e in ((j['scores'] as Map?) ?? const {}).entries)
        e.key as String: e.value as int,
    },
    winners: decodeStrings(j['winners']),
  );
}

/// What only one meme player sees (`PrivatePlayerState.meme`).
class MemeHand {
  const MemeHand({
    this.cards = const [],
    this.playedCard,
    this.myEntry,
    this.votedEntry,
  });

  /// Card ids in the player's hand.
  final List<String> cards;

  /// The card this player played this round, if any.
  final String? playedCard;

  /// During voting: the index of this player's own entry, which they may
  /// not vote for.
  final int? myEntry;

  /// The entry this player voted for this round, if any.
  final int? votedEntry;

  Json toJson() => {
    'cards': cards,
    'playedCard': playedCard,
    'myEntry': myEntry,
    'votedEntry': votedEntry,
  };

  factory MemeHand.fromJson(Json j) => MemeHand(
    cards: decodeStrings(j['cards']),
    playedCard: j['playedCard'] as String?,
    myEntry: j['myEntry'] as int?,
    votedEntry: j['votedEntry'] as int?,
  );
}

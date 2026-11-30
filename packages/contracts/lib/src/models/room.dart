import '../json.dart';
import 'ids.dart';
import 'meme.dart';
import 'role.dart';

enum RoomStatus { open, inMatch, closed }

/// Which game a room plays. Stored by name: add new ones at the end.
enum GameKind {
  /// The Mafia card game.
  mafia,

  /// The meme party game (`MemeRules`).
  meme,
}

enum RoomVisibility {
  /// Only joinable with the invite code.
  private,

  /// Can be found through quick match.
  public,
}

/// How long each timed phase lasts. The server enforces these.
class PhaseDurations {
  const PhaseDurations({
    this.roleReveal = const Duration(seconds: 10),
    this.night = const Duration(seconds: 30),
    this.day = const Duration(seconds: 120),
    this.voting = const Duration(seconds: 30),
    this.lastWord = const Duration(seconds: 15),
  });

  final Duration roleReveal;
  final Duration night;
  final Duration day;
  final Duration voting;

  /// How long an eliminated player has for their last word. They can end
  /// it sooner themselves.
  final Duration lastWord;

  Json toJson() => {
    'roleRevealSec': roleReveal.inSeconds,
    'nightSec': night.inSeconds,
    'daySec': day.inSeconds,
    'votingSec': voting.inSeconds,
    'lastWordSec': lastWord.inSeconds,
  };

  factory PhaseDurations.fromJson(Json j) => PhaseDurations(
    roleReveal: Duration(seconds: j['roleRevealSec']! as int),
    night: Duration(seconds: j['nightSec']! as int),
    day: Duration(seconds: j['daySec']! as int),
    voting: Duration(seconds: j['votingSec']! as int),
    // Older apps and stored settings have no last word yet.
    lastWord: Duration(seconds: j['lastWordSec'] as int? ?? 15),
  );
}

/// What the host picks when creating a room.
class RoomSettings {
  const RoomSettings({
    this.minPlayers = 6,
    this.maxPlayers = 12,
    this.stake = 0,
    this.visibility = RoomVisibility.private,
    this.roleCounts,
    this.durations = const PhaseDurations(),
    this.game = GameKind.mafia,
    this.memeCategories = const [MemeCategory.faces],
  });

  /// Meme rooms: which kinds of cards are dealt. The host picks them in
  /// the waiting room.
  final List<MemeCategory> memeCategories;

  /// Which game the room plays. Rooms from older apps are Mafia.
  final GameKind game;

  final int minPlayers;
  final int maxPlayers;

  /// Coins each player puts in at match start. 0 means a free match.
  /// The server decides whether a stake is allowed for a player (age,
  /// region); see `RegionPolicy`.
  final int stake;
  final RoomVisibility visibility;

  /// Fixed deal, e.g. `{mafia: 2, don: 1, doctor: 1, detective: 1}`, with
  /// civilians filling the rest. `null` lets the engine pick by player count.
  final Map<Role, int>? roleCounts;
  final PhaseDurations durations;

  Json toJson() => {
    'minPlayers': minPlayers,
    'maxPlayers': maxPlayers,
    'stake': stake,
    'visibility': visibility.name,
    'roleCounts': roleCounts?.map((k, v) => MapEntry(k.name, v)),
    'durations': durations.toJson(),
    'game': game.name,
    'memeCategories': [for (final c in memeCategories) c.name],
  };

  factory RoomSettings.fromJson(Json j) => RoomSettings(
    minPlayers: j['minPlayers']! as int,
    maxPlayers: j['maxPlayers']! as int,
    stake: j['stake']! as int,
    visibility: decodeEnum(RoomVisibility.values, j['visibility']),
    roleCounts: (j['roleCounts'] as Json?)?.map(
      (k, v) => MapEntry(Role.values.byName(k), v! as int),
    ),
    durations: PhaseDurations.fromJson(j['durations']! as Json),
    game: GameKind.values.asNameMap()[j['game']] ?? GameKind.mafia,
    memeCategories: switch ([
      for (final c in (j['memeCategories'] as List? ?? const []))
        ?MemeCategory.values.asNameMap()[c],
    ]) {
      final List<MemeCategory> l when l.isNotEmpty => l,
      _ => const [MemeCategory.faces],
    },
  );

  /// The same settings with other meme categories.
  RoomSettings withMemeCategories(List<MemeCategory> categories) =>
      RoomSettings(
        minPlayers: minPlayers,
        maxPlayers: maxPlayers,
        stake: stake,
        visibility: visibility,
        roleCounts: roleCounts,
        durations: durations,
        game: game,
        memeCategories: categories,
      );

  /// The same settings with other roles (the host's pick in the waiting
  /// room).
  RoomSettings withRoles(Map<Role, int>? roles) => RoomSettings(
    minPlayers: minPlayers,
    maxPlayers: maxPlayers,
    stake: stake,
    visibility: visibility,
    roleCounts: roles,
    durations: durations,
    game: game,
    memeCategories: memeCategories,
  );
}

/// A room as the server sends it to its members. Only the server changes it.
class Room {
  const Room({
    required this.id,
    required this.inviteCode,
    required this.hostId,
    required this.status,
    required this.settings,
    required this.memberIds,
    required this.createdAt,
    this.currentMatchId,
    this.memberNames = const {},
    this.notBackIds = const [],
    this.offlineIds = const [],
  });

  final RoomId id;
  final InviteCode inviteCode;
  final UserId hostId;
  final RoomStatus status;
  final RoomSettings settings;

  /// Everyone in the room, in seat order. The server only streams a room's
  /// game state to these users.
  final List<UserId> memberIds;

  /// Display names of [memberIds], so the waiting room can show who is
  /// seated before a match starts. May miss someone (older servers).
  final Map<UserId, String> memberNames;
  final MatchId? currentMatchId;
  final DateTime createdAt;

  /// Members still on the last match's results: they have not tapped Play
  /// again yet (`ComeBack`). The next match is dealt without them.
  final List<UserId> notBackIds;

  /// Members whose app is not connected right now (closed, locked phone,
  /// no network). The next match is dealt without them too.
  final List<UserId> offlineIds;

  /// Members who would get a card if the host started now.
  List<UserId> get readyIds => [
    for (final u in memberIds)
      if (!notBackIds.contains(u) && !offlineIds.contains(u)) u,
  ];

  Json toJson() => {
    'id': id,
    'inviteCode': inviteCode,
    'hostId': hostId,
    'status': status.name,
    'settings': settings.toJson(),
    'memberIds': memberIds,
    'memberNames': memberNames,
    'currentMatchId': currentMatchId,
    'createdAt': encodeTime(createdAt),
    'notBackIds': notBackIds,
    'offlineIds': offlineIds,
  };

  factory Room.fromJson(Json j) => Room(
    id: j['id']! as String,
    inviteCode: j['inviteCode']! as String,
    hostId: j['hostId']! as String,
    status: decodeEnum(RoomStatus.values, j['status']),
    settings: RoomSettings.fromJson(j['settings']! as Json),
    memberIds: decodeStrings(j['memberIds']),
    memberNames: {
      for (final e in ((j['memberNames'] as Map?) ?? const {}).entries)
        e.key as String: e.value as String,
    },
    currentMatchId: j['currentMatchId'] as String?,
    createdAt: decodeTime(j['createdAt']),
    notBackIds: decodeStrings(j['notBackIds']),
    offlineIds: decodeStrings(j['offlineIds']),
  );
}

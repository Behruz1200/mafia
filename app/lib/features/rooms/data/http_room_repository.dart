import 'dart:async';
import 'dart:convert';

import 'package:contracts/contracts.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

/// A refused room request, e.g. `room_full` or `insufficient_coins`.
/// [error.code] is the stable code the UI localises.
class RoomRequestFailed implements Exception {
  const RoomRequestFailed(this.status, this.error);
  final int status;
  final ApiError error;
  @override
  String toString() => 'RoomRequestFailed($status, ${error.code})';
}

/// The real [RoomRepository] (stream 2): REST for joining and leaving,
/// one realtime socket for everything live.
///
/// The socket reconnects on its own (1 s, 2 s, 4 s, then every 8 s) and
/// re-watches every room, and the server re-sends the room, public and
/// private state on each watch, so a dropped connection heals itself. The
/// server keeps a seat for 60 seconds.
class HttpRoomRepository implements RoomRepository {
  HttpRoomRepository({
    required this.baseUrl,
    required this.accessToken,
    http.Client? client,
    WebSocketChannel Function(Uri)? connect,
  }) : _http = client ?? http.Client(),
       _connect = connect ?? WebSocketChannel.connect;

  /// e.g. `https://api.example.uz`.
  final Uri baseUrl;

  /// The current access token, or null when signed out.
  final String? Function() accessToken;

  final http.Client _http;
  final WebSocketChannel Function(Uri) _connect;

  final _messages = StreamController<ServerMessage>.broadcast();
  final _watched = <RoomId>{};

  /// Each room's chat as the server last sent it, so a screen that opens
  /// later still shows the messages so far.
  final _chat = <RoomId, List<ChatMessage>>{};
  WebSocketChannel? _socket;
  StreamSubscription<Object?>? _sub;
  Timer? _retry;
  var _attempt = 0;
  var _closed = false;

  /// Every message from the server, for other features that share this
  /// socket (wallet updates, call grants).
  Stream<ServerMessage> get messages => _messages.stream;

  /// Errors the server sent back for actions, e.g. `not_your_turn`.
  Stream<SocketError> get errors => messages.whereType<SocketError>();

  // ---------------------------------------------------------------- REST

  @override
  Future<Room> createRoom(RoomSettings settings) => _postRoom(
    ApiRoutes.rooms,
    CreateRoomRequest(settings: settings).toJson(),
  );

  @override
  Future<Room> joinByCode(InviteCode code) =>
      _postRoom(ApiRoutes.joinRoom, JoinRoomRequest(inviteCode: code).toJson());

  @override
  Future<Room> quickMatch({GameKind game = GameKind.mafia}) =>
      _postRoom(ApiRoutes.quickMatch, QuickMatchRequest(game: game).toJson());

  @override
  Future<void> leave(RoomId roomId) async {
    _watched.remove(roomId);
    _sendFrame(UnwatchRoom(roomId));
    await _request('POST', ApiRoutes.leaveRoom(roomId), const {});
  }

  /// Re-reads a room, e.g. after the app was in the background. Fails
  /// with `room_not_found` (404) when the room is gone or I am not in it.
  Future<Room> fetchRoom(RoomId roomId) async =>
      Room.fromJson(await _request('GET', ApiRoutes.room(roomId), null));

  Future<Room> _postRoom(String path, Json body) async =>
      Room.fromJson(await _request('POST', path, body));

  Future<Json> _request(String method, String path, Json? body) async {
    final token = accessToken();
    final req = http.Request(method, baseUrl.resolve(path))
      ..headers['content-type'] = 'application/json'
      ..headers['accept'] = 'application/json';
    if (token != null) req.headers['authorization'] = 'Bearer $token';
    if (body != null) req.body = jsonEncode(body);
    final res = await http.Response.fromStream(await _http.send(req));
    final Object? decoded;
    try {
      decoded = res.body.isEmpty
          ? const <String, Object?>{}
          : jsonDecode(res.body);
    } on FormatException {
      throw RoomRequestFailed(
        res.statusCode,
        const ApiError(code: 'bad_response'),
      );
    }
    if (res.statusCode >= 400) {
      throw RoomRequestFailed(
        res.statusCode,
        decoded is Json && decoded['error'] is String
            ? ApiError.fromJson(decoded)
            : const ApiError(code: 'server_error'),
      );
    }
    return decoded! as Json;
  }

  // ------------------------------------------------------------- socket

  @override
  Stream<Room> watchRoom(RoomId roomId) =>
      _follow(roomId)
          .whereType<RoomUpdated>()
          .map((m) => m.room)
          .where((r) => r.id == roomId);

  @override
  Stream<PublicGameState> watchPublicState(RoomId roomId) =>
      _follow(roomId)
          .whereType<PublicStateUpdated>()
          .map((m) => m.state)
          .where((s) => s.roomId == roomId);

  @override
  Stream<PrivatePlayerState> watchMyState(RoomId roomId) =>
      _follow(roomId)
          .whereType<PrivateStateUpdated>()
          .where((m) => m.roomId == roomId)
          .map((m) => m.state);

  @override
  Stream<MatchResult> watchMatchEnd(RoomId roomId) =>
      _follow(roomId)
          .whereType<MatchEnded>()
          .map((m) => m.result)
          .where((r) => r.roomId == roomId);

  @override
  Future<void> send(RoomId roomId, GameAction action) async {
    _ensureSocket();
    _sendFrame(SendAction(roomId, action));
  }

  @override
  Stream<List<ChatMessage>> watchChat(RoomId roomId) async* {
    yield _chat[roomId] ?? const [];
    yield* _follow(roomId)
        .where(
          (m) =>
              (m is ChatPosted && m.message.roomId == roomId) ||
              (m is ChatHistory && m.roomId == roomId),
        )
        .map((_) => _chat[roomId] ?? const <ChatMessage>[]);
  }

  @override
  Future<void> sendChat(RoomId roomId, String text) async {
    _ensureSocket();
    _sendFrame(SendChat(roomId, text));
  }

  @override
  Stream<ChatReaction> watchReactions(RoomId roomId) =>
      _follow(roomId)
          .whereType<ReactionShown>()
          .map((m) => m.reaction)
          .where((r) => r.roomId == roomId);

  @override
  Future<void> sendReaction(RoomId roomId, String emoji) async {
    _ensureSocket();
    _sendFrame(SendReaction(roomId, emoji));
  }

  @override
  Future<void> setRoles(RoomId roomId, Map<Role, int>? roleCounts) async {
    _ensureSocket();
    _sendFrame(SetRoomRoles(roomId, roleCounts));
  }

  @override
  Future<void> setMemeCategories(
    RoomId roomId,
    List<MemeCategory> categories,
  ) async {
    _ensureSocket();
    _sendFrame(SetMemeCategories(roomId, categories));
  }

  @override
  Future<void> setHost(RoomId roomId, UserId userId) async {
    _ensureSocket();
    _sendFrame(SetHost(roomId, userId));
  }

  @override
  Future<void> comeBack(RoomId roomId) async {
    _ensureSocket();
    _sendFrame(ComeBack(roomId));
  }

  /// Keeps [_chat] up to date before listeners hear about a message.
  void _remember(ServerMessage m) {
    switch (m) {
      case ChatHistory(:final roomId, :final messages):
        _chat[roomId] = List.unmodifiable(messages);
      case ChatPosted(:final message):
        final list = _chat[message.roomId] ?? const <ChatMessage>[];
        if (list.any((x) => x.id == message.id)) return;
        final next = [...list, message];
        _chat[message.roomId] = List.unmodifiable(
          next.length > 200 ? next.sublist(next.length - 200) : next,
        );
      default:
        break;
    }
  }

  /// Messages for [roomId]. Subscribing (re-)sends `watchRoom`, so each new
  /// listener gets the current room and state straight away.
  ///
  /// When the last listener of a room goes (its screen closed, or the home
  /// screen only peeked at it), the room is no longer watched. Otherwise a
  /// room the player had left, or one that is gone, was asked for again on
  /// every reconnect and every return to the app, and each time the server
  /// answered `not_in_room`, shown over whatever room was open then.
  Stream<ServerMessage> _follow(RoomId roomId) {
    late final StreamController<ServerMessage> c;
    StreamSubscription<ServerMessage>? sub;
    c = StreamController<ServerMessage>(
      onListen: () {
        sub = _messages.stream.listen(c.add, onError: c.addError);
        _followers.update(roomId, (n) => n + 1, ifAbsent: () => 1);
        _watched.add(roomId);
        _ensureSocket();
        _sendFrame(WatchRoom(roomId));
      },
      onCancel: () {
        sub?.cancel();
        final left = (_followers[roomId] ?? 1) - 1;
        if (left > 0) {
          _followers[roomId] = left;
          return;
        }
        _followers.remove(roomId);
        if (_watched.remove(roomId)) _sendFrame(UnwatchRoom(roomId));
      },
    );
    return c.stream;
  }

  /// How many listeners follow each room right now.
  final _followers = <RoomId, int>{};

  /// Rooms the socket is asked to follow, for tests.
  Set<RoomId> get watchedRooms => Set.unmodifiable(_watched);

  void _ensureSocket() {
    if (_socket != null || _closed) return;
    final token = accessToken();
    if (token == null) return;
    final http = baseUrl.resolve(ApiRoutes.socket);
    final uri = http.replace(
      scheme: http.scheme == 'https' ? 'wss' : 'ws',
      queryParameters: {'token': token},
    );
    final ch = _connect(uri);
    _socket = ch;
    _sub = ch.stream.listen(
      (frame) {
        _attempt = 0;
        try {
          final m = ServerMessage.fromJson(jsonDecode(frame as String) as Json);
          _remember(m);
          _messages.add(m);
        } on Object {
          // A message type this app version does not know yet: skip it.
        }
      },
      onDone: _dropped,
      onError: (Object _) => _dropped(),
      cancelOnError: true,
    );
    ch.ready.then((_) {
      for (final id in _watched) {
        _sendFrame(WatchRoom(id));
      }
    }, onError: (Object _) {});
  }

  void _dropped() {
    _sub?.cancel();
    _socket = null;
    if (_closed) return;
    // Short waits: a seat is only kept for 60 seconds, so a player whose
    // network comes back must not sit out a long back-off.
    final secs = 1 << _attempt.clamp(0, 3);
    _attempt++;
    _retry?.cancel();
    _retry = Timer(Duration(seconds: secs), () {
      if (_watched.isNotEmpty) _ensureSocket();
    });
  }

  /// The app is back in front (phone unlocked, tab shown again): reconnect
  /// now instead of waiting for the next retry, and ask again for every
  /// room's state in case updates were missed while away.
  void wake() {
    if (_closed) return;
    if (_socket == null) {
      _retry?.cancel();
      _attempt = 0;
      _ensureSocket();
      return;
    }
    for (final id in _watched) {
      _sendFrame(WatchRoom(id));
    }
  }

  void _sendFrame(ClientMessage m) {
    final s = _socket;
    if (s == null) return; // sent again on (re)connect for watches
    try {
      s.sink.add(jsonEncode(m.toJson()));
    } on Object {
      // The socket is closing; _dropped will reconnect.
    }
  }

  /// Closes the socket for good, e.g. on sign-out.
  Future<void> close() async {
    _closed = true;
    _retry?.cancel();
    await _sub?.cancel();
    await _socket?.sink.close();
    _socket = null;
    await _messages.close();
    _http.close();
  }
}

extension on Stream<ServerMessage> {
  Stream<T> whereType<T>() => where((m) => m is T).cast<T>();
}

import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/last_room.dart';
import '../../core/providers.dart';
import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../game/ui/game_style.dart';
import '../game/ui/game_text.dart';
import '../game/ui/noir_art.dart';
import '../meme/meme_card.dart';
import '../meme/meme_text.dart';
import '../rooms/data/http_room_repository.dart';
import '../shop/data/http_wallet_repository.dart';
import 'widgets/create_room_sheet.dart';
import 'widgets/join_code_dialog.dart';

final _myProfileProvider = StreamProvider.autoDispose<UserProfile?>(
  (ref) => ref.watch(profileRepositoryProvider).watchMyProfile(),
);

/// Stream 6 (game UI) owns this folder: the home screen with quick match,
/// create a room and join with a code.
class LobbyScreen extends ConsumerStatefulWidget {
  const LobbyScreen({super.key});

  @override
  ConsumerState<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends ConsumerState<LobbyScreen> {
  bool _busy = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    unawaited(_resume());
    // Back in front after a while: coins and profile may have changed, so
    // read them again. Only while home is the screen on top, or it would
    // open the room a second time over the one already showing.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted && ModalRoute.of(context)?.isCurrent != false) {
          unawaited(_refresh());
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Takes the player back into the room they last had open if they are
  /// still seated there (after a reload, an app restart or in a second
  /// browser tab). True if it did.
  Future<bool> _resume() async {
    final store = ref.read(lastRoomStoreProvider);
    final id = await store.read();
    if (id == null || !mounted) return false;
    final me = ref.read(authRepositoryProvider).currentSession?.userId;
    Room? room;
    try {
      room = await ref
          .read(roomRepositoryProvider)
          .watchRoom(id)
          .first
          .timeout(const Duration(seconds: 5));
    } on Object {
      room = null; // gone, or not ours any more
    }
    final seated =
        room != null &&
        room.status != RoomStatus.closed &&
        (me == null || room.memberIds.contains(me));
    if (!seated) {
      await store.write(null);
      return false;
    }
    if (mounted) unawaited(context.push(Routes.room(id)));
    return mounted;
  }

  /// Re-reads coins and profile, and goes back into a running match if
  /// there is one. On a pull down, and by itself when the app comes back
  /// to the front.
  Future<void> _refresh() async {
    ref
      ..invalidate(_myProfileProvider)
      ..invalidate(balanceProvider);
    final wallet = ref.read(walletRepositoryProvider);
    try {
      if (wallet is HttpWalletRepository) await wallet.refresh();
    } on Object {
      // Shown as before; the wallet polls again on its own.
    }
    await _resume();
  }

  void _go(Room room) =>
      // Not awaited: the room screen leaves with `go(lobby)`, which never
      // completes this push, and awaiting it kept the lobby busy for good.
      unawaited(context.push(Routes.room(room.id)));

  Future<void> _open(Future<Room> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final room = await action();
      if (mounted) _go(room);
    } catch (e) {
      // Most likely still seated in a running game: go back to it.
      if (await _resume()) return;
      if (mounted) {
        final t = AppLocalizations.of(context);
        final text = e is RoomRequestFailed
            ? t.errorText(e.error.code, fallback: t.lobbyError) ?? t.lobbyError
            : t.lobbyError;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(text)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final rooms = ref.watch(roomRepositoryProvider);
    final balance = ref.watch(balanceProvider).value;
    final profile = ref.watch(_myProfileProvider).value;

    return Container(
      decoration: const BoxDecoration(gradient: GameStyle.lobbyGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            // The city at night along the bottom of the screen.
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Opacity(opacity: 0.35, child: SkylineStrip()),
            ),
            SafeArea(
              child: AbsorbPointer(
                absorbing: _busy,
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  color: GameStyle.crimson,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                    children: [
                      _TopBar(
                        name: profile?.displayName,
                        coins: balance?.available,
                      ),
                      const SizedBox(height: 22),
                      _Tagline(text: t.lobbyTagline, highlight: t.appTitle),
                      const SizedBox(height: 24),
                      _QuickMatchCard(
                        key: const ValueKey('quickMatch'),
                        title: t.quickMatch,
                        subtitle: t.lobbyQuickMatchHint,
                        onTap: () => _open(rooms.quickMatch),
                      ),
                      const SizedBox(height: 14),
                      _MemeGameCard(
                        key: const ValueKey('memeQuickMatch'),
                        onTap: () =>
                            _open(() => rooms.quickMatch(game: GameKind.meme)),
                      ),
                      const SizedBox(height: 14),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 12,
                          children: [
                            Expanded(
                              child: _ModeCard(
                                key: const ValueKey('createRoom'),
                                icon: Icons.style_rounded,
                                color: GameStyle.gold,
                                ghost: const FedoraIcon(
                                  size: 96,
                                  color: GameStyle.gold,
                                ),
                                title: t.createRoom,
                                subtitle: t.lobbyCreateRoomHint,
                                onTap: () async {
                                  final settings = await showCreateRoomSheet(
                                    context,
                                    available: balance?.available ?? 0,
                                    canStake: profile?.isAdult ?? false,
                                  );
                                  if (settings != null) {
                                    await _open(
                                      () => rooms.createRoom(settings),
                                    );
                                  }
                                },
                              ),
                            ),
                            Expanded(
                              child: _ModeCard(
                                key: const ValueKey('joinRoom'),
                                icon: Icons.vpn_key_rounded,
                                color: GameStyle.town,
                                ghost: const Icon(
                                  Icons.vpn_key_rounded,
                                  size: 74,
                                  color: GameStyle.town,
                                ),
                                title: t.joinRoom,
                                subtitle: t.lobbyJoinRoomHint,
                                onTap: () async {
                                  final code = await showJoinCodeDialog(
                                    context,
                                  );
                                  if (code != null) {
                                    await _open(() => rooms.joinByCode(code));
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _HowToPlay(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The player's avatar (opens the profile), a greeting and the coins
/// (open the shop).
class _TopBar extends StatelessWidget {
  const _TopBar({this.name, this.coins});

  final String? name;
  final int? coins;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final name = this.name;
    final bar = Row(
      spacing: 6,
      children: [
        Tooltip(
          message: t.profileTitle,
          child: Material(
            color: GameStyle.feltLight,
            borderRadius: BorderRadius.circular(15),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push(Routes.profile),
              child: SizedBox.square(
                dimension: 46,
                child: name == null || name.isEmpty
                    ? const Icon(Icons.person_rounded, color: GameStyle.muted)
                    : Center(
                        child: Text(
                          name.characters.first.toUpperCase(),
                          style: GameStyle.display(
                            18,
                            color: GameStyle.crimson,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: 6,
            children: [
              if (coins != null)
                Flexible(
                  child: CoinChip(
                    label: t.coins(coins!),
                    onTap: () => context.push(Routes.shop),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    if (name == null) return bar;
    // The greeting gets its own line under the avatar and coins.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 18,
      children: [
        bar,
        Text(
          t.lobbyGreeting(name),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: GameStyle.muted,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}

/// "Who is the Mafia tonight?" with the word Mafia in the accent colour.
class _Tagline extends StatelessWidget {
  const _Tagline({required this.text, required this.highlight});

  final String text;
  final String highlight;

  @override
  Widget build(BuildContext context) {
    final style = GameStyle.display(32);
    final at = highlight.isEmpty
        ? -1
        : text.toLowerCase().indexOf(highlight.toLowerCase());
    if (at < 0) return Text(text, style: style);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, at)),
          TextSpan(
            text: text.substring(at, at + highlight.length),
            style: TextStyle(
              color: GameStyle.crimson,
              shadows: [
                Shadow(
                  color: GameStyle.crimson.withValues(alpha: 0.75),
                  blurRadius: 18,
                ),
              ],
            ),
          ),
          TextSpan(text: text.substring(at + highlight.length)),
        ],
      ),
    );
  }
}

/// The big "play now" card: a rainy night street with a man in a fedora
/// waiting under a street lamp.
class _QuickMatchCard extends StatelessWidget {
  const _QuickMatchCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(28);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: GameStyle.glow(GameStyle.crimson),
      ),
      child: Material(
        color: const Color(0xFF170A30),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: GameStyle.crimson.withValues(alpha: 0.7),
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 236,
            child: Stack(
              children: [
                const Positioned.fill(child: NightCity(animate: true)),
                Positioned(
                  right: 18,
                  top: 18,
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: GameStyle.crimson,
                      boxShadow: [
                        BoxShadow(
                          color: GameStyle.crimson.withValues(alpha: 0.25),
                          spreadRadius: 6,
                        ),
                        BoxShadow(
                          color: GameStyle.crimson.withValues(alpha: 0.9),
                          blurRadius: 30,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      size: 36,
                      color: Colors.white,
                    ),
                  ),
                ),
                Positioned(
                  left: 22,
                  right: 22,
                  bottom: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GameStyle.display(26, color: Colors.white)
                            .copyWith(
                              shadows: const [
                                Shadow(color: Colors.black, blurRadius: 12),
                              ],
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontWeight: FontWeight.w600,
                          shadows: const [
                            Shadow(color: Colors.black, blurRadius: 8),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The meme game's big card: three meme cards fanned out and a gold play
/// button. A tap sits the player at an open meme table.
class _MemeGameCard extends StatelessWidget {
  const _MemeGameCard({super.key, required this.onTap});

  final VoidCallback onTap;

  static const _fan = ['joy', 'winning', 'panic'];

  @override
  Widget build(BuildContext context) {
    final m = MemeText.of(context);
    final radius = BorderRadius.circular(28);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: GameStyle.gold.withValues(alpha: 0.32),
            blurRadius: 30,
          ),
        ],
      ),
      child: Material(
        color: const Color(0xFF1B0B3A),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: GameStyle.gold.withValues(alpha: 0.75),
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 200,
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.4, -0.4),
                radius: 1.1,
                colors: [Color(0xFF5A2A8A), Color(0xFF1B0B3A)],
              ),
            ),
            child: Stack(
              children: [
                // The fan of cards, to the right of the title.
                Positioned(
                  right: 70,
                  top: 16,
                  width: 170,
                  height: 120,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final (i, id) in _fan.indexed)
                        Positioned(
                          left: i * 48.0,
                          top: const [12.0, 0.0, 16.0][i],
                          width: 70,
                          child: Transform.rotate(
                            angle: const [-0.21, 0.0, 0.21][i],
                            child: MemeCard(cardId: id),
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  right: 18,
                  top: 18,
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: GameStyle.gold,
                      boxShadow: [
                        BoxShadow(
                          color: GameStyle.gold.withValues(alpha: 0.25),
                          spreadRadius: 6,
                        ),
                        BoxShadow(
                          color: GameStyle.gold.withValues(alpha: 0.9),
                          blurRadius: 30,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      size: 34,
                      color: Palette.background,
                    ),
                  ),
                ),
                Positioned(
                  left: 22,
                  right: 22,
                  bottom: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.gameName,
                        style: GameStyle.display(26, color: Colors.white)
                            .copyWith(
                              shadows: const [
                                Shadow(color: Colors.black, blurRadius: 12),
                              ],
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        m.homeHint,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontWeight: FontWeight.w600,
                          shadows: const [
                            Shadow(color: Colors.black, blurRadius: 8),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.ghost,
  });

  /// Faint art in the bottom right corner.
  final Widget? ghost;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: GameStyle.card,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            if (ghost != null)
              Positioned(
                right: -10,
                bottom: -14,
                child: Opacity(opacity: 0.1, child: ghost),
              ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBlob(icon: icon, color: color),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: Palette.display,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: GameStyle.muted,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HowToPlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Palette.outlineSoft, width: 1.5),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: const IconBlob(
            icon: Icons.menu_book_rounded,
            color: GameStyle.moon,
            size: 36,
          ),
          title: Text(
            t.lobbyHowToPlay,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          children: [
            Text(
              t.lobbyRulesBody,
              style: const TextStyle(color: GameStyle.muted, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

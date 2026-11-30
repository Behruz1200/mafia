import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../call/call_view.dart';
import '../game/ui/game_style.dart';
import '../game/widgets/chat_panel.dart';
import '../game/widgets/phase_header.dart';
import '../game/widgets/player_table.dart';
import 'meme_card.dart';
import 'meme_text.dart';

/// The meme game's table: the cameras along the top, this round's
/// situation, then the player's hand (picking), the played cards (voting),
/// the round's result, or the final scores.
class MemeMatchView extends StatefulWidget {
  const MemeMatchView({
    super.key,
    required this.roomId,
    required this.state,
    required this.private,
    required this.me,
    required this.onPlay,
    required this.onVote,
    this.result,
    this.onPlayAgain,
    this.onHome,
  });

  final RoomId roomId;
  final PublicGameState state;
  final PrivatePlayerState? private;
  final UserId? me;
  final Future<void> Function(String cardId) onPlay;
  final Future<void> Function(int entry) onVote;

  /// The match's coins, once it ended.
  final MatchResult? result;
  final VoidCallback? onPlayAgain;
  final VoidCallback? onHome;

  @override
  State<MemeMatchView> createState() => _MemeMatchViewState();
}

class _MemeMatchViewState extends State<MemeMatchView> {
  /// The card I tapped this round, before or after playing it.
  String? _picked;
  int? _round;

  MemeTable get _table => widget.state.meme!;
  MemeHand? get _hand => widget.private?.meme;

  bool get _inGame =>
      widget.state.players.any((p) => p.userId == widget.me && p.isAlive);

  @override
  void didUpdateWidget(MemeMatchView old) {
    super.didUpdateWidget(old);
    if (_table.round != _round || _table.stage == MemeStage.ended) {
      _round = _table.round;
      _picked = null;
    }
  }

  String _name(UserId id, AppLocalizations t) => id == widget.me
      ? t.gameYou
      : widget.state.players
                .where((p) => p.userId == id)
                .map((p) => p.displayName)
                .firstOrNull ??
            '…';

  @override
  Widget build(BuildContext context) {
    final m = MemeText.of(context);
    final t = AppLocalizations.of(context);
    final table = _table;
    final s = widget.state;
    final stage = table.stage;
    final hand = _hand;

    final Widget content = switch (stage) {
      MemeStage.pick => _pickArea(m, table, hand),
      MemeStage.vote => _voteArea(m, table, hand),
      MemeStage.reveal => _RoundResult(
        table: table,
        players: s.players,
        me: widget.me,
        nameOf: (u) => _name(u, t),
      ),
      MemeStage.ended => _FinalScores(
        table: table,
        players: s.players,
        me: widget.me,
        result: widget.result,
        nameOf: (u) => _name(u, t),
        onHome: widget.onHome,
      ),
    };

    final Widget? action = switch (stage) {
      MemeStage.pick when _inGame => _playButton(m, hand),
      MemeStage.ended when widget.onPlayAgain != null => FilledButton(
        key: const ValueKey('memePlayAgain'),
        style: FilledButton.styleFrom(
          backgroundColor: GameStyle.gold,
          foregroundColor: Palette.background,
          minimumSize: const Size(0, 52),
        ),
        onPressed: widget.onPlayAgain,
        child: Text(t.gamePlayAgain, maxLines: 1),
      ),
      _ => null,
    };

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              if (stage != MemeStage.ended) ...[
                _PhaseBar(state: s, table: table, text: m),
                const SizedBox(height: 12),
              ],
              _SeatStrip(
                roomId: widget.roomId,
                players: s.players,
                me: widget.me,
                table: table,
              ),
              const SizedBox(height: 12),
              if (stage != MemeStage.ended) ...[
                _Situation(
                  label: m.situation,
                  text: m.prompt(table.promptId),
                  small: stage != MemeStage.pick,
                ),
                const SizedBox(height: 14),
              ],
              content,
              const SizedBox(height: 14),
              ChatPanel(
                roomId: widget.roomId,
                state: s,
                private: widget.private,
                me: widget.me,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: Palette.surfaceSheet,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SafeArea(
            top: false,
            child: CallControls(roomId: widget.roomId, trailing: action),
          ),
        ),
      ],
    );
  }

  Widget _pickArea(MemeText m, MemeTable table, MemeHand? hand) {
    final alive = widget.state.alive.length;
    final played = hand?.playedCard;
    final picked = _picked ?? played;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HintRow(
          left: _inGame ? m.yourCards : m.pickTitle,
          right: m.playedCount(table.played.length, alive),
        ),
        const SizedBox(height: 12),
        if (hand == null || hand.cards.isEmpty)
          Center(child: Text(m.waitingForCards))
        else
          _CardGrid(
            columns: 3,
            children: [
              for (final c in hand.cards)
                MemeCard(
                  key: ValueKey('hand-$c'),
                  cardId: c,
                  selected: picked == c,
                  badge: played == c ? m.yourCard : null,
                  badgeColor: GameStyle.town,
                  onTap: _inGame ? () => setState(() => _picked = c) : null,
                ),
            ],
          ),
      ],
    );
  }

  Widget? _playButton(MemeText m, MemeHand? hand) {
    final played = hand?.playedCard;
    final picked = _picked;
    final canSend = picked != null && picked != played;
    return FilledButton(
      key: const ValueKey('memePlay'),
      style: FilledButton.styleFrom(
        backgroundColor: GameStyle.crimson,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
      ),
      onPressed: canSend ? () => widget.onPlay(picked) : null,
      child: Text(
        canSend
            ? m.playThis
            : played != null
            ? m.played
            : m.tapACard,
        maxLines: 2,
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _voteArea(MemeText m, MemeTable table, MemeHand? hand) {
    final mine = hand?.myEntry;
    final voted = hand?.votedEntry;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HintRow(
          left: m.voteHint,
          right: m.votedCount(table.voted.length, widget.state.alive.length),
        ),
        const SizedBox(height: 16),
        _CardGrid(
          columns: 3,
          children: [
            for (final (i, e) in table.entries.indexed)
              MemeCard(
                key: ValueKey('entry-$i'),
                cardId: e.cardId,
                dimmed: i == mine,
                selected: i == voted,
                badge: i == mine
                    ? m.yourCard
                    : i == voted
                    ? m.yourVote
                    : null,
                badgeColor: i == voted ? GameStyle.gold : Palette.lavender,
                onTap: _inGame && i != mine && i != voted
                    ? () => widget.onVote(i)
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}

/// Phase name, round and countdown, in the style of the Mafia header.
class _PhaseBar extends StatelessWidget {
  const _PhaseBar({
    required this.state,
    required this.table,
    required this.text,
  });

  final PublicGameState state;
  final MemeTable table;
  final MemeText text;

  @override
  Widget build(BuildContext context) {
    final m = text;
    final last = table.round >= table.rounds;
    final (icon, title, sub, color) = switch (table.stage) {
      MemeStage.pick => (
        Icons.style_rounded,
        m.pickTitle,
        m.roundOf(table.round, table.rounds),
        GameStyle.gold,
      ),
      MemeStage.vote => (
        Icons.how_to_vote_rounded,
        m.voteTitle,
        m.roundOf(table.round, table.rounds),
        GameStyle.crimson,
      ),
      _ => (
        Icons.emoji_events_rounded,
        _winnerTitle(m),
        last ? m.finalIn : m.nextRoundIn,
        GameStyle.gold,
      ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Palette.outline, width: 1.5),
        gradient: const LinearGradient(
          colors: [Color(0xFF2A1C55), Palette.surface],
        ),
      ),
      child: Row(
        spacing: 12,
        children: [
          Icon(icon, color: color, size: 26),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GameStyle.display(16, color: color)),
                Text(
                  sub,
                  style: const TextStyle(
                    color: GameStyle.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          if (state.phaseEndsAt != null)
            Countdown(endsAt: state.phaseEndsAt!, color: GameStyle.crimson),
        ],
      ),
    );
  }

  String _winnerTitle(MemeText m) {
    final best = table.entries.fold<int>(
      0,
      (a, e) => e.votes > a ? e.votes : a,
    );
    return best == 0 ? m.roundResult : m.roundWinner(table.round);
  }
}

class _HintRow extends StatelessWidget {
  const _HintRow({required this.left, required this.right});

  final String left;
  final String right;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontWeight: FontWeight.w800, fontSize: 13);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Expanded(
          child: Text(left, style: style.copyWith(color: GameStyle.muted)),
        ),
        Text(right, style: style.copyWith(color: GameStyle.town)),
      ],
    );
  }
}

/// This round's situation on a bright card.
class _Situation extends StatelessWidget {
  const _Situation({
    required this.label,
    required this.text,
    required this.small,
  });

  final String label;
  final String text;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: EdgeInsets.all(small ? 13 : 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFE9E3FF)],
        ),
        boxShadow: [
          BoxShadow(
            color: Palette.lavender.withValues(alpha: 0.45),
            blurRadius: 26,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: Palette.display,
              fontWeight: FontWeight.w800,
              fontSize: 10.5,
              letterSpacing: 1.2,
              color: Color(0xFF6C2BD9),
            ),
          ),
          Text(
            text,
            style: TextStyle(
              fontFamily: Palette.display,
              fontWeight: FontWeight.w700,
              fontSize: small ? 14 : 17,
              height: 1.3,
              color: const Color(0xFF1A0F2E),
            ),
          ),
        ],
      ),
    );
  }
}

/// A grid of cards that leaves room for the badges over their top edge.
class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // Wide screens: cards no wider than 150.
        final cols = c.maxWidth > 560
            ? (c.maxWidth / 150).floor().clamp(columns, 8)
            : columns;
        const gap = 10.0;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap + 6,
          children: [
            for (final child in children) SizedBox(width: w, child: child),
          ],
        );
      },
    );
  }
}

/// Everyone's camera in a row: a tick once they played or voted, their
/// points so far. Tap a camera to see it full screen.
class _SeatStrip extends StatelessWidget {
  const _SeatStrip({
    required this.roomId,
    required this.players,
    required this.me,
    required this.table,
  });

  final RoomId roomId;
  final List<Player> players;
  final UserId? me;
  final MemeTable table;

  @override
  Widget build(BuildContext context) {
    final seats = [...players]..sort((a, b) => a.seat.compareTo(b.seat));
    final done = switch (table.stage) {
      MemeStage.pick => table.played,
      MemeStage.vote => table.voted,
      _ => const <UserId>[],
    };
    Widget face(UserId id, Widget placeholder) =>
        SeatVideo(userId: id, placeholder: placeholder);
    return SeatReactions(
      roomId: roomId,
      builder: (context, showing) => LayoutBuilder(
        builder: (context, c) {
          // Up to 4 across on a phone, so each camera stays big enough to
          // see a face; more players scroll sideways.
          final across = c.maxWidth > 560 ? 8 : 4;
          final w = ((c.maxWidth - 8 * (across - 1)) / across).clamp(
            60.0,
            120.0,
          );
          return SizedBox(
            height: w / 0.8,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: seats.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final p = seats[i];
                return SizedBox(
                  width: w,
                  child: SeatTile(
                    key: ValueKey('meme-seat-${p.userId}'),
                    player: p,
                    isMe: p.userId == me,
                    face: face,
                    onTap: () => showSeatCameras(
                      context,
                      seats: seats,
                      start: p.userId,
                      me: me,
                      face: face,
                    ),
                    overlay: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (showing[p.userId] != null)
                          ReactionPop(emoji: showing[p.userId]!),
                        Positioned(
                          right: 5,
                          top: 5,
                          child: done.contains(p.userId)
                              ? const _Tick()
                              : const SizedBox.shrink(),
                        ),
                        Positioned(
                          right: 6,
                          bottom: 20,
                          child: _Points(table.scores[p.userId] ?? 0),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick();

  @override
  Widget build(BuildContext context) => Container(
    width: 18,
    height: 18,
    decoration: const BoxDecoration(
      color: GameStyle.town,
      shape: BoxShape.circle,
    ),
    child: const Icon(Icons.check_rounded, size: 13, color: Palette.background),
  );
}

class _Points extends StatelessWidget {
  const _Points(this.points);

  final int points;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text('$points', style: GameStyle.display(11, color: GameStyle.gold)),
  );
}

/// Who played what this round and how many votes each got, the best card
/// big with a crown.
class _RoundResult extends StatelessWidget {
  const _RoundResult({
    required this.table,
    required this.players,
    required this.me,
    required this.nameOf,
  });

  final MemeTable table;
  final List<Player> players;
  final UserId? me;
  final String Function(UserId) nameOf;

  @override
  Widget build(BuildContext context) {
    final m = MemeText.of(context);
    final entries = [...table.entries]
      ..sort((a, b) => b.votes.compareTo(a.votes));
    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            m.nobodyPlayed,
            style: const TextStyle(color: GameStyle.muted),
          ),
        ),
      );
    }
    final best = entries.first.votes;
    final top = best > 0
        ? [
            for (final e in entries)
              if (e.votes == best) e,
          ]
        : <MemeEntry>[];
    final rest = [
      for (final e in entries)
        if (!top.contains(e)) e,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (top.isEmpty)
          Center(
            child: Text(
              m.noVotes,
              style: const TextStyle(
                color: GameStyle.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (top.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 30,
            children: [
              for (final e in top)
                Padding(
                  padding: const EdgeInsets.only(top: 22),
                  child: Column(
                    spacing: 8,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.topCenter,
                        children: [
                          SizedBox(
                            width: top.length == 1 ? 180 : 130,
                            child: MemeCard(cardId: e.cardId, selected: true),
                          ),
                          const Positioned(
                            top: -30,
                            child: Text('👑', style: TextStyle(fontSize: 32)),
                          ),
                        ],
                      ),
                      Text(
                        nameOf(e.ownerId ?? ''),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '+${e.votes}',
                        style: GameStyle.display(26, color: GameStyle.gold)
                            .copyWith(
                              shadows: [
                                Shadow(
                                  color: GameStyle.gold.withValues(alpha: 0.8),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (rest.isNotEmpty)
          _CardGrid(
            columns: 4,
            children: [
              for (final e in rest)
                Column(
                  spacing: 4,
                  children: [
                    MemeCard(cardId: e.cardId),
                    Text(
                      nameOf(e.ownerId ?? ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      m.votes(e.votes),
                      style: const TextStyle(
                        color: GameStyle.muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}

/// After the last round: who is the funniest, everyone's points, and the
/// coins each won or lost.
class _FinalScores extends StatelessWidget {
  const _FinalScores({
    required this.table,
    required this.players,
    required this.me,
    required this.result,
    required this.nameOf,
    required this.onHome,
  });

  final MemeTable table;
  final List<Player> players;
  final UserId? me;
  final MatchResult? result;
  final String Function(UserId) nameOf;
  final VoidCallback? onHome;

  /// Coins each player won (+) or lost (-), as the wallet settles them:
  /// winners split the pot after the house cut.
  Map<UserId, int> _coins() {
    final r = result;
    if (r == null || r.stake == 0 || r.cancelled) return const {};
    final n = r.winners.length + r.losers.length;
    final pot = r.stake * n;
    final share = (pot - pot * _houseCutPercent ~/ 100) ~/ r.winners.length;
    return {
      for (final u in r.winners) u: share - r.stake,
      for (final u in r.losers) u: -r.stake,
    };
  }

  /// The server's cut of each pot (`PostgresWallet.houseCutPercent`).
  static const _houseCutPercent = 10;

  @override
  Widget build(BuildContext context) {
    final m = MemeText.of(context);
    final t = AppLocalizations.of(context);
    final ranked = [...players]
      ..sort((a, b) {
        if (a.isAlive != b.isAlive) return a.isAlive ? -1 : 1;
        return (table.scores[b.userId] ?? 0).compareTo(
          table.scores[a.userId] ?? 0,
        );
      });
    final coins = _coins();
    final winners = table.winners.toSet();
    final draw = winners.isEmpty;
    final best = ranked.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const SizedBox(height: 4),
        Text(
          draw || best == null ? m.draw : m.funniest(nameOf(best.userId)),
          textAlign: TextAlign.center,
          style: GameStyle.display(
            22,
            color: draw ? Colors.white : GameStyle.gold,
          ),
        ),
        if (!draw)
          Text(
            m.topHalfWins,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: GameStyle.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        const SizedBox(height: 6),
        for (final (i, p) in ranked.indexed)
          _ScoreLine(
            rank: i + 1,
            name: nameOf(p.userId),
            player: p,
            points: table.scores[p.userId] ?? 0,
            coins: coins[p.userId],
            won: winners.contains(p.userId),
            left: !p.isAlive,
            text: m,
          ),
        const SizedBox(height: 4),
        if (onHome != null)
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: onHome,
            child: Text(t.gameBackToLobby),
          ),
      ],
    );
  }
}

class _ScoreLine extends StatelessWidget {
  const _ScoreLine({
    required this.rank,
    required this.name,
    required this.player,
    required this.points,
    required this.coins,
    required this.won,
    required this.left,
    required this.text,
  });

  final int rank;
  final String name;
  final Player player;
  final int points;
  final int? coins;
  final bool won;
  final bool left;
  final MemeText text;

  @override
  Widget build(BuildContext context) {
    final c = coins;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Palette.surface,
        gradient: won
            ? LinearGradient(
                colors: [
                  GameStyle.gold.withValues(alpha: 0.25),
                  Palette.surface,
                ],
              )
            : null,
        border: won
            ? Border.all(
                color: GameStyle.gold.withValues(alpha: 0.6),
                width: 1.5,
              )
            : null,
      ),
      child: Row(
        spacing: 12,
        children: [
          SizedBox(
            width: 22,
            child: Text(
              '$rank',
              style: GameStyle.display(14, color: GameStyle.muted),
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: SizedBox.square(
              dimension: 38,
              child: SeatPlaceholder(player: player),
            ),
          ),
          Expanded(
            child: Text(
              left ? '$name · ${text.youLeft}' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Text(text.points(points), style: GameStyle.display(13)),
          if (c != null)
            SizedBox(
              width: 64,
              child: Text(
                c > 0 ? '+$c' : '$c',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: c > 0 ? GameStyle.gold : GameStyle.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

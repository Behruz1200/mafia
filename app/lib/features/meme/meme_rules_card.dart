import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../game/ui/game_style.dart';
import 'meme_card.dart';
import 'meme_text.dart';

/// The meme game's rules in the waiting room, where Mafia rooms show the
/// role picker.
class MemeRulesCard extends StatelessWidget {
  const MemeRulesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final m = MemeText.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: GameStyle.gold.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          const SizedBox(width: 64, child: MemeCard(cardId: 'joy')),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Text(m.rulesTitle, style: GameStyle.display(15)),
                Text(
                  m.rulesBody,
                  style: const TextStyle(
                    color: GameStyle.muted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import '../game/ui/game_style.dart';
import 'meme_text.dart';

/// Each kind of meme card has its own colour, like a board of tags.
Color memeCategoryColor(MemeCategory c) => switch (c) {
  MemeCategory.photos => const Color(0xFFFF4D6D),
  MemeCategory.faces => const Color(0xFFB45CFF),
  MemeCategory.images => const Color(0xFF3D9BFF),
  MemeCategory.cute => const Color(0xFF2FD67B),
};

IconData _iconOf(MemeCategory c) => switch (c) {
  MemeCategory.photos => Icons.photo_camera_rounded,
  MemeCategory.faces => Icons.emoji_emotions_rounded,
  MemeCategory.images => Icons.image_rounded,
  MemeCategory.cute => Icons.pets_rounded,
};

/// The coloured kinds of meme cards, at the top of a meme room's waiting
/// room. The host taps them to choose what is dealt; everyone else sees the
/// choice. Kinds without cards yet show "soon" and can't be picked.
class MemeCategoryChips extends StatelessWidget {
  const MemeCategoryChips({super.key, required this.selected, this.onChanged});

  final List<MemeCategory> selected;

  /// Null when this player can't change them (not the host, or a
  /// quick-match table).
  final ValueChanged<List<MemeCategory>>? onChanged;

  @override
  Widget build(BuildContext context) {
    final m = MemeText.of(context);
    final ready = MemeDeck.ready;
    // Kinds with cards first, so the ones to tap are in view.
    final order = [
      ...ready,
      ...MemeCategory.values.where((c) => !ready.contains(c)),
    ];
    final chips = [
      for (final c in order)
        _Chip(
          label: m.category(c),
          icon: _iconOf(c),
          color: memeCategoryColor(c),
          on: selected.contains(c) && ready.contains(c),
          soon: ready.contains(c) ? null : m.soon,
          onTap: onChanged == null || !ready.contains(c)
              ? null
              : () => _toggle(c),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        // One row of tags, scrolled sideways on narrow phones.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(spacing: 8, children: chips),
        ),
        if (onChanged != null && ready.length > 1)
          Text(
            m.pickCategories,
            style: const TextStyle(color: GameStyle.muted, fontSize: 12),
          ),
      ],
    );
  }

  void _toggle(MemeCategory c) {
    final next = selected.contains(c)
        ? [...selected.where((x) => x != c)]
        : [...selected, c];
    // At least one kind stays picked.
    if (next.where(MemeDeck.ready.contains).isEmpty) return;
    onChanged!(next);
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.icon,
    required this.color,
    required this.on,
    this.soon,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool on;
  final String? soon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fade = soon != null ? 0.45 : 1.0;
    return Opacity(
      opacity: fade,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
            decoration: BoxDecoration(
              color: on ? color : color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: color, width: 1.5),
              boxShadow: on
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.5),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(
                  on ? Icons.check_circle_rounded : icon,
                  size: 16,
                  color: on ? Colors.white : color,
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: on ? Colors.white : color,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                if (soon != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      soon!,
                      style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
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

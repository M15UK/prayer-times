import 'package:flutter/material.dart';

/// A row of round icon tabs at the top of the app; the open one is filled,
/// the others are rings.
/// Each tab's name is its tooltip, which screen readers also hear.
class TopTabs extends StatelessWidget {
  const TopTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
    this.field,
  });

  final List<({IconData icon, String name})> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  /// Sky's colour behind the tabs, or null on the style's own band. The
  /// open tab is a filled circle (white on the sky) and the others are
  /// rings.
  final Color? field;

  @override
  Widget build(BuildContext context) {
    final field = this.field;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final (index, (:icon, :name)) in tabs.indexed)
            Semantics(
              selected: index == selected,
              child: index == selected
                  ? IconButton.filled(
                      icon: Icon(icon),
                      iconSize: 28,
                      padding: const EdgeInsets.all(14),
                      tooltip: name,
                      style: field == null
                          ? null
                          : IconButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: field,
                            ),
                      onPressed: () => onSelected(index),
                    )
                  : IconButton(
                      icon: Icon(icon),
                      iconSize: 28,
                      padding: const EdgeInsets.all(14),
                      tooltip: name,
                      // The closed tabs are rings: white on the sky, ink
                      // elsewhere.
                      style: IconButton.styleFrom(
                        foregroundColor: field == null ? null : Colors.white,
                        side: BorderSide(
                          color: field == null
                              ? Theme.of(context).colorScheme.outline
                              : Colors.white.withValues(alpha: 0.6),
                          width: 1.5,
                        ),
                      ),
                      onPressed: () => onSelected(index),
                    ),
            ),
        ],
      ),
    );
  }
}

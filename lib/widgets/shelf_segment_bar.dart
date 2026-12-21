import 'package:flutter/material.dart';

import '../models/reading_entry.dart';
import '../theme/app_theme.dart';

/// Page 2 & 13 three-shelf segmented selector:
/// Ingin dibaca | Sedang dibaca | Selesai
class ShelfSegmentBar extends StatelessWidget {
  const ShelfSegmentBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ReadingStatus selected;
  final ValueChanged<ReadingStatus> onSelected;

  @override
  Widget build(BuildContext context) {
    return OptionSegmentBar<ReadingStatus>(
      value: selected,
      onChanged: onSelected,
      options: ReadingStatus.values
          .map(
            (s) => SegmentOption<ReadingStatus>(
              value: s,
              label: s.label,
              key: Key('filter_${s.value}'),
            ),
          )
          .toList(),
    );
  }
}

class SegmentOption<T> {
  const SegmentOption({
    required this.value,
    required this.label,
    this.key,
  });

  final T value;
  final String label;
  final Key? key;
}

/// Reusable 2- or 3-segment pill control (minimum 48px touch height).
class OptionSegmentBar<T> extends StatelessWidget {
  const OptionSegmentBar({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<SegmentOption<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Row(
      children: [
        for (int i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Material(
              key: options[i].key,
              color: options[i].value == value
                  ? p.segmentActiveBg
                  : p.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: options[i].value == value
                    ? BorderSide.none
                    : BorderSide(color: p.hairline, width: 1),
              ),
              child: InkWell(
                onTap: () => onChanged(options[i].value),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 10,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      options[i].label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: options[i].value == value
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: options[i].value == value
                            ? p.segmentActiveFg
                            : p.inkMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

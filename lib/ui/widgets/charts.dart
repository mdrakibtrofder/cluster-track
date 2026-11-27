import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../logic/format.dart';
import '../../logic/stats.dart';

/// Vertical bars, one per time bucket, split into coloured parts per task.
class StackedBarChart extends StatelessWidget {
  const StackedBarChart({
    super.key,
    required this.buckets,
    required this.colorOf,
    this.height = 180,
  });

  final List<StatsBucket> buckets;
  final Color Function(String taskId) colorOf;
  final double height;

  static const double _labelHeight = 20;
  static const double _minBarSlot = 10;
  static const double _labelWidth = 40;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var max = Duration.zero;
    for (final bucket in buckets) {
      if (bucket.total > max) max = bucket.total;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tallest bar: ${formatDuration(max)}',
          style: theme.textTheme.labelSmall,
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = math.max(
              constraints.maxWidth,
              buckets.length * _minBarSlot,
            );
            final slot = width / math.max(buckets.length, 1);
            final labelEvery = math.max(1, (_labelWidth / slot).ceil());
            // Reversed so the newest bars are visible first when scrolling.
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: SizedBox(
                width: width,
                height: height + _labelHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < buckets.length; i++)
                      Expanded(
                        child: _Bar(
                          bucket: buckets[i],
                          fraction: max == Duration.zero
                              ? 0
                              : buckets[i].total.inMicroseconds /
                                  max.inMicroseconds,
                          maxHeight: height,
                          colorOf: colorOf,
                          label: i % labelEvery == 0 ? buckets[i].label : '',
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.bucket,
    required this.fraction,
    required this.maxHeight,
    required this.colorOf,
    required this.label,
  });

  final StatsBucket bucket;
  final double fraction;
  final double maxHeight;
  final Color Function(String taskId) colorOf;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = bucket.total;
    return Tooltip(
      message: '${bucket.detail}: ${formatDuration(total)}',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: total == Duration.zero
                ? ColoredBox(
                    color: theme.colorScheme.outlineVariant,
                    child: const SizedBox(height: 2),
                  )
                : ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                    child: SizedBox(
                      height: math.max(3, maxHeight * fraction),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final part in bucket.perTask.entries)
                            Expanded(
                              flex: math.max(1, part.value.inSeconds),
                              child: ColoredBox(color: colorOf(part.key)),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
          SizedBox(
            height: StackedBarChart._labelHeight,
            child: Text(
              label,
              softWrap: false,
              overflow: TextOverflow.visible,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class DonutSlice {
  const DonutSlice(this.color, this.value);

  final Color color;
  final double value;
}

class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.slices,
    required this.centerLabel,
    this.size = 180,
  });

  final List<DonutSlice> slices;
  final String centerLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _DonutPainter(slices),
          child: Center(
            child: Text(
              centerLabel,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.slices);

  final List<DonutSlice> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (sum, slice) => sum + slice.value);
    if (total <= 0) return;
    final thickness = size.shortestSide * 0.16;
    final rect = (Offset.zero & size).deflate(thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;

    var angle = -math.pi / 2;
    for (final slice in slices) {
      final sweep = slice.value / total * math.pi * 2;
      // A thin gap between slices, unless there is only one.
      final gap = slices.length > 1 ? math.min(0.02, sweep / 2) : 0.0;
      canvas.drawArc(
        rect,
        angle,
        sweep - gap,
        false,
        paint..color = slice.color,
      );
      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) => true;
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Shares the last text line with the timestamp instead of always adding a row.
class CompactMessageText extends StatelessWidget {
  const CompactMessageText({
    super.key,
    required this.text,
    required this.style,
    required this.trailing,
    required this.trailingWidth,
    required this.trailingHeight,
  });
  final String text;
  final TextStyle style;
  final Widget trailing;
  final double trailingWidth, trailingHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final effectiveStyle = DefaultTextStyle.of(context).style
          .merge(style)
          .copyWith(inherit: false);
      final direction = Directionality.of(context);
      final painter = TextPainter(
        text: TextSpan(text: text, style: effectiveStyle),
        textDirection: direction,
        textWidthBasis: TextWidthBasis.longestLine,
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
      )..layout(maxWidth: constraints.maxWidth);
      final lines = painter.computeLineMetrics();
      const gap = 8.0;
      final fits =
          direction == TextDirection.ltr &&
          (lines.isEmpty ||
              lines.last.width + gap + trailingWidth <= constraints.maxWidth);
      final width = lines.length <= 1 && fits
          ? math.max(trailingWidth, painter.width + gap + trailingWidth)
          : constraints.maxWidth;
      final height =
          math.max(painter.height, trailingHeight) +
          (fits ? 0 : trailingHeight + 2);
      painter.dispose();
      return SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            Text(
              text,
              style: effectiveStyle,
              textWidthBasis: TextWidthBasis.longestLine,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: SizedBox(
                width: trailingWidth,
                height: trailingHeight,
                child: trailing,
              ),
            ),
          ],
        ),
      );
    },
  );
}

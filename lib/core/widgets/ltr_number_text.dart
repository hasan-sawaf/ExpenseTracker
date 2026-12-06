import 'package:material_ui/material_ui.dart';

/// Isolates numbers, currency symbols, and +/- signs in LTR with tabular numerals,
/// preventing reversed signs in Arabic RTL layouts (mirrors `.num-ltr` in styles.css).
class LtrNumberText extends StatelessWidget {
  const LtrNumberText(
    this.text, {
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    super.key,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final mergedStyle = (style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        text,
        style: mergedStyle,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      ),
    );
  }
}

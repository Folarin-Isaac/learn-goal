import 'package:flutter/material.dart';

class WholeWordText extends StatelessWidget {
  const new(this.text, {this.style, this.textAlign, super.key});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        var widest = 0.0;
        for (final word in text.split(RegExp(r'\s+'))) {
          if (word.isEmpty) continue;
          final painter = TextPainter(
            text: TextSpan(text: word, style: base),
            textDirection: direction,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          if (painter.width > widest) widest = painter.width;
          painter.dispose();
        }
        final fontSize = base.fontSize;
        final available = constraints.maxWidth;
        final tooWide =
            fontSize != null && available.isFinite && widest > available;
        return Text(
          text,
          textAlign: textAlign,
          style: tooWide
              ? base.copyWith(fontSize: fontSize * (available / widest) * 0.98)
              : style,
        );
      },
    );
  }
}

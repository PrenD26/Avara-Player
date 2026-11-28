import 'dart:ui';

import 'package:flutter/material.dart';

enum AppStyle { classic, glass }

const accentColor = Color(0xFFFF8A4C);

/// Nilai tampilan yang berbeda antar tema.
@immutable
class StyleTokens extends ThemeExtension<StyleTokens> {
  const StyleTokens({required this.style});

  final AppStyle style;

  bool get isGlass => style == AppStyle.glass;
  double get tileRadius => isGlass ? 2 : 6;
  double get tileGap => isGlass ? 2 : 8;
  double get pagePadding => isGlass ? 0 : 32;
  double get controlRadius => isGlass ? 32 : 10;

  @override
  StyleTokens copyWith({AppStyle? style}) =>
      StyleTokens(style: style ?? this.style);

  @override
  StyleTokens lerp(StyleTokens? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

ThemeData buildTheme(AppStyle style) {
  final base = ThemeData(
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: accentColor,
      brightness: Brightness.dark,
    ).copyWith(primary: accentColor),
  );
  return base.copyWith(
    scaffoldBackgroundColor:
        style == AppStyle.glass ? Colors.black : const Color(0xFF0E0E10),
    extensions: [StyleTokens(style: style)],
  );
}

extension StyleContext on BuildContext {
  StyleTokens get tokens => Theme.of(this).extension<StyleTokens>()!;
}

/// Wadah kontrol: kaca buram pada tema Glass, warna solid pada Classic.
class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.padding,
    this.blur = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// Blur kaca. Matikan untuk elemen yang sering berubah agar tidak berat.
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(tokens.controlRadius);
    final box = Container(
      padding: padding ?? const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: radius,
        color: tokens.isGlass
            ? const Color(0xFF141418).withValues(alpha: 0.45)
            : const Color(0xFF1C1C20),
        border: tokens.isGlass
            ? Border.all(color: Colors.white.withValues(alpha: 0.28))
            : null,
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    if (!tokens.isGlass || !blur) return box;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: box,
      ),
    );
  }
}

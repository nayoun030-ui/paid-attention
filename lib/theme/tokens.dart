import 'package:flutter/material.dart';

class AppColors {
  static const neutral50 = Color(0xFFF7FAF9);
  static const neutral100 = Color(0xFFEEF3F2);
  static const neutral200 = Color(0xFFE1E9E8);
  static const neutral300 = Color(0xFFCBD6D5);
  static const neutral400 = Color(0xFFA9B8B6);
  static const neutral500 = Color(0xFF84938F);
  static const neutral600 = Color(0xFF5F6E6B);
  static const neutral700 = Color(0xFF3F4C4A);
  static const ink = Color(0xFF142221);
  static const white = Color(0xFFFFFFFF);
  static const mint100 = Color(0xFFDDF2EF);
  static const mint500 = Color(0xFF00B8AC);
  static const mint600 = Color(0xFF00968C);
  static const mint700 = Color(0xFF00746D);
  static const mint800 = Color(0xFF00514C);
  static const red50 = Color(0xFFFFECEE);
  static const red600 = Color(0xFFD6001C);
  static const yellow100 = Color(0xFFFFF4B8);
  static const yellow700 = Color(0xFFA88600);
  static const yellow800 = Color(0xFF6B5600);
}

class AppShadows {
  static const cardNeutral = [
    BoxShadow(color: Color(0x0D142221), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x1424302F), offset: Offset(0, 8), blurRadius: 20),
  ];

  static const floating = [
    BoxShadow(color: Color(0x3800968C), offset: Offset(0, 4), blurRadius: 10),
    BoxShadow(color: Color(0x29142221), offset: Offset(0, 14), blurRadius: 28),
  ];

  static const toast = [
    BoxShadow(color: Color(0x401664B0), offset: Offset(0, 4), blurRadius: 10),
    BoxShadow(color: Color(0x2E0A3263), offset: Offset(0, 14), blurRadius: 28),
  ];

  static const cardBrand = [
    BoxShadow(color: Color(0x2E00968C), offset: Offset(0, 2), blurRadius: 4),
    BoxShadow(color: Color(0x4D00B8AC), offset: Offset(0, 10), blurRadius: 24),
  ];
}

double figmaLineHeight(double size, double ratio) => (size * ratio).round() / size;

TextStyle noto(
  double size,
  FontWeight weight, {
  Color color = AppColors.ink,
  double? height,
  double letterSpacing = 0,
  TextDecoration? decoration,
}) {
  return TextStyle(
    fontFamily: 'NotoSansKR',
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
    color: color,
    height: height ?? figmaLineHeight(size, 1.2),
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: letterSpacing,
    decoration: decoration,
    decorationColor: color,
  );
}

TextStyle inter(double size, FontWeight weight, {Color color = AppColors.ink}) {
  return TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
    color: color,
    height: figmaLineHeight(size, 1.21),
    leadingDistribution: TextLeadingDistribution.even,
  );
}

TextStyle pixel(double size, {Color color = AppColors.ink, double letterSpacing = 0}) {
  return TextStyle(
    fontFamily: 'Silkscreen',
    fontSize: size,
    color: color,
    letterSpacing: letterSpacing,
    height: figmaLineHeight(size, 1.28),
    leadingDistribution: TextLeadingDistribution.even,
  );
}

const w400 = FontWeight.w400;
const w500 = FontWeight.w500;
const w700 = FontWeight.w700;

import 'package:flutter/material.dart';

/// White and a medium-deep green. Solid colours only, no gradients.
class AppColors {
  const AppColors._();

  static const primary = Color(0xFF138A5E);
  static const primaryDeep = Color(0xFF0F714D);
  static const primarySoft = Color(0xFFE4F5ED);

  /// Header blocks and dark-on-white accents.
  static const brand = Color(0xFF138A5E);
  static const brandRaised = Color(0xFF2B9C72);
  static const onBrandMuted = Color(0xFFDDF4EA);

  static const ink = Color(0xFF14271F);
  static const muted = Color(0xFF546B61);
  static const hint = Color(0xFF85978F);
  static const line = Color(0xFFDCEAE3);

  static const paper = Color(0xFFF7FBF9);
  static const surface = Color(0xFFFFFFFF);

  // Compatibility aliases used by the finance flows merged from the latest
  // backend/payment integration. They intentionally inherit this design system.
  static const emerald = primary;
  static const emeraldStrong = primaryDeep;
  static const financePrimary = primary;
  static const financePrimaryStrong = brandRaised;
  static const financeBackground = paper;
  static const financeSurfaceLow = primarySoft;
  static const financeLine = line;
  static const financeMuted = muted;

  static const success = Color(0xFF0F714D);
  static const successSoft = Color(0xFFE4F5ED);
  static const warning = Color(0xFF8F5B00);
  static const warningSoft = Color(0xFFFFF1D1);
  static const info = Color(0xFF1F5FA8);
  static const infoSoft = Color(0xFFE7F0FA);
  static const danger = Color(0xFFC23B3B);
  static const dangerSoft = Color(0xFFFCECEC);
}

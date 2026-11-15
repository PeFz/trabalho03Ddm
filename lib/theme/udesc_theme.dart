import 'package:flutter/material.dart';

class UdescColors {
  // Cores principais institucionais (inspiradas nos protótipos UDESC)
  static const Color primaryBlue = Color(0xFF0038A8);
  static const Color primaryBlueDark = Color(0xFF00287A);
  static const Color primaryBlueLight = Color(0xFFE8F0FE);
  static const Color accentBlue = Color(0xFF1D4ED8);

  // Fundos e superfícies
  static const Color scaffoldBg = Color(0xFFF5F7FB);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color surfaceTint = Color(0xFFF0F4FA);
  static const Color inputFill = Color(0xFFF2F5FA);
  static const Color borderLight = Color(0xFFE2E8F0);

  // Textos
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Status: Disponível / Pronta para Retirada / Nuvem Ativa (Verde)
  static const Color greenBg = Color(0xFFD1FAE5);
  static const Color greenSoftBg = Color(0xFFECFDF5);
  static const Color greenBorder = Color(0xFFA7F3D0);
  static const Color greenText = Color(0xFF047857);
  static const Color greenDot = Color(0xFF10B981);

  // Status: Reservado / Em Análise (Laranja / Âmbar / Azul Claro)
  static const Color amberBg = Color(0xFFFEF3C7);
  static const Color amberText = Color(0xFFB45309);
  static const Color amberDot = Color(0xFFF59E0B);

  static const Color analysisBg = Color(0xFFDBEAFE);
  static const Color analysisText = Color(0xFF1D4ED8);
  static const Color analysisDot = Color(0xFF2563EB);

  // Status: Devolvido / Concluído (Cinza Azulado)
  static const Color slateBg = Color(0xFFE2E8F0);
  static const Color slateText = Color(0xFF475569);
  static const Color slateDot = Color(0xFF64748B);

  // Status: Cancelado / Recusado / Erro (Vermelho)
  static const Color redBg = Color(0xFFFEE2E2);
  static const Color redText = Color(0xFFB91C1C);
  static const Color redDot = Color(0xFFEF4444);
}

class UdescTheme {
  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: UdescColors.primaryBlue,
        primary: UdescColors.primaryBlue,
        secondary: UdescColors.accentBlue,
        surface: UdescColors.cardBg,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: UdescColors.scaffoldBg,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: UdescColors.cardBg,
        foregroundColor: UdescColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: UdescColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE8EEF5), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: UdescColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: const TextStyle(
          color: UdescColors.textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE6ECF5), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: UdescColors.primaryBlue,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: UdescColors.redDot, width: 1.2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: UdescColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

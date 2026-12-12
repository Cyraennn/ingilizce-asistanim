import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Renk {
  static const pembe = Color(0xFFEC4899);
  static const koyuPembe = Color(0xFFBE185D);
  static const acik = Color(0xFFFFF1F6);
  static const balon = Color(0xFFFCE7F3);
  static const yesil = Color(0xFF16A34A);
  static const kirmizi = Color(0xFFDC2626);
  static const yazi = Color(0xFF3B1F2B);
  static const soluk = Color(0xFF9B7A88);

  static const gradyan = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF472B6), Color(0xFFEC4899), Color(0xFFDB2777)],
  );

  /// Senaryo kartları için yumuşak pastel tonlar.
  static const pasteller = [
    [Color(0xFFFFE4E6), Color(0xFFFECDD3)],
    [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
    [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
    [Color(0xFFEDE9FE), Color(0xFFDDD6FE)],
    [Color(0xFFDCFCE7), Color(0xFFBBF7D0)],
    [Color(0xFFFFEDD5), Color(0xFFFED7AA)],
    [Color(0xFFCCFBF1), Color(0xFF99F6E4)],
    [Color(0xFFFCE7F3), Color(0xFFFBCFE8)],
  ];

  static List<BoxShadow> golge([double g = 1]) => [
        BoxShadow(
          color: const Color(0xFFBE185D).withValues(alpha: 0.08 * g),
          blurRadius: 16 * g,
          offset: Offset(0, 4 * g),
        ),
      ];
}

ThemeData tema() {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: Renk.pembe, primary: Renk.pembe, surface: Colors.white),
    scaffoldBackgroundColor: Renk.acik,
    useMaterial3: true,
    fontFamily: GoogleFonts.nunito().fontFamily,
    appBarTheme: const AppBarTheme(
      backgroundColor: Renk.acik,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Renk.koyuPembe,
      centerTitle: true,
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Renk.pembe,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Renk.koyuPembe,
        side: const BorderSide(color: Color(0xFFF9A8D4)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Renk.yazi,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      showDragHandle: true,
    ),
  );
}

/// Pembe degrade daire içinde öğretmen simgesi.
class Avatar extends StatelessWidget {
  final double boyut;
  const Avatar({super.key, this.boyut = 32});
  @override
  Widget build(BuildContext context) => Container(
        width: boyut,
        height: boyut,
        alignment: Alignment.center,
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Renk.gradyan),
        child: Text('🌸', style: TextStyle(fontSize: boyut * 0.5)),
      );
}

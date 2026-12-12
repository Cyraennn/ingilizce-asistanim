import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Kelime kartı. [kutu] 0-5: ne kadar iyi bilindiği (Leitner kutusu).
class Kelime {
  final String en;
  final String tr;
  int kutu;
  int sonraki; // ms; bu zamandan önce tekrar sorulmaz

  Kelime(this.en, this.tr, {this.kutu = 0, this.sonraki = 0});

  Map<String, Object> toJson() => {'en': en, 'tr': tr, 'kutu': kutu, 'sonraki': sonraki};
  factory Kelime.fromJson(Map<String, dynamic> j) => Kelime(
        j['en'] as String,
        j['tr'] as String,
        kutu: (j['kutu'] as num?)?.toInt() ?? 0,
        sonraki: (j['sonraki'] as num?)?.toInt() ?? 0,
      );

  bool get vakti => DateTime.now().millisecondsSinceEpoch >= sonraki;

  /// Doğru bilinince bir üst kutuya çıkar, yanlışta başa döner.
  void cevapla(bool dogru) {
    const gunler = [0, 1, 2, 4, 8, 16];
    kutu = dogru ? (kutu + 1).clamp(0, 5) : 0;
    final bekle = dogru ? Duration(days: gunler[kutu]) : const Duration(minutes: 5);
    sonraki = DateTime.now().add(bekle).millisecondsSinceEpoch;
  }
}

class Depo {
  static late SharedPreferences _p;
  static Future<void> baslat() async => _p = await SharedPreferences.getInstance();

  static String get seviye => _p.getString('seviye') ?? 'A2';
  static set seviye(String s) => _p.setString('seviye', s);

  static List<Kelime> kelimeler() {
    final s = _p.getString('kelimeler');
    if (s == null) return [];
    return (jsonDecode(s) as List).map((e) => Kelime.fromJson(e)).toList();
  }

  static Future<void> kaydet(List<Kelime> liste) =>
      _p.setString('kelimeler', jsonEncode(liste.map((k) => k.toJson()).toList()));

  /// Yeni kelimeleri ekler (aynısı varsa atlar). Eklenen sayıyı döndürür.
  static Future<int> ekle(Iterable<Kelime> yeni) async {
    final liste = kelimeler();
    final var_ = liste.map((k) => k.en.toLowerCase()).toSet();
    var n = 0;
    for (final k in yeni) {
      if (k.en.trim().isEmpty || !var_.add(k.en.toLowerCase().trim())) continue;
      liste.add(k);
      n++;
    }
    if (n > 0) await kaydet(liste);
    return n;
  }
}

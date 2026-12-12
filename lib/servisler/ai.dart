import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

/// Kullanıcıya gösterilecek Türkçe hata.
class AiHatasi implements Exception {
  final String mesaj;
  const AiHatasi(this.mesaj);
  @override
  String toString() => mesaj;
}

class _Yogun implements Exception {
  final AiHatasi hata;
  const _Yogun(this.hata);
}

/// Sohbetteki tek mesaj. [resim] base64 JPEG (yalnız kullanıcı mesajında).
class Mesaj {
  final String rol; // 'user' | 'assistant'
  final String metin;
  final String? resim;
  const Mesaj(this.rol, this.metin, {this.resim});

  Map<String, Object> toJson() => {
        'role': rol,
        'content': resim == null
            ? metin
            : [
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:image/jpeg;base64,$resim'},
                },
                {'type': 'text', 'text': metin.isEmpty ? 'Bunu çöz.' : metin},
              ],
      };
}

class AiServisi {
  // Anahtar derlerken gömülür: tool/apk_derle.ps1 .openrouter_anahtar dosyasını okur.
  static const _anahtar = String.fromEnvironment('OPENROUTER_API_KEY');
  static final _adres = Uri.parse('https://openrouter.ai/api/v1/chat/completions');

  /// Ücretsiz modeller, gruplar halinde. Her grup tek istekte gönderilir
  /// (OpenRouter grup içinde sıradakine kendisi geçer); grup tamamen yoğunsa
  /// sonraki grup denenir. Hepsi resim okuyabiliyor.
  static const _gruplar = [
    [
      'nvidia/nemotron-3.5-super-vl:free',
      'google/gemma-4-31b-it:free',
      'google/gemma-4-26b-a4b-it:free',
    ],
    [
      'thinkingmachines/inkling:free',
      'dots-studio/dots-3-note-preview:free',
      'thinkingmachines/inkling-small:free',
    ],
  ];

  /// [sistem] talimatıyla birlikte sohbet geçmişini gönderir, cevap metnini döndürür.
  Future<String> sor(String sistem, List<Mesaj> gecmis) async {
    if (_anahtar.isEmpty) {
      throw const AiHatasi('API anahtarı yok. Uygulamayı tool/apk_derle.ps1 ile derle.');
    }
    final mesajlar = [
      {'role': 'system', 'content': sistem},
      // Eski resimleri tekrar göndermemek için sadece son mesajın resmi kalır.
      for (var i = 0; i < gecmis.length; i++)
        (i == gecmis.length - 1 ? gecmis[i] : Mesaj(gecmis[i].rol, gecmis[i].metin))
            .toJson(),
    ];

    AiHatasi sonHata = const AiHatasi('Beklenmeyen hata.');
    for (var tur = 0; tur < 2; tur++) {
      for (final grup in _gruplar) {
        try {
          return await _istek(grup, mesajlar);
        } on _Yogun catch (e) {
          sonHata = e.hata;
        }
      }
      await Future.delayed(const Duration(seconds: 3));
    }
    throw sonHata;
  }

  Future<String> _istek(List<String> modeller, List<Object> mesajlar) async {
    final http.Response yanit;
    try {
      yanit = await http
          .post(
            _adres,
            headers: {
              'Authorization': 'Bearer $_anahtar',
              'Content-Type': 'application/json',
              'X-Title': 'Ingilizce Asistanim',
            },
            body: jsonEncode({
              'models': modeller,
              'max_tokens': 4000,
              'messages': mesajlar,
            }),
          )
          .timeout(const Duration(seconds: 90));
    } on TimeoutException {
      throw const _Yogun(AiHatasi('Sunucu çok yavaş, tekrar dene.'));
    } catch (_) {
      throw const AiHatasi('Bağlantı kurulamadı. İnternetini kontrol et.');
    }

    if (yanit.statusCode == 401 || yanit.statusCode == 403) {
      throw const AiHatasi('API anahtarı geçersiz.');
    }
    if (yanit.statusCode == 429 || yanit.statusCode >= 500 || yanit.statusCode == 404) {
      throw const _Yogun(AiHatasi('Şu an çok yoğun, biraz bekleyip tekrar dene.'));
    }
    if (yanit.statusCode != 200) {
      throw AiHatasi('Sunucu hatası (${yanit.statusCode}).');
    }
    final govde = jsonDecode(utf8.decode(yanit.bodyBytes));
    final icerik = govde['choices']?[0]?['message']?['content'];
    if (icerik is! String || icerik.trim().isEmpty) {
      throw const _Yogun(AiHatasi('Boş cevap geldi, tekrar dene.'));
    }
    return icerik.trim();
  }

  /// Cevaptaki ilk { ... } bloğunu JSON olarak çözer; olmazsa null.
  static Map<String, dynamic>? jsonAyikla(String metin) {
    final bas = metin.indexOf('{');
    final son = metin.lastIndexOf('}');
    if (bas < 0 || son <= bas) return null;
    try {
      final j = jsonDecode(metin.substring(bas, son + 1));
      return j is Map<String, dynamic> ? j : null;
    } catch (_) {
      return null;
    }
  }

  /// Fotoğrafı en fazla 1280 px'e küçültüp base64 JPEG yapar (ayrı isolate'ta).
  static Future<String> resimHazirla(Uint8List bytes) => compute(_kucult, bytes);

  static String _kucult(Uint8List bytes) {
    final r = img.decodeImage(bytes);
    if (r == null) return base64Encode(bytes);
    final k = (r.width > 1280 || r.height > 1280)
        ? img.copyResize(r,
            width: r.width >= r.height ? 1280 : null,
            height: r.height > r.width ? 1280 : null)
        : r;
    return base64Encode(img.encodeJpg(k, quality: 82));
  }
}

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../servisler/depo.dart';
import '../tema.dart';

/// Sohbetlerde biriken kelimeler: kart çevirme ve çoktan seçmeli quiz.
class KartlarEkrani extends StatefulWidget {
  const KartlarEkrani({super.key});
  @override
  State<KartlarEkrani> createState() => KartlarEkraniState();
}

class KartlarEkraniState extends State<KartlarEkrani> {
  final _tts = FlutterTts()..setLanguage('en-US');
  final _rnd = Random();
  List<Kelime> _liste = [];
  Kelime? _soru;
  List<String> _siklar = [];
  String? _secilen;
  bool _quiz = true;
  bool _arkasi = false;

  @override
  void initState() {
    super.initState();
    yenile();
  }

  /// Sekmeye her gelindiğinde çağrılır (yeni kelimeler eklenmiş olabilir).
  void yenile() {
    setState(() => _liste = Depo.kelimeler());
    _sonraki();
  }

  void _sonraki() {
    if (_liste.isEmpty) return setState(() => _soru = null);
    final vakti = _liste.where((k) => k.vakti).toList();
    // Önce en az bilinenler; vakti gelen yoksa rastgele biri.
    vakti.sort((a, b) => a.kutu.compareTo(b.kutu));
    final aday = vakti.isNotEmpty ? vakti.take(5).toList() : _liste;
    final soru = aday[_rnd.nextInt(aday.length)];
    final diger = (_liste.where((k) => k != soru).map((k) => k.tr).toSet().toList()..shuffle(_rnd)).take(3);
    setState(() {
      _soru = soru;
      _siklar = ([soru.tr, ...diger]..shuffle(_rnd));
      _secilen = null;
      _arkasi = false;
    });
  }

  Future<void> _cevapla(bool dogru) async {
    _soru!.cevapla(dogru);
    await Depo.kaydet(_liste);
  }

  @override
  Widget build(BuildContext context) {
    if (_liste.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('📚', style: TextStyle(fontSize: 64)),
            SizedBox(height: 12),
            Text('Kelime kutun henüz boş',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Renk.yazi)),
            SizedBox(height: 6),
            Text('Sohbet ettikçe öğretmeninin önerdiği\nyeni kelimeler buraya kendiliğinden eklenecek.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Renk.soluk, height: 1.4)),
          ]),
        ),
      );
    }
    final ogrenilen = _liste.where((k) => k.kutu >= 4).length;
    final bekleyen = _liste.where((k) => k.vakti).length;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        _Istatistik('${_liste.length}', 'kelime', '📖'),
        const SizedBox(width: 10),
        _Istatistik('$ogrenilen', 'öğrenildi', '⭐'),
        const SizedBox(width: 10),
        _Istatistik('$bekleyen', 'tekrar bekliyor', '⏰'),
      ]),
      const SizedBox(height: 12),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: ogrenilen / _liste.length,
          minHeight: 8,
          backgroundColor: Colors.white,
          color: Renk.pembe,
        ),
      ),
      const SizedBox(height: 16),
      SegmentedButton<bool>(
        style: SegmentedButton.styleFrom(
          backgroundColor: Colors.white,
          selectedBackgroundColor: Renk.balon,
          selectedForegroundColor: Renk.koyuPembe,
          side: const BorderSide(color: Color(0xFFF9A8D4)),
        ),
        segments: [
          ButtonSegment(
              value: true, enabled: _liste.length >= 4, icon: const Icon(Icons.quiz_rounded), label: const Text('Quiz')),
          const ButtonSegment(value: false, icon: Icon(Icons.style_rounded), label: Text('Kartlar')),
        ],
        selected: {_quiz && _liste.length >= 4},
        onSelectionChanged: (s) {
          setState(() => _quiz = s.first);
          _sonraki();
        },
      ),
      const SizedBox(height: 16),
      if (_soru != null) (_quiz && _liste.length >= 4 ? _quizKarti() : _cevirmeKarti()),
      if (_quiz && _liste.length < 4)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('Quiz 4 kelimeden sonra açılır 🔒 Şimdilik kartlarla çalış.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black45)),
        ),
      const SizedBox(height: 24),
      ExpansionTile(
        backgroundColor: Colors.white,
        collapsedBackgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: const Icon(Icons.list_rounded, color: Renk.pembe),
        title: const Text('Tüm kelimeler', style: TextStyle(fontWeight: FontWeight.w700)),
        subtitle: const Text('Silmek için kelimeye uzun bas', style: TextStyle(fontSize: 12, color: Renk.soluk)),
        children: [
          for (final k in _liste.reversed)
            ListTile(
              dense: true,
              title: Text(k.en, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(k.tr),
              trailing: Text('⭐' * k.kutu.clamp(0, 5)),
              onLongPress: () async {
                _liste.remove(k);
                await Depo.kaydet(_liste);
                yenile();
              },
            ),
        ],
      ),
    ]);
  }

  Widget _kelimeBaslik() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(
          child: Text(_soru!.en,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Renk.koyuPembe)),
        ),
        IconButton(onPressed: () => _tts.speak(_soru!.en), icon: const Icon(Icons.volume_up, color: Renk.pembe)),
      ]);

  Widget _quizKarti() => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: Renk.golge()),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            _kelimeBaslik(),
            const SizedBox(height: 16),
            for (final s in _siklar)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(14),
                      side: BorderSide(
                        color: _secilen != null && s == _soru!.tr ? Renk.yesil : const Color(0xFFF9A8D4),
                        width: _secilen != null && s == _soru!.tr ? 2 : 1,
                      ),
                      backgroundColor: _secilen == null
                          ? null
                          : s == _soru!.tr
                              ? Renk.yesil.withValues(alpha: 0.15)
                              : s == _secilen
                                  ? Renk.kirmizi.withValues(alpha: 0.15)
                                  : null,
                    ),
                    onPressed: _secilen != null
                        ? null
                        : () {
                            setState(() => _secilen = s);
                            _cevapla(s == _soru!.tr);
                          },
                    child: Text(s, style: const TextStyle(fontSize: 16, color: Colors.black87)),
                  ),
                ),
              ),
            if (_secilen != null) ...[
              const SizedBox(height: 10),
              Text(_secilen == _soru!.tr ? 'Harika! 🎉' : 'Doğrusu: ${_soru!.tr}',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _secilen == _soru!.tr ? Renk.yesil : Renk.kirmizi)),
              const SizedBox(height: 8),
              FilledButton(onPressed: _sonraki, child: const Text('Sonraki')),
            ],
          ]),
        ),
      );

  Widget _cevirmeKarti() => Column(children: [
        GestureDetector(
          onTap: () => setState(() => _arkasi = !_arkasi),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            decoration: BoxDecoration(
              gradient: _arkasi ? Renk.gradyan : null,
              color: _arkasi ? null : Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: Renk.golge(),
            ),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: Center(
                child: _arkasi
                    ? Text(_soru!.tr,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white))
                    : _kelimeBaslik(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(_arkasi ? 'Biliyor muydun?' : 'Anlamını görmek için karta dokun',
            style: const TextStyle(color: Colors.black45)),
        if (_arkasi)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                    onPressed: () async {
                      await _cevapla(false);
                      _sonraki();
                    },
                    child: const Text('Bilmedim')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                    onPressed: () async {
                      await _cevapla(true);
                      _sonraki();
                    },
                    child: const Text('Bildim')),
              ),
            ]),
          ),
      ]);
}

class _Istatistik extends StatelessWidget {
  final String sayi, etiket, simge;
  const _Istatistik(this.sayi, this.etiket, this.simge);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: Renk.golge(0.7)),
          child: Column(children: [
            Text(simge, style: const TextStyle(fontSize: 20)),
            Text(sayi, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Renk.koyuPembe)),
            Text(etiket, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Renk.soluk)),
          ]),
        ),
      );
}

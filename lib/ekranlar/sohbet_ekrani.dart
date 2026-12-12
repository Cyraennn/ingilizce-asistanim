import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../servisler/ai.dart';
import '../servisler/depo.dart';
import '../talimatlar.dart';
import '../tema.dart';

class _Satir {
  final bool ben;
  final String metin;
  final List<Map<String, dynamic>> duzeltmeler;
  final List<Kelime> kelimeler;
  _Satir(this.ben, this.metin, {this.duzeltmeler = const [], this.kelimeler = const []});
}

/// Boş sohbette dokununca gönderilen hazır başlangıçlar.
const _oneriler = [
  ('☀️', 'Tell me about your day'),
  ('🎬', "Let's talk about movies"),
  ('🎵', 'I want to talk about music'),
  ('⏳', 'Help me practise past tense'),
  ('🍰', 'What is your favourite food?'),
  ('✈️', 'I want to plan a trip'),
];

/// İngilizce sohbet. [sesli] ise mikrofonla konuşulur ve cevaplar okunur.
/// [senaryo] verilirse AI o rolde sahneyi kendisi başlatır.
class SohbetEkrani extends StatefulWidget {
  final bool sesli;
  final String? senaryo;
  final String? baslik;
  const SohbetEkrani({super.key, this.sesli = false, this.senaryo, this.baslik});

  @override
  State<SohbetEkrani> createState() => _SohbetEkraniState();
}

class _SohbetEkraniState extends State<SohbetEkrani> with SingleTickerProviderStateMixin {
  final _ai = AiServisi();
  final _gecmis = <Mesaj>[];
  final _satirlar = <_Satir>[];
  final _yazi = TextEditingController();
  final _kaydir = ScrollController();
  final _tts = FlutterTts();
  final _stt = SpeechToText();
  late final _dalga = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  bool _bekliyor = false;
  bool _dinliyor = false;
  String _duyulan = '';

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('en-US');
    _tts.setSpeechRate(0.45);
    if (widget.senaryo != null) _gonder('Start the scene.', gizli: true);
  }

  @override
  void dispose() {
    _dalga.dispose();
    _tts.stop();
    _stt.stop();
    super.dispose();
  }

  void _dinlemeDurumu(bool d) {
    if (!mounted) return;
    setState(() => _dinliyor = d);
    d ? _dalga.repeat() : _dalga.stop();
  }

  Future<void> _gonder(String metin, {bool gizli = false}) async {
    metin = metin.trim();
    if (metin.isEmpty || _bekliyor) return;
    _yazi.clear();
    setState(() {
      _gecmis.add(Mesaj('user', metin));
      if (!gizli) _satirlar.add(_Satir(true, metin));
      _bekliyor = true;
    });
    _asagi();
    try {
      final ham = await _ai.sor(
        Talimatlar.sohbet(Depo.seviye, senaryo: widget.senaryo),
        _gecmis,
      );
      final j = AiServisi.jsonAyikla(ham);
      final cevap = (j?['cevap'] as String?)?.trim() ?? ham;
      final duz = [
        for (final d in (j?['duzeltmeler'] as List? ?? []))
          if (d is Map<String, dynamic>) d,
      ];
      final kel = [
        for (final k in (j?['kelimeler'] as List? ?? []))
          if (k is Map && k['en'] is String && k['tr'] is String)
            Kelime(k['en'], k['tr']),
      ];
      await Depo.ekle(kel);
      _gecmis.add(Mesaj('assistant', cevap));
      setState(() => _satirlar.add(_Satir(false, cevap, duzeltmeler: duz, kelimeler: kel)));
      if (widget.sesli) _tts.speak(cevap);
    } on AiHatasi catch (e) {
      _gecmis.removeLast();
      if (mounted) {
        if (!gizli) {
          _satirlar.removeLast();
          _yazi.text = metin;
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mesaj)));
      }
    } finally {
      if (mounted) setState(() => _bekliyor = false);
      _asagi();
    }
  }

  Future<void> _dinle() async {
    if (_dinliyor) {
      await _stt.stop();
      return;
    }
    await _tts.stop();
    final hazir = await _stt.initialize(
      onStatus: (s) {
        if (s == 'done' || s == 'notListening') _dinlemeDurumu(false);
      },
      onError: (_) => _dinlemeDurumu(false),
    );
    if (!hazir) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Mikrofon kullanılamıyor. İzin verdiğinden emin ol.')));
      }
      return;
    }
    _duyulan = '';
    _dinlemeDurumu(true);
    await _stt.listen(
      listenOptions: SpeechListenOptions(partialResults: true, localeId: 'en_US'),
      onResult: (r) {
        setState(() => _duyulan = r.recognizedWords);
        if (r.finalResult) _gonder(r.recognizedWords);
      },
    );
  }

  void _asagi() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_kaydir.hasClients) {
          _kaydir.animateTo(_kaydir.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) {
    final govde = Column(children: [
      Expanded(
        child: _satirlar.isEmpty && !_bekliyor
            ? _BosEkran(sesli: widget.sesli, sec: _gonder)
            : ListView.builder(
                controller: _kaydir,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                itemCount: _satirlar.length + (_bekliyor ? 1 : 0),
                itemBuilder: (_, i) => i == _satirlar.length
                    ? const _Yaziyor()
                    : _Gelis(child: _Balon(_satirlar[i], oku: () => _tts.speak(_satirlar[i].metin))),
              ),
      ),
      if (widget.sesli) _mikrofonAlani() else _yaziAlani(),
    ]);
    if (widget.baslik == null) return govde;
    return Scaffold(
      appBar: AppBar(title: Text(widget.baslik!, style: const TextStyle(fontWeight: FontWeight.w800))),
      body: SafeArea(child: govde),
    );
  }

  Widget _yaziAlani() => Container(
        margin: const EdgeInsets.fromLTRB(10, 2, 10, 10),
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: Renk.golge(),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          IconButton(
            onPressed: _bekliyor ? null : _dinle,
            icon: Icon(_dinliyor ? Icons.stop_circle_rounded : Icons.mic_none_rounded,
                color: _dinliyor ? Renk.kirmizi : Renk.pembe),
          ),
          Expanded(
            child: TextField(
              controller: _yazi,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 16, color: Renk.yazi),
              decoration: InputDecoration(
                hintText: _dinliyor ? (_duyulan.isEmpty ? 'Dinliyorum…' : _duyulan) : 'İngilizce yaz…',
                hintStyle: const TextStyle(color: Renk.soluk),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onSubmitted: _gonder,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(2),
            child: _GradyanDugme(
              onTap: _bekliyor ? null : () => _gonder(_yazi.text),
              child: const Icon(Icons.arrow_upward_rounded, color: Colors.white),
            ),
          ),
        ]),
      );

  Widget _mikrofonAlani() => Padding(
        padding: const EdgeInsets.only(bottom: 18, top: 6),
        child: Column(children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Container(
              key: ValueKey(_dinliyor),
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _dinliyor ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _bekliyor
                    ? 'Öğretmenin düşünüyor…'
                    : _dinliyor
                        ? (_duyulan.isEmpty ? 'Dinliyorum… İngilizce konuş' : '“$_duyulan”')
                        : 'Konuşmak için dokun',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _dinliyor ? Renk.yazi : Renk.koyuPembe,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: 150,
            height: 150,
            child: Stack(alignment: Alignment.center, children: [
              // Dinlerken dışa doğru yayılan halkalar.
              if (_dinliyor)
                for (var i = 0; i < 2; i++)
                  AnimatedBuilder(
                    animation: _dalga,
                    builder: (_, _) {
                      final t = (_dalga.value + i * 0.5) % 1;
                      return Container(
                        width: 84 + 66 * t,
                        height: 84 + 66 * t,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Renk.pembe.withValues(alpha: 0.28 * (1 - t)),
                        ),
                      );
                    },
                  ),
              GestureDetector(
                onTap: _bekliyor ? null : _dinle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _bekliyor ? null : Renk.gradyan,
                    color: _bekliyor ? Colors.grey.shade400 : null,
                    boxShadow: [BoxShadow(color: Renk.pembe.withValues(alpha: 0.45), blurRadius: 20, offset: const Offset(0, 6))],
                  ),
                  child: _bekliyor
                      ? const Padding(
                          padding: EdgeInsets.all(28),
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                        )
                      : Icon(_dinliyor ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 40),
                ),
              ),
            ]),
          ),
        ]),
      );
}

class _GradyanDugme extends StatelessWidget {
  final VoidCallback? onTap;
  final Widget child;
  const _GradyanDugme({required this.onTap, required this.child});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? 0.5 : 1,
        child: Material(
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: const BoxDecoration(gradient: Renk.gradyan),
            child: InkWell(
              onTap: onTap,
              child: SizedBox(width: 44, height: 44, child: Center(child: child)),
            ),
          ),
        ),
      );
}

/// Yeni balonun aşağıdan kayarak belirmesi.
class _Gelis extends StatelessWidget {
  final Widget child;
  const _Gelis({required this.child});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        builder: (_, t, c) => Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: c),
        ),
        child: child,
      );
}

class _BosEkran extends StatelessWidget {
  final bool sesli;
  final ValueChanged<String> sec;
  const _BosEkran({required this.sesli, required this.sec});
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        children: [
          const Center(child: Avatar(boyut: 84)),
          const SizedBox(height: 16),
          const Text('Hi there! 👋',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Renk.yazi)),
          const SizedBox(height: 6),
          Text(
            sesli
                ? 'Mikrofona dokun ve İngilizce konuş,\nben de sana sesli cevap vereyim.'
                : 'Benimle İngilizce sohbet et.\nHatalarını Türkçe açıklamayla düzelteceğim.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15.5, color: Renk.soluk, height: 1.4),
          ),
          const SizedBox(height: 28),
          const Text('Nereden başlayalım?',
              style: TextStyle(fontWeight: FontWeight.w800, color: Renk.koyuPembe)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (simge, metin) in _oneriler)
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => sec(metin),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Text('$simge  $metin', style: const TextStyle(color: Renk.yazi, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
          ]),
        ],
      );
}

/// Üç noktalı "yazıyor…" balonu.
class _Yaziyor extends StatefulWidget {
  const _Yaziyor();
  @override
  State<_Yaziyor> createState() => _YaziyorState();
}

class _YaziyorState extends State<_Yaziyor> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          const Avatar(),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20), topRight: Radius.circular(20),
                bottomRight: Radius.circular(20), bottomLeft: Radius.circular(6),
              ),
              boxShadow: Renk.golge(),
            ),
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) => Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: Transform.translate(
                      offset: Offset(0, -4 * max(0, sin((_c.value * 2 * pi) - i * 0.9))),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: Renk.pembe, shape: BoxShape.circle),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ]),
      );
}

class _Balon extends StatelessWidget {
  final _Satir s;
  final VoidCallback oku;
  const _Balon(this.s, {required this.oku});

  @override
  Widget build(BuildContext context) {
    final genislik = MediaQuery.of(context).size.width * 0.78;
    final balon = Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.fromLTRB(16, 11, s.ben ? 16 : 6, 11),
      decoration: BoxDecoration(
        gradient: s.ben ? Renk.gradyan : null,
        color: s.ben ? null : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft: Radius.circular(s.ben ? 20 : 6),
          bottomRight: Radius.circular(s.ben ? 6 : 20),
        ),
        boxShadow: Renk.golge(s.ben ? 0.6 : 1),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
          child: SelectableText(s.metin,
              style: TextStyle(fontSize: 16, height: 1.35, color: s.ben ? Colors.white : Renk.yazi)),
        ),
        if (!s.ben)
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: oku,
            icon: const Icon(Icons.volume_up_rounded, color: Renk.pembe, size: 20),
          ),
      ]),
    );

    if (s.ben) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: genislik), child: balon),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.only(top: 8), child: Avatar()),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: genislik),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            balon,
            if (s.duzeltmeler.isNotEmpty) _Duzeltmeler(s.duzeltmeler),
            if (s.kelimeler.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final k in s.kelimeler)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Renk.balon, borderRadius: BorderRadius.circular(12)),
                      child: Text.rich(TextSpan(children: [
                        const TextSpan(text: '✨ '),
                        TextSpan(text: k.en, style: const TextStyle(fontWeight: FontWeight.w800, color: Renk.koyuPembe)),
                        TextSpan(text: '  ${k.tr}', style: const TextStyle(color: Renk.yazi)),
                      ]), style: const TextStyle(fontSize: 13)),
                    ),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _Duzeltmeler extends StatelessWidget {
  final List<Map<String, dynamic>> liste;
  const _Duzeltmeler(this.liste);
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 2, bottom: 4),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('✏️  Küçük düzeltmeler',
              style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF92400E))),
          for (final d in liste) ...[
            const SizedBox(height: 8),
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
              Text('${d['yanlis'] ?? ''}',
                  style: const TextStyle(color: Renk.kirmizi, decoration: TextDecoration.lineThrough, fontSize: 15)),
              const Icon(Icons.arrow_forward_rounded, size: 16, color: Renk.soluk),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Renk.yesil.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('${d['dogru'] ?? ''}',
                    style: const TextStyle(color: Renk.yesil, fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ]),
            if ((d['aciklama'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text('${d['aciklama']}', style: const TextStyle(color: Color(0xFF78716C), fontSize: 13.5)),
              ),
          ],
        ]),
      );
}

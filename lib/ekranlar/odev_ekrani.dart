import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../servisler/ai.dart';
import '../talimatlar.dart';
import '../tema.dart';

/// Ödev yardımı: fotoğraf veya yazılı soru gönder, açıklamalı çözüm al.
/// Aynı ödev üzerine ek soru sorulabilir.
class OdevEkrani extends StatefulWidget {
  const OdevEkrani({super.key});
  @override
  State<OdevEkrani> createState() => _OdevEkraniState();
}

class _OdevEkraniState extends State<OdevEkrani> {
  final _ai = AiServisi();
  final _yazi = TextEditingController();
  final _gecmis = <Mesaj>[];
  Uint8List? _foto;
  bool _bekliyor = false;

  Future<void> _fotoSec(ImageSource kaynak) async {
    final x = await ImagePicker().pickImage(source: kaynak, maxWidth: 2400, imageQuality: 90);
    if (x == null) return;
    final b = await x.readAsBytes();
    setState(() {
      _foto = b;
      _gecmis.clear();
    });
  }

  Future<void> _gonder() async {
    final soru = _yazi.text.trim();
    final ilk = _gecmis.isEmpty;
    if (_bekliyor || (soru.isEmpty && (_foto == null || !ilk))) return;
    setState(() => _bekliyor = true);
    try {
      final resim = ilk && _foto != null ? await AiServisi.resimHazirla(_foto!) : null;
      _gecmis.add(Mesaj('user', soru.isEmpty ? 'Bu ödevi çöz ve açıkla.' : soru, resim: resim));
      final cevap = await _ai.sor(Talimatlar.odev, _gecmisIleResim());
      _gecmis.add(Mesaj('assistant', cevap.replaceAll('**', '').replaceAll(RegExp(r'^#+\s*', multiLine: true), '')));
      _yazi.clear();
    } on AiHatasi catch (e) {
      _gecmis.removeLast();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mesaj)));
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  /// AiServisi yalnız son mesajın resmini gönderir; ödevde fotoğraf hep
  /// ilk mesajda olduğundan, ek sorularda resmi son mesaja taşırız.
  List<Mesaj> _gecmisIleResim() {
    final resim = _gecmis.first.resim;
    if (resim == null || _gecmis.length == 1) return _gecmis;
    final son = _gecmis.last;
    return [..._gecmis.take(_gecmis.length - 1), Mesaj(son.rol, son.metin, resim: resim)];
  }

  void _sifirla() => setState(() {
        _foto = null;
        _gecmis.clear();
        _yazi.clear();
      });

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (_foto == null && _gecmis.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(gradient: Renk.gradyan, borderRadius: BorderRadius.circular(28)),
              child: const Column(children: [
                Text('📸', style: TextStyle(fontSize: 52)),
                SizedBox(height: 8),
                Text('Ödevinde takıldın mı?',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                SizedBox(height: 6),
                Text('Fotoğrafını çek, her soruyu nedeniyle birlikte\nadım adım Türkçe açıklayayım.',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 15, height: 1.4)),
              ]),
            ),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _fotoSec(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Fotoğraf çek'),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _fotoSec(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Galeriden'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
                ),
              ),
            ]),
            const SizedBox(height: 24),
            for (final (simge, metin) in const [
              ('📝', 'Boşluk doldurma ve test soruları'),
              ('🔤', 'Çeviri ve paragraf soruları'),
              ('✍️', 'Kompozisyon için örnek metin'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Text(simge, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Text(metin, style: const TextStyle(color: Renk.yazi, fontWeight: FontWeight.w600)),
                ]),
              ),
            const SizedBox(height: 8),
            const Text('…ya da sorunu aşağıya yazabilirsin.',
                textAlign: TextAlign.center, style: TextStyle(color: Renk.soluk)),
          ],
          if (_foto != null)
            Stack(children: [
              ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.memory(_foto!)),
              Positioned(
                right: 6,
                top: 6,
                child: IconButton.filled(
                  onPressed: _sifirla,
                  style: IconButton.styleFrom(backgroundColor: Colors.black54),
                  icon: const Icon(Icons.close),
                ),
              ),
            ]),
          for (final m in _gecmis)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: m.rol == 'user' ? Renk.balon : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: m.rol == 'user' ? null : Renk.golge(),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (m.rol != 'user') ...[
                  const Row(children: [
                    Avatar(boyut: 26),
                    SizedBox(width: 8),
                    Text('Çözüm', style: TextStyle(fontWeight: FontWeight.w800, color: Renk.koyuPembe)),
                  ]),
                  const SizedBox(height: 10),
                ],
                SelectableText(m.metin, style: const TextStyle(fontSize: 15.5, height: 1.5, color: Renk.yazi)),
              ]),
            ),
          if (_bekliyor)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Column(children: [
                CircularProgressIndicator(color: Renk.pembe),
                SizedBox(height: 12),
                Text('Sorular okunuyor, çözülüyor…', style: TextStyle(color: Renk.soluk)),
              ]),
            ),
          if (_gecmis.isNotEmpty && !_bekliyor)
            TextButton.icon(onPressed: _sifirla, icon: const Icon(Icons.add), label: const Text('Yeni ödev')),
        ]),
      ),
      Container(
        margin: const EdgeInsets.fromLTRB(10, 2, 10, 10),
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: Renk.golge()),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: TextField(
              controller: _yazi,
              minLines: 1,
              maxLines: 4,
              style: const TextStyle(fontSize: 16, color: Renk.yazi),
              decoration: InputDecoration(
                hintStyle: const TextStyle(color: Renk.soluk),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                hintText: _gecmis.isEmpty
                    ? (_foto == null ? 'Sorunu yaz…' : 'Not ekle (isteğe bağlı)')
                    : 'Anlamadığın yeri sor…',
              ),
            ),
          ),
          IconButton.filled(
            onPressed: _bekliyor ? null : _gonder,
            style: IconButton.styleFrom(backgroundColor: Renk.pembe, fixedSize: const Size(44, 44)),
            icon: const Icon(Icons.arrow_upward_rounded),
          ),
        ]),
      ),
    ]);
  }
}

import 'package:flutter/material.dart';

import 'ekranlar/kartlar_ekrani.dart';
import 'ekranlar/odev_ekrani.dart';
import 'ekranlar/senaryolar_ekrani.dart';
import 'ekranlar/sohbet_ekrani.dart';
import 'servisler/depo.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Depo.baslat();
  runApp(const Uygulama());
}

class Uygulama extends StatelessWidget {
  const Uygulama({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'İngilizce Asistanım',
        debugShowCheckedModeBanner: false,
        theme: tema(),
        home: const AnaEkran(),
      );
}

class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key});
  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  int _sekme = 0;
  final _kartlar = GlobalKey<KartlarEkraniState>();
  late final _ekranlar = [
    const SohbetEkrani(),
    const SohbetEkrani(sesli: true),
    const SenaryolarEkrani(),
    KartlarEkrani(key: _kartlar),
    const OdevEkrani(),
  ];
  static const _basliklar = ['Sohbet', 'Konuş', 'Senaryolar', 'Kelimeler', 'Ödev Yardımı'];

  Future<void> _seviyeSec() async {
    const seviyeler = {
      'A1': 'Yeni başlıyorum',
      'A2': 'Temel',
      'B1': 'Orta',
      'B2': 'İyi',
      'C1': 'İleri',
    };
    final s = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('İngilizce seviyen', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          for (final e in seviyeler.entries)
            ListTile(
              leading: Text(e.key, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Renk.pembe)),
              title: Text(e.value),
              trailing: Depo.seviye == e.key ? const Icon(Icons.check, color: Renk.pembe) : null,
              onTap: () => Navigator.pop(c, e.key),
            ),
        ]),
      ),
    );
    if (s != null) setState(() => Depo.seviye = s);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_basliklar[_sekme], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
        leading: const Padding(padding: EdgeInsets.all(10), child: Avatar()),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _seviyeSec,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.school_rounded, size: 18, color: Renk.pembe),
                    const SizedBox(width: 4),
                    Text(Depo.seviye, style: const TextStyle(fontWeight: FontWeight.w800, color: Renk.koyuPembe)),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(child: IndexedStack(index: _sekme, children: _ekranlar)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _sekme,
        backgroundColor: Colors.white,
        indicatorColor: Renk.balon,
        onDestinationSelected: (i) {
          setState(() => _sekme = i);
          if (i == 3) _kartlar.currentState?.yenile();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Sohbet'),
          NavigationDestination(icon: Icon(Icons.mic_none), selectedIcon: Icon(Icons.mic), label: 'Konuş'),
          NavigationDestination(icon: Icon(Icons.theater_comedy_outlined), selectedIcon: Icon(Icons.theater_comedy), label: 'Senaryo'),
          NavigationDestination(icon: Icon(Icons.style_outlined), selectedIcon: Icon(Icons.style), label: 'Kelimeler'),
          NavigationDestination(icon: Icon(Icons.camera_alt_outlined), selectedIcon: Icon(Icons.camera_alt), label: 'Ödev'),
        ],
      ),
    );
  }
}

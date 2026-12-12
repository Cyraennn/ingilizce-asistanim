import 'package:flutter/material.dart';

import '../talimatlar.dart';
import '../tema.dart';
import 'sohbet_ekrani.dart';

class SenaryolarEkrani extends StatelessWidget {
  const SenaryolarEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(slivers: [
      const SliverPadding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
        sliver: SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Bir sahne seç, rolüne gir 🎭',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Renk.yazi)),
            SizedBox(height: 4),
            Text('Öğretmenin karşı tarafı oynar; sen gerçek hayattaki gibi cevap ver.',
                style: TextStyle(color: Renk.soluk)),
          ]),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.all(14),
        sliver: SliverGrid.count(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.12,
          children: [
            for (var i = 0; i < senaryolar.length; i++) _kart(context, i),
          ],
        ),
      ),
    ]);
  }

  Widget _kart(BuildContext context, int i) {
    final (simge, ad, kisa, sahne) = senaryolar[i];
    final renk = Renk.pasteller[i % Renk.pasteller.length];
    return Material(
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: renk),
        ),
        child: InkWell(
          onTap: () => _ac(context, simge, ad, sahne),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(simge, style: const TextStyle(fontSize: 26)),
              ),
              const Spacer(),
              Text(ad, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Renk.yazi)),
              const SizedBox(height: 2),
              Text(kisa, style: const TextStyle(fontSize: 13, color: Color(0xFF6B5560))),
            ]),
          ),
        ),
      ),
    );
  }

  void _ac(BuildContext context, String simge, String ad, String sahne) async {
    final sesli = await showModalBottomSheet<bool>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(simge, style: const TextStyle(fontSize: 44)),
            const SizedBox(height: 4),
            Text(ad, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Renk.yazi)),
            const SizedBox(height: 4),
            const Text('Nasıl oynamak istersin?', style: TextStyle(color: Renk.soluk)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: () => Navigator.pop(c, false),
                  icon: const Icon(Icons.keyboard_rounded),
                  label: const Text('Yazarak'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: () => Navigator.pop(c, true),
                  icon: const Icon(Icons.mic_rounded),
                  label: const Text('Konuşarak'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
    if (sesli == null || !context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SohbetEkrani(sesli: sesli, senaryo: sahne, baslik: '$simge $ad')),
    );
  }
}

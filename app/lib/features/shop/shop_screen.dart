import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/whatsapp.dart';
import '../../core/widgets/geelo.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';

/// Shop: spend points (Dhibco) on a streak freeze or a heart refill.
class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final p = ref.watch(progressProvider);
    final s = ref.watch(settingsProvider);
    final n = ref.read(progressProvider.notifier);

    void toast(String m) => ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  So.tabShop,
                  style: AppText.title.copyWith(color: c.ink),
                ),
              ),
              _PointsPill(points: p.points),
            ],
          ),
          const SizedBox(height: 20),
          _ShopItem(
            icon: Icons.shield_outlined,
            iconColor: c.primary,
            iconBg: c.primarySoft,
            title: So.streakFreeze,
            body: p.streakFreezes > 0
                ? '${So.streakFreezeBody} · ${So.youHave} ${p.streakFreezes}'
                : So.streakFreezeBody,
            price: s.streakFreezePrice,
            canBuy: p.points >= s.streakFreezePrice,
            onBuy: () =>
                toast(n.buyStreakFreeze() ? So.bought : So.notEnoughPoints),
          ),
          const SizedBox(height: 12),
          _ShopItem(
            icon: Icons.favorite_border_rounded,
            iconColor: c.red,
            iconBg: c.redSoft,
            title: So.heartRefill,
            body: So.heartRefillBody,
            price: s.heartRefillPrice,
            canBuy: p.points >= s.heartRefillPrice && p.hearts < p.maxHearts,
            onBuy: () {
              if (p.hearts >= p.maxHearts) return toast(So.heartsFull);
              toast(n.buyHeartRefill() ? So.bought : So.notEnoughPoints);
            },
          ),
          const SizedBox(height: 24),
          if (!p.isPlusAt(DateTime.now()))
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: c.navy,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  const Geelo(size: 90, mood: GeeloMood.cheer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EngliSom Plus',
                          style: AppText.heading.copyWith(color: c.gold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          So.plusBody,
                          style: AppText.label.copyWith(
                            color: const Color(0xFFF3F2FF),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: c.gold,
                            foregroundColor: c.onGold,
                            minimumSize: const Size(96, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () async {
                            final ok = await openWhatsApp(
                              s.whatsappNumber,
                              So.plusMessage,
                            );
                            if (!ok) toast(So.whatsappMissing);
                          },
                          child: Text(
                            So.see.toUpperCase(),
                            style: AppText.button.copyWith(color: c.onGold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PointsPill extends StatelessWidget {
  const _PointsPill({required this.points});
  final int points;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: '${So.points}: $points',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: c.primarySoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_rounded, color: c.primary, size: 20),
            const SizedBox(width: 4),
            Text('$points', style: AppText.stat.copyWith(color: c.primary)),
          ],
        ),
      ),
    );
  }
}

class _ShopItem extends StatelessWidget {
  const _ShopItem({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.body,
    required this.price,
    required this.canBuy,
    required this.onBuy,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String body;
  final int price;
  final bool canBuy;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: iconColor, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.heading.copyWith(color: c.ink)),
                Text(body, style: AppText.label.copyWith(color: c.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: '${So.buy} $title, $price ${So.points}',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onBuy,
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: canBuy ? c.primarySoft : c.track,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: canBuy ? c.primary : c.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: canBuy ? c.primary : c.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$price',
                      style: AppText.stat.copyWith(
                        color: canBuy ? c.primary : c.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

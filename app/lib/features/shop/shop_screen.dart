import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio.dart';
import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/whatsapp.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/tab_page.dart';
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

    final plus = p.isPlusAt(DateTime.now());

    void toast(String m) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(m)));
    }

    /// [error] is null when it was bought.
    void bought(String? error) {
      if (error == null) ref.read(audioProvider).effect(Sfx.coin);
      toast(error ?? So.bought);
    }

    return TabPage(
      title: So.tabShop,
      picture: 'assets/pictures/market.webp',
      children: [
        HeroCard(
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.star_rounded, color: c.gold, size: 38),
                  const SizedBox(width: 8),
                  Expanded(
                    child: HeroNumber(value: p.points, label: So.points),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _Owned(
                    icon: Icons.favorite_rounded,
                    value: plus ? '∞' : '${p.hearts}/${p.maxHearts}',
                    label: So.hearts,
                  ),
                  const SizedBox(width: 12),
                  _Owned(
                    icon: Icons.shield_rounded,
                    value: '${p.streakFreezes}',
                    label: So.streakFreeze,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (s.sells('streak_freeze')) ...[
          const SizedBox(height: 12),
          _ShopItem(
            icon: Icons.shield_outlined,
            iconColor: c.primary,
            iconBg: c.primarySoft,
            title: So.streakFreeze,
            body: So.streakFreezeBody,
            price: s.streakFreezePrice,
            canBuy: p.points >= s.streakFreezePrice,
            onBuy: () async => bought(await n.buyStreakFreeze()),
          ),
        ],
        if (s.sells('hearts_refill')) ...[
          const SizedBox(height: 12),
          _ShopItem(
            icon: Icons.favorite_border_rounded,
            iconColor: c.red,
            iconBg: c.redSoft,
            title: So.heartRefill,
            body: So.heartRefillBody,
            price: s.heartRefillPrice,
            // Plus learners have endless hearts, so a refill would waste points.
            canBuy:
                !plus &&
                p.points >= s.heartRefillPrice &&
                p.hearts < p.maxHearts,
            onBuy: () async => bought(await n.buyHeartRefill()),
          ),
        ],
        if (!plus) ...[
          const SizedBox(height: 12),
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
                          color: const Color(0xFFF1F5FB),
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
        SectionLabel(
          s.pointsMultiplier > 1
              ? '${So.howToEarn} · ${So.doublePoints}'
              : So.howToEarn,
        ),
        SectionCard(
          child: Column(
            children: [
              _EarnRow(
                icon: Icons.check_circle_rounded,
                label: So.earnCorrect,
                points: (s.points.perCorrect * s.pointsMultiplier).toInt(),
              ),
              SizedBox(height: 14),
              _EarnRow(
                icon: Icons.emoji_events_rounded,
                label: So.earnLesson,
                points: (s.points.perLesson * s.pointsMultiplier).toInt(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Something the learner has now, in the colored card.
class _Owned extends StatelessWidget {
  const _Owned({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: Row(
          children: [
            Icon(icon, color: c.onPrimary, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: AppText.stat.copyWith(color: c.onPrimary)),
                  Text(
                    label,
                    style: AppText.label.copyWith(color: c.onPrimary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One way to earn points, e.g. "Every right answer +10".
class _EarnRow extends StatelessWidget {
  const _EarnRow({
    required this.icon,
    required this.label,
    required this.points,
  });
  final IconData icon;
  final String label;
  final int points;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Icon(icon, color: c.success, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label, style: AppText.body.copyWith(color: c.ink)),
        ),
        const SizedBox(width: 8),
        Text('+$points', style: AppText.stat.copyWith(color: c.primary)),
      ],
    );
  }
}

class _ShopItem extends StatefulWidget {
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
  final Future<void> Function() onBuy;

  @override
  State<_ShopItem> createState() => _ShopItemState();
}

class _ShopItemState extends State<_ShopItem> {
  /// True while the server answers: more taps do nothing.
  bool _busy = false;

  Future<void> _buy() async {
    setState(() => _busy = true);
    await widget.onBuy();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final _ShopItem(:title, :body, :price, :canBuy) = widget;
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
              color: widget.iconBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(widget.icon, color: widget.iconColor, size: 30),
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
              onTap: _busy ? null : _buy,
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
                    if (_busy)
                      SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.primary,
                        ),
                      )
                    else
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

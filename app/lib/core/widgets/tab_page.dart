import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'landscape.dart';

/// The layout every tab but Home shares: the landscape with the title, one
/// colored [HeroCard], then white cards. Everything scrolls together.
class TabPage extends StatelessWidget {
  const TabPage({
    super.key,
    required this.title,
    required this.picture,
    required this.children,
    this.action,
    this.itemCount = 0,
    this.itemBuilder,
  });

  final String title;

  /// The building in the landscape.
  final String picture;

  /// A small button at the right of the title.
  final Widget? action;
  final List<Widget> children;

  /// A long list under [children]. Only the rows in view are built.
  final int itemCount;
  final IndexedWidgetBuilder? itemBuilder;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        // The phone's clock stays readable while the page scrolls.
        Container(
          height: MediaQuery.paddingOf(context).top,
          color: SceneColors.of(context).sky,
        ),
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: PageScene(
                  picture: picture,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: AppText.title.copyWith(color: c.ink),
                        ),
                      ),
                      ?action,
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
              if (itemBuilder case final builder?)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: itemCount,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: builder,
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The one colored card at the top of a tab: the most important thing there.
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: c.primaryDeep,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: c.primary,
          borderRadius: BorderRadius.circular(22),
        ),
        child: child,
      ),
    );
  }
}

/// A big number with its meaning beside it, for a [HeroCard].
class HeroNumber extends StatelessWidget {
  const HeroNumber({super.key, required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        // A big number (like 123456 points) shrinks to fit a small phone.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              '$value',
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.3),
              style: AppText.display.copyWith(
                color: c.onPrimary,
                fontSize: 40,
                height: 1.1,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(label, style: AppText.body.copyWith(color: c.onPrimary)),
        ),
      ],
    );
  }
}

/// "Name ... 20/30" with a gold progress bar, for a [HeroCard].
class HeroProgress extends StatelessWidget {
  const HeroProgress({
    super.key,
    required this.label,
    required this.value,
    required this.total,
    this.unit,
  });

  final String label;
  final int value;
  final int total;

  /// Written after the numbers, e.g. "dhibco".
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = AppText.label.copyWith(color: c.onPrimary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            Text(label, style: style),
            Text(['$value/$total', ?unit].join(' '), style: style),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: LinearProgressIndicator(
            value: total <= 0 ? 0 : (value / total).clamp(0.0, 1.0),
            minHeight: 12,
            color: c.gold,
            backgroundColor: c.onPrimary.withValues(alpha: 0.22),
          ),
        ),
      ],
    );
  }
}

/// The white card all tabs use.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

/// The small grey heading over a group of cards.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
    child: Text(
      text.toUpperCase(),
      style: AppText.caption.copyWith(color: context.colors.muted),
    ),
  );
}

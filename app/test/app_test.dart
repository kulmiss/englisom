import 'package:englisom/app.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/core/theme/app_colors.dart';
import 'package:englisom/core/widgets/tactile_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('app opens on Home and shows 5 Somali tabs', (tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
    );
    await tester.pumpAndSettle();

    for (final t in [
      So.tabHome,
      So.tabReview,
      So.tabWords,
      So.tabShop,
      So.tabProfile,
    ]) {
      expect(find.bySemanticsLabel(t), findsWidgets);
    }
  });

  testWidgets('tapping a tab switches the screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel(So.tabShop));
    await tester.pumpAndSettle();
    expect(find.text(So.tabShop), findsWidgets);
  });

  testWidgets('tactile button calls onPressed and is disabled when null', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData(extensions: const [AppColors.light]),
          home: Scaffold(
            body: Column(
              children: [
                TactileButton(label: 'Hubi', onPressed: () => taps++),
                const TactileButton(label: 'Off', onPressed: null),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('HUBI'));
    await tester.tap(find.text('OFF'));
    expect(taps, 1);
  });

  test('dark and light colors follow the standards', () {
    expect(AppColors.light.primary, const Color(0xFF1B66D1));
    expect(AppColors.dark.primary, const Color(0xFF62AEFF));
    expect(AppColors.light.gold, AppColors.dark.gold);
  });
}

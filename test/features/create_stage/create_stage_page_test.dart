import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kyouen_flutter/src/features/create_stage/create_stage_page.dart';
import 'package:kyouen_flutter/src/features/create_stage/widgets/create_stage_board.dart';
import 'package:kyouen_flutter/src/localization/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('開閉後も操作列が安全領域内に収まり、配置した石をリセットできる', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final view = tester.view;
    addTearDown(view.reset);
    view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(466, 678)
      ..padding = const FakeViewPadding(right: 82);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('ja'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CreateStagePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final reset = find.widgetWithText(OutlinedButton, 'リセット');
    String board() =>
        tester.widget<CreateStageBoard>(find.byType(CreateStageBoard)).stage;
    final empty = board();
    await tester.tap(find.byKey(const ValueKey(8)));
    await tester.pumpAndSettle();
    final placed = board();
    expect(placed, isNot(empty));

    for (final size in const [Size(466, 678), Size(951, 669), Size(466, 678)]) {
      view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(
        tester.getRect(reset).right,
        lessThanOrEqualTo(size.width - view.padding.right),
      );
      final label = tester.renderObject<RenderBox>(find.text('6×6'));
      expect(
        label.size.width,
        greaterThanOrEqualTo(label.getMaxIntrinsicWidth(double.infinity)),
      );
      expect(board(), placed);
    }
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(board(), empty);
  });
}

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prepay_app/routing/router.dart';
import 'package:prepay_app/routing/routes.dart';
import 'package:prepay_app/ui/core/theme.dart';
import 'package:prepay_app/ui/core/widgets/app_tab_bar.dart';
import 'package:prepay_app/ui/home/widgets/home_screen.dart';

void main() {
  testWidgets('홈 탭을 누르면 홈을 보여 준다', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': '1|abc'});
    await authRepository.load();
    router.go(Routes.my);

    await tester.pumpWidget(
      MaterialApp.router(theme: appTheme, routerConfig: router),
    );
    await tester.tap(find.text(AppTab.home.label).last);
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('네 번째 탭은 저장이고, 누르면 저장 주소로 간다', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': '1|abc'});
    await authRepository.load();
    router.go(Routes.my);

    await tester.pumpWidget(
      MaterialApp.router(theme: appTheme, routerConfig: router),
    );
    final labels = tester.widgetList<Text>(
      find.descendant(of: find.byType(AppTabBar), matching: find.byType(Text)),
    );
    expect(labels.map((text) => text.data), [
      '홈',
      '가게찾기',
      '내 가게',
      '저장',
      '내 정보',
    ]);

    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/saved');
  });
}

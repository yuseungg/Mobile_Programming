// 기기 뒤로 가기 — 시 탭이 아니면 시 탭으로 돌아오고, 앱을 바로 닫지 않는다
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/tab_shell.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/repositories.dart';

int _selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  setUp(() => Repositories.useFakes(signedInUserId: FakeData.myUserId));

  for (final tab in [AppTab.community, AppTab.settings]) {
    testWidgets('${tab.name} 탭에서 뒤로 가면 시 탭으로', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: TabShell(initialTab: tab),
      ));
      await tester.pumpAndSettle();
      expect(_selectedTab(tester), tab.index);

      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(handled, isTrue); // 앱이 닫히지 않는다
      expect(find.byType(TabShell), findsOneWidget);
      expect(_selectedTab(tester), AppTab.poems.index);
    });
  }

  testWidgets('시 탭에서는 뒤로 가기를 막지 않는다', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: const TabShell(),
    ));
    await tester.pumpAndSettle();
    final route = ModalRoute.of(tester.element(find.byType(NavigationBar)))!;
    expect(route.popDisposition, RoutePopDisposition.bubble);
  });
}

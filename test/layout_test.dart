import 'package:campura_one_student/l10n/ui_strings.dart';
import 'package:campura_one_student/src/app_shell.dart';
import 'package:campura_one_student/src/calendar/calendar_widgets.dart';
import 'package:campura_one_student/src/demo_data.dart';
import 'package:campura_one_student/src/detail_pages.dart';
import 'package:campura_one_student/src/home_page.dart';
import 'package:campura_one_student/src/schedule/course_schedule.dart';
import 'package:campura_one_student/src/school_configuration_error.dart';
import 'package:campura_one_student/src/search_page.dart';
import 'package:campura_one_student/src/widgets/advertisement_deck.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> renderPhone(
  WidgetTester tester,
  Widget page, {
  Size size = const Size(393, 852),
  double scale = 1,
  double keyboard = 0,
  Locale locale = const Locale('zh', 'CN'),
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = const FakeViewPadding(top: 28, bottom: 24);
  tester.view.viewPadding = const FakeViewPadding(top: 28, bottom: 24);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: UiStrings.supportedLocales,
      localizationsDelegates: UiStrings.localizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: page,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'English dashboard wraps longer labels without covering controls',
    (tester) async {
      await renderPhone(
        tester,
        const AppShell(),
        size: const Size(412, 915),
        locale: const Locale('en', 'US'),
      );
      final tomorrow = find.text('Tmrw');
      final schedule = find.text('Class schedule');
      expect(
        tester.getRect(tomorrow).overlaps(tester.getRect(schedule)),
        isFalse,
      );
      expect(
        tester.getBottomLeft(find.byType(CustomScrollView)).dy,
        lessThanOrEqualTo(
          tester.getTopLeft(find.byKey(const ValueKey('floating-tab-bar'))).dy,
        ),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'week grid shows the selected day when the page opens and changes',
    (tester) async {
      final sunday = DateTime(2026, 12, 13);
      await renderPhone(tester, CoursePage(initialDate: sunday));
      final grid = find.byType(CourseWeekGrid);
      final selected = find.descendant(
        of: grid,
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.selected == true,
        ),
      );
      expect(selected.hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('上一周'));
      await tester.pumpAndSettle();
      expect(selected.hitTestable(), findsOneWidget);
      expect(find.text(dateLabel(dayOffset(sunday, -7))), findsOneWidget);
    },
  );

  testWidgets('dashboard aligns both rows and opens the chosen course day', (
    tester,
  ) async {
    await renderPhone(tester, const AppShell());
    final tiles = find.byType(DashboardTile);
    final course = tester.getRect(tiles.at(0));
    final calendar = tester.getRect(tiles.at(1));
    final tools = tester.getRect(tiles.at(2));
    final deck = tester.getRect(find.byType(AdvertisementDeck));
    expect(course.top, calendar.top);
    expect(course.bottom, calendar.bottom);
    expect(tools.top, deck.top);
    expect(tools.bottom, deck.bottom);
    expect(course.left, deck.left);
    expect(calendar.right, tools.right);
    await tester.tap(find.text('明'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('日程表'));
    await tester.pumpAndSettle();
    final selected = tester.widget<Text>(
      find.byKey(const ValueKey('course-selected-date')),
    );
    expect(selected.data, dateLabel(dayOffset(DateTime.now(), 1)));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('calendar header follows the wheel and reset restores today', (
    tester,
  ) async {
    await renderPhone(tester, const AppShell());
    final tomorrow = dayOffset(DateTime.now(), 1);
    final wheel = find.byType(CalendarDateWheel);
    await tester.tap(
      find.descendant(of: wheel, matching: find.text('${tomorrow.day}')),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<CalendarDateWheel>(wheel).selected, tomorrow);
    await tester.tap(find.text('校历'));
    await tester.pumpAndSettle();
    expect(find.text(dateLabel(tomorrow)), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('重置校历日期'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<CalendarDateWheel>(wheel).selected,
      dayOnly(DateTime.now()),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'toolbox opens shops and search suggestions open a result on first tap',
    (tester) async {
      await renderPhone(tester, const AppShell());
      await tester.dragFrom(const Offset(24, 680), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('商户'));
      await tester.pumpAndSettle();
      expect(find.byType(ShopsPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('搜索'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(SearchBar),
        DemoData.products.first.name,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is ListTile &&
              (widget.title as Text).data == DemoData.products.first.name,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProductPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(740, 360), 1.0),
    (const Size(360, 760), 1.3),
  ]) {
    testWidgets('profile, expanded notices and map on $size at $scale', (
      tester,
    ) async {
      await renderPhone(tester, const AppShell(), size: size, scale: scale);
      await tester.tap(find.byTooltip('个人资料').first);
      await tester.pumpAndSettle();
      expect(find.text('演示模式'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('short-notice-entry')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('打开短通知列表'), findsOneWidget);
      await tester.tap(find.text('地图'));
      await tester.pumpAndSettle();
      expect(find.text('高德地图待配置'), findsOneWidget);
      expect(find.byTooltip('回到当前位置'), findsNothing);
      final button = find.byTooltip('展开实用工具');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(button).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('floating-tab-bar'))).dy,
        ),
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('week and day controls stay usable on $size at $scale', (
      tester,
    ) async {
      final selected = DateTime(2026, 12, 10);
      await renderPhone(
        tester,
        CoursePage(initialDate: selected),
        size: size,
        scale: scale,
      );
      await tester.tap(find.byTooltip('下一周'));
      await tester.pumpAndSettle();
      expect(find.text(dateLabel(dayOffset(selected, 7))), findsOneWidget);
      await tester.tap(find.byTooltip('回到今天'));
      await tester.pumpAndSettle();
      expect(find.text(dateLabel(DateTime.now())), findsOneWidget);
    });
  }

  testWidgets(
    'search handles a landscape keyboard and dismisses the scope menu',
    (tester) async {
      await renderPhone(
        tester,
        const SearchPage(),
        size: const Size(740, 360),
        keyboard: 180,
      );
      final scope = find.byKey(const ValueKey('search-mode-menu'));
      await tester.ensureVisible(scope);
      await tester.pumpAndSettle();
      await tester.tap(scope);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.text(SearchMode.product.title));
      await tester.pumpAndSettle();
      expect(find.text(SearchMode.shop.title), findsNothing);
      expect(find.text('搜索范围：${SearchMode.product.title}'), findsOneWidget);
    },
  );

  for (final page in <Widget>[
    const CalendarPage(),
    const PromotionsPage(),
    const ShopsPage(),
    ShopPage(shop: DemoData.shops.first),
    ProductPage(product: DemoData.products.first),
    const SchoolConfigurationError(),
  ]) {
    testWidgets('${page.runtimeType} supports large text on narrow screens', (
      tester,
    ) async {
      await renderPhone(tester, page, size: const Size(320, 568), scale: 2);
      if (find.byType(ListView).evaluate().isNotEmpty) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -600));
        await tester.pumpAndSettle();
      }
    });
  }
}

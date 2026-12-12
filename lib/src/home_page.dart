import '../l10n/ui_strings.dart';

import 'dart:async';

import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;

import 'announcement_controller.dart';
import 'announcement_feed.dart';
import 'calendar/calendar_widgets.dart';
import 'demo_data.dart';
import 'detail_pages.dart';
import 'schedule/course_schedule.dart';
import 'search_page.dart';
import 'widgets/advertisement_deck.dart';
import 'widgets/announcements.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.onOpenProfile,
    this.announcementFeed,
    this.studentToken,
    this.scrollController,
  });
  final VoidCallback onOpenProfile;
  final AnnouncementFeed? announcementFeed;
  final String? studentToken;
  final ScrollController? scrollController;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late AnnouncementController notices;
  late final ScrollController scroll =
      widget.scrollController ?? ScrollController();
  final adPages = PageController();
  final bannerKey = GlobalKey();
  Timer? weatherTimer;
  bool tomorrow = false, showWeather = false, pinned = false, hot = false;
  int adIndex = 0;
  DateTime calendarDay = dayOnly(DateTime.now());
  List<CampusPromotion> sales = activePromotions(hot: false);
  @override
  void initState() {
    super.initState();
    notices = AnnouncementController(
      feed: widget.announcementFeed,
      token: widget.studentToken,
    )..start();
    scroll.addListener(_scrolled);
    weatherTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => showWeather = true);
    });
  }

  @override
  void didUpdateWidget(HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.studentToken != widget.studentToken ||
        oldWidget.announcementFeed != widget.announcementFeed) {
      notices.dispose();
      notices = AnnouncementController(
        feed: widget.announcementFeed,
        token: widget.studentToken,
      )..start();
    }
  }

  void _scrolled() {
    // Wait until the full notification banner leaves the viewport.
    final banner = bannerKey.currentContext?.findRenderObject() as RenderBox?;
    final value = banner != null && banner.hasSize
        ? scroll.offset >=
              RenderAbstractViewport.of(banner)
                      .getOffsetToReveal(banner, 0)
                      .offset +
                  banner.size.height
        : scroll.offset > 0;
    if (pinned != value) setState(() => pinned = value);
  }

  @override
  void dispose() {
    weatherTimer?.cancel();
    notices.dispose();
    adPages.dispose();
    scroll.removeListener(_scrolled);
    if (widget.scrollController == null) scroll.dispose();
    super.dispose();
  }

  DateTime get shownDay => dayOffset(DateTime.now(), tomorrow ? 1 : 0);
  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  void _setMode(bool value) => setState(() {
    hot = value;
    sales = activePromotions(hot: hot);
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final greeting = switch (DateTime.now().hour) {
      < 4 || 23 => UiStrings.of(context)!.goodNight,
      < 7 => UiStrings.of(context)!.goodMorning,
      < 10 => UiStrings.of(context)!.goodMorning2,
      < 12 => UiStrings.of(context)!.goodMorning3,
      < 15 => UiStrings.of(context)!.goodAfternoon,
      < 19 => UiStrings.of(context)!.goodAfternoon2,
      _ => UiStrings.of(context)!.goodEvening,
    };
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Stack(
            children: [
              RefreshIndicator(
                onRefresh: notices.refresh,
                child: CustomScrollView(
                  controller: scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        MediaQuery.paddingOf(context).bottom + 24,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  greeting,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              IconButton.filledTonal(
                                tooltip: UiStrings.of(context)!.profile,
                                onPressed: widget.onOpenProfile,
                                icon: const Icon(Icons.person_rounded),
                              ),
                            ],
                          ),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            children: [
                              Text(
                                UiStrings.of(context)!.studentDisplayName(
                                  (DemoData.studentName).toString(),
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall,
                              ),
                              ActionChip(
                                side: BorderSide.none,
                                backgroundColor: colors.surfaceContainer,
                                shape: const StadiumBorder(),
                                avatar: Icon(
                                  showWeather
                                      ? Icons.water_drop_rounded
                                      : Icons.location_on_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  showWeather
                                      ? UiStrings.of(context)!.lightRain(
                                          (DemoData.weatherTemperature)
                                              .toString(),
                                        )
                                      : DemoData.weatherPlace,
                                ),
                                onPressed: () {
                                  weatherTimer?.cancel();
                                  setState(() => showWeather = !showWeather);
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          AnnouncementBanner(
                            key: bannerKey,
                            controller: notices,
                          ),
                          const SizedBox(height: 16),
                          _largeAds(),
                          const SizedBox(height: 24),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            children: [
                              Text(
                                UiStrings.of(context)!.todayAndHighlights,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                UiStrings.of(context)!.demoMode,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(color: colors.onSurfaceVariant),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              const gap = 12.0;
                              final tileWidth =
                                  (constraints.maxWidth - gap) / 2;
                              final textSize = MediaQuery.textScalerOf(context)
                                  .scale(14);
                              final twoColumns =
                                  tileWidth >= 116 + textSize * 3 &&
                                  textSize <= 19;
                              final course = _courseTile();
                              final calendar = _calendarTile();
                              final tools = _toolboxTile();
                              const deck = AspectRatio(
                                aspectRatio: 1,
                                child: AdvertisementDeck(),
                              );
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: gap,
                                children: [
                                  if (twoColumns) ...[
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        spacing: gap,
                                        children: [
                                          Expanded(child: course),
                                          Expanded(child: calendar),
                                        ],
                                      ),
                                    ),
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        spacing: gap,
                                        children: [
                                          Expanded(child: Center(child: deck)),
                                          Expanded(child: tools),
                                        ],
                                      ),
                                    ),
                                  ] else ...[
                                    course,
                                    calendar,
                                    tools,
                                    Center(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 280,
                                        ),
                                        child: deck,
                                      ),
                                    ),
                                  ],
                                  _promotionsTile(),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 24),
                          Text(
                            UiStrings.of(context)!
                                .demoModeSampleStudentClassesAnnouncements,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
              ExcludeSemantics(
                excluding: !pinned,
                child: IgnorePointer(
                  ignoring: !pinned,
                  child: AnimatedSlide(
                    offset: pinned ? Offset.zero : const Offset(0, -1),
                    duration: const Duration(milliseconds: 220),
                    child: AnimatedOpacity(
                      opacity: pinned ? 1 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Material(
                        elevation: 2,
                        color: colors.surfaceContainer,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                          child: ListenableBuilder(
                            listenable: notices,
                            builder: (context, _) => Row(
                              children: [
                                IconButton.filledTonal(
                                  tooltip: UiStrings.of(context)!
                                      .importantAnnouncements,
                                  onPressed: () => _open(
                                    MarkdownAnnouncementsPage(
                                      controller: notices,
                                    ),
                                  ),
                                  icon: Badge(
                                    label: Text('${notices.important.length}'),
                                    child: const Icon(
                                      Icons.priority_high_rounded,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => _open(
                                      AnnouncementsPage(controller: notices),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.campaign_outlined,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            notices.summaryLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: UiStrings.of(context)!.backToTop,
                                  onPressed: () => scroll.animateTo(
                                    0,
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeOutCubic,
                                  ),
                                  icon: const Icon(
                                    Icons.vertical_align_top_rounded,
                                  ),
                                ),
                                IconButton(
                                  tooltip: UiStrings.of(context)!.profile,
                                  onPressed: widget.onOpenProfile,
                                  icon: const Icon(Icons.person_rounded),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _largeAds() => Column(
    children: [
      AspectRatio(
        aspectRatio: 3,
        child: PageView.builder(
          controller: adPages,
          itemCount: DemoData.largeAdAssets.length,
          onPageChanged: (i) => setState(() => adIndex = i),
          itemBuilder: (context, i) => ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: GestureDetector(
              onTap: () => _open(AdvertisementPage(initialIndex: i)),
              child: Image.asset(DemoData.largeAdAssets[i], fit: BoxFit.cover),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < DemoData.largeAdAssets.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: adIndex == i ? 17 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: adIndex == i
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
        ],
      ),
    ],
  );

  Widget _courseTile() {
    final day = shownDay;
    final courses = CourseSchedule.demo.on(day);
    final theme = Theme.of(context);
    return DashboardTile(
      title: UiStrings.of(context)!.classSchedule2,
      color: theme.colorScheme.primaryContainer,
      openBuilder: (_) => CoursePage(initialDate: day),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final value in [false, true])
            _MiniToggle(
              label: value
                  ? UiStrings.of(context)!.tmrw
                  : UiStrings.of(context)!.today,
              selected: tomorrow == value,
              onTap: () => setState(() => tomorrow = value),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${shortDateLabel(day)} · ${weekdayLabel(day)}',
            style: theme.textTheme.labelMedium,
          ),
          const SizedBox(height: 12),
          if (courses.isEmpty)
            _EmptyTile(
              icon: Icons.event_available_rounded,
              label: UiStrings.of(context)!.noClassesOnThisDay,
            )
          else ...[
            for (final course in courses.take(2))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title, style: theme.textTheme.titleSmall),
                    Text(course.timeLabel, style: theme.textTheme.labelMedium),
                  ],
                ),
              ),
            if (courses.length > 2)
              Text(
                UiStrings.of(context)!
                    .moreClassOtherMoreClasses(courses.length - 2),
              ),
          ],
        ],
      ),
    );
  }

  Widget _toolboxTile() {
    final theme = Theme.of(context);
    return DashboardTile(
      title: UiStrings.of(context)!.tools,
      icon: Icons.grid_view_rounded,
      color: theme.colorScheme.surfaceContainerHigh,
      openBuilder: (_) => const ToolboxPage(),
      child: Wrap(
        runSpacing: 4,
        children: [
          for (final item in [
            (
              Icons.search_rounded,
              UiStrings.of(context)!.search,
              const SearchPage(),
            ),
            (
              Icons.storefront_rounded,
              UiStrings.of(context)!.merchants,
              const ShopsPage(),
            ),
            (
              Icons.sell_outlined,
              UiStrings.of(context)!.promotions,
              const PromotionsPage(),
            ),
            (
              Icons.more_horiz_rounded,
              UiStrings.of(context)!.more,
              const ToolboxPage(),
            ),
          ])
            FractionallySizedBox(
              widthFactor: .5,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _open(item.$3),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(item.$1, color: theme.colorScheme.primary, size: 22),
                      const SizedBox(height: 2),
                      Text(
                        item.$2,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelMedium,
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

  Widget _calendarTile() => DashboardTile(
    title: UiStrings.of(context)!.academicCalendar,
    icon: Icons.event_note_rounded,
    color: Theme.of(context).colorScheme.tertiaryContainer,
    openBuilder: (_) => CalendarPage(initialDate: calendarDay),
    trailing: IconButton(
      tooltip: UiStrings.of(context)!.resetCalendarDate,
      onPressed: () => setState(() => calendarDay = dayOnly(DateTime.now())),
      padding: EdgeInsets.zero,
      icon: const Icon(Icons.today_rounded, size: 20),
    ),
    child: CalendarTileContent(
      selected: calendarDay,
      onChanged: (day) => setState(() => calendarDay = day),
    ),
  );
  Widget _promotionsTile() {
    final active = sales.where((sale) => sale.isActive).toList();
    return DashboardTile(
      title: UiStrings.of(context)!.recentPromotions,
      icon: Icons.sell_rounded,
      color: Theme.of(context).colorScheme.surfaceContainer,
      openBuilder: (_) => PromotionsPage(initialHot: hot, initialOrder: active),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MiniToggle(
            icon: Icons.local_fire_department_rounded,
            label: UiStrings.of(context)!.trending,
            selected: hot,
            onTap: () => _setMode(true),
          ),
          _MiniToggle(
            icon: Icons.shuffle_rounded,
            label: UiStrings.of(context)!.random,
            selected: !hot,
            onTap: () => _setMode(false),
          ),
        ],
      ),
      child: Column(
        children: [
          if (active.isEmpty)
            Text(UiStrings.of(context)!.noActiveDemoPromotions),
          for (final sale in active.take(3)) PromotionRow(sale: sale),
        ],
      ),
    );
  }
}

class _EmptyTile extends StatelessWidget {
  const _EmptyTile({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 32,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
          const SizedBox(height: 8),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    ),
  );
}

class _MiniToggle extends StatelessWidget {
  const _MiniToggle({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          constraints: const BoxConstraints(minWidth: 40, minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 5),
          margin: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: selected
                ? Theme.of(context).colorScheme.surface.withValues(alpha: .8)
                : null,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: icon == null
                ? Text(label, style: Theme.of(context).textTheme.labelSmall)
                : Icon(icon, size: 18),
          ),
        ),
      ),
    ),
  );
}

class DashboardTile extends StatelessWidget {
  const DashboardTile({
    super.key,
    required this.title,
    this.icon,
    required this.color,
    required this.child,
    required this.openBuilder,
    this.trailing,
  });
  final String title;
  final IconData? icon;
  final Color color;
  final Widget child;
  final WidgetBuilder openBuilder;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => OpenContainer<void>(
    transitionType: ContainerTransitionType.fadeThrough,
    transitionDuration: Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 400,
    ),
    closedElevation: 0,
    openElevation: 0,
    closedColor: color,
    openColor: Theme.of(context).colorScheme.surface,
    closedShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
    ),
    tappable: false,
    openBuilder: (context, _) => openBuilder(context),
    closedBuilder: (context, open) => _closed(context, open),
  );
  Widget _closed(BuildContext context, VoidCallback open) => Material(
    color: color,
    borderRadius: BorderRadius.circular(24),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runAlignment: WrapAlignment.center,
                spacing: 4,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 19),
                        const SizedBox(width: 5),
                      ],
                      Flexible(
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  trailing ?? const Icon(Icons.north_east_rounded, size: 16),
                ],
              ),
            ),
            child,
          ],
        ),
      ),
    ),
  );
}

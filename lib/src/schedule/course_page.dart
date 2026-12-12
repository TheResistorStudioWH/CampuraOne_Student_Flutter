import '../../l10n/ui_strings.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../demo_data.dart';
import '../widgets/tile_settings.dart';
import 'course_schedule.dart';

class CoursePage extends StatefulWidget {
  const CoursePage({super.key, this.initialDate, this.schedule});
  final DateTime? initialDate;
  final CourseSchedule? schedule;
  @override
  State<CoursePage> createState() => _CoursePageState();
}

class _CoursePageState extends State<CoursePage> {
  static const _calendar = MethodChannel('campura.one/calendar');
  late DateTime selected = dayOnly(widget.initialDate ?? DateTime.now());
  CourseSchedule get schedule => widget.schedule ?? CourseSchedule.demo;

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime(math.min(2000, selected.year)),
      lastDate: DateTime(math.max(2100, selected.year), 12, 31),
    );
    if (mounted && date != null) setState(() => selected = date);
  }

  Future<void> _export(bool week) async {
    final events = schedule.occurrences(
      week ? schedule.weekOf(selected) : [selected],
    );
    if (events.isEmpty) return;
    try {
      await _calendar.invokeMethod<void>('shareCalendar', {
        'name': week
            ? uiStrings.demoScheduleThisWeek
            : uiStrings.demoScheduleThisDay,
        'ics': exportCourseCalendar(events),
      });
    } on PlatformException {
      _calendarError(uiStrings.noAppCanShareThisCalendar);
    } on MissingPluginException {
      _calendarError(uiStrings.calendarExportRequiresAndroid);
    }
  }

  Future<void> _addCalendar(CampusCourse course) async {
    try {
      await _calendar.invokeMethod<void>('insertEvent', {
        'title': course.title,
        'location': course.location,
        'description': uiStrings.demoClassSchedule((course.teacher).toString()),
        'startMillis': course.startOn(selected).millisecondsSinceEpoch,
        'endMillis': course.endOn(selected).millisecondsSinceEpoch,
      });
    } on PlatformException {
      _calendarError(uiStrings.noCalendarAppIsAvailableTo);
    } on MissingPluginException {
      _calendarError(uiStrings.addingACalendarEventRequiresAndroid);
    }
  }

  void _calendarError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _showCourse(CampusCourse course) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              course.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Text('${dateLabel(selected)}\n${course.timeLabel}'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.place_outlined),
              title: Text(course.location),
              subtitle: Text(course.teacher),
            ),
            FilledButton.icon(
              onPressed: () => _addCalendar(course),
              icon: const Icon(Icons.event_available_rounded),
              label: Text(uiStrings.addToDeviceCalendar),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final courses = schedule.on(selected);
    final week = schedule.weekOf(selected);
    final colors = Theme.of(context).colorScheme;
    final isToday = DateUtils.isSameDay(selected, DateTime.now());
    final text = Theme.of(context).textTheme;
    void select(DateTime date) => setState(() => selected = date);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: UiStrings.of(context)!.closeClassSchedule,
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded),
        ),
        titleSpacing: 0,
        title: Text(UiStrings.of(context)!.classSchedule2),
        actions: [
          if (!isToday)
            IconButton(
              tooltip: UiStrings.of(context)!.backToToday,
              onPressed: () => select(dayOnly(DateTime.now())),
              icon: const Icon(Icons.today_rounded),
            ),
          IconButton(
            tooltip: UiStrings.of(context)!.chooseAScheduleDate,
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month_rounded),
          ),
          IconButton(
            tooltip: UiStrings.of(context)!.tileSettings,
            onPressed: () => showTileSettings(
              context,
              'courseTable',
              UiStrings.of(context)!.classSchedule2,
            ),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
            final railVisible =
                bounds.maxHeight >= 380 &&
                bounds.maxWidth >= 340 &&
                scale <= 1.35;
            return Row(
              children: [
                if (railVisible)
                  SizedBox(
                    width: 64 * scale.clamp(1, 1.35),
                    child: CourseDateRail(
                      selected: selected,
                      onSelected: select,
                    ),
                  ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      railVisible ? 8 : 16,
                      12,
                      16,
                      24,
                    ),
                    children: [
                      Text(
                        dateLabel(selected),
                        key: const ValueKey('course-selected-date'),
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        UiStrings.of(context)!.demoDaySummary(
                          weekdayLabel(selected),
                          courses.length,
                        ),
                        style: text.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (!railVisible)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final (days, tooltip, icon) in [
                              (
                                -7,
                                UiStrings.of(context)!.previousWeek,
                                Icons.keyboard_double_arrow_left_rounded,
                              ),
                              (
                                -1,
                                UiStrings.of(context)!.previousDay,
                                Icons.chevron_left_rounded,
                              ),
                              (
                                1,
                                UiStrings.of(context)!.nextDay,
                                Icons.chevron_right_rounded,
                              ),
                              (
                                7,
                                UiStrings.of(context)!.nextWeek,
                                Icons.keyboard_double_arrow_right_rounded,
                              ),
                            ])
                              IconButton(
                                tooltip: tooltip,
                                icon: Icon(icon),
                                onPressed: () =>
                                    select(dayOffset(selected, days)),
                              ),
                          ],
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final label in CourseDayInsights(courses).labels)
                            Chip(
                              label: Text(label),
                              visualDensity: VisualDensity.compact,
                              backgroundColor: colors.secondaryContainer,
                              side: BorderSide.none,
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _SectionHeading(
                        title:
                            week.any(
                              (day) => DateUtils.isSameDay(day, DateTime.now()),
                            )
                            ? UiStrings.of(context)!.thisWeekSSchedule
                            : UiStrings.of(context)!.selectedWeekSSchedule,
                        subtitle:
                            '${week.first.month}/${week.first.day} — ${week.last.month}/${week.last.day}',
                        tooltip: UiStrings.of(context)!.exportThisWeekSClasses,
                        onExport: week.any((day) => schedule.on(day).isNotEmpty)
                            ? () => _export(true)
                            : null,
                      ),
                      const SizedBox(height: 8),
                      CourseWeekGrid(
                        schedule: schedule,
                        selected: selected,
                        onSelected: (date) => setState(() => selected = date),
                      ),
                      const SizedBox(height: 24),
                      _SectionHeading(
                        title: DateUtils.isSameDay(selected, DateTime.now())
                            ? UiStrings.of(context)!.todaySClasses
                            : UiStrings.of(context)!.selectedDaySClasses,
                        tooltip: UiStrings.of(context)!.exportThisDaySClasses,
                        onExport: courses.isEmpty ? null : () => _export(false),
                      ),
                      const SizedBox(height: 12),
                      if (courses.isEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 30),
                          child: Column(
                            children: [
                              Icon(Icons.event_available_rounded, size: 40),
                              SizedBox(height: 12),
                              Text(UiStrings.of(context)!.noClassesOnThisDay2),
                            ],
                          ),
                        )
                      else
                        CourseDayTimeline(
                          courses: courses,
                          onOpen: _showCourse,
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.tooltip,
    this.subtitle,
    this.onExport,
  });
  final String title, tooltip;
  final String? subtitle;
  final VoidCallback? onExport;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (subtitle != null)
              Text(subtitle!, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
      IconButton(
        tooltip: tooltip,
        onPressed: onExport,
        icon: const Icon(Icons.ios_share_rounded, size: 20),
      ),
    ],
  );
}

class CourseDateRail extends StatefulWidget {
  const CourseDateRail({
    super.key,
    required this.selected,
    required this.onSelected,
  });
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  @override
  State<CourseDateRail> createState() => _CourseDateRailState();
}

class _CourseDateRailState extends State<CourseDateRail> {
  late DateTime center = dayOnly(widget.selected);
  double? touch;
  DateTime? lastWeekJump;
  @override
  void didUpdateWidget(CourseDateRail old) {
    super.didUpdateWidget(old);
    if ((touch == null &&
            DateUtils.isSameDay(widget.selected, DateTime.now())) ||
        widget.selected.difference(center).inDays.abs() > 3) {
      center = dayOnly(widget.selected);
    }
  }

  void _week(int offset) {
    setState(() => center = dayOffset(center, offset * 7));
    widget.onSelected(dayOffset(widget.selected, offset * 7));
  }

  void _selectAt(double y, double height) {
    setState(() => touch = y);
    if (y < 0 || y > height) {
      if (lastWeekJump == null ||
          DateTime.now().difference(lastWeekJump!).inMilliseconds > 650) {
        _week(y < 0 ? -1 : 1);
        lastWeekJump = DateTime.now();
      }
      return;
    }
    final index = ((y - 20) / math.max(1, height - 40) * 6).round().clamp(0, 6);
    final date = dayOffset(center, index - 3);
    if (!DateUtils.isSameDay(date, widget.selected)) {
      HapticFeedback.selectionClick();
      widget.onSelected(date);
    }
  }

  void _release() => setState(() {
    touch = null;
    lastWeekJump = null;
  });
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        IconButton(
          tooltip: UiStrings.of(context)!.previousWeek,
          onPressed: () => _week(-1),
          icon: const Icon(Icons.keyboard_arrow_up_rounded),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, size) => Semantics(
              label: UiStrings.of(context)!.scheduleDateRail,
              value: dateLabel(widget.selected),
              increasedValue: dateLabel(dayOffset(widget.selected, 1)),
              decreasedValue: dateLabel(dayOffset(widget.selected, -1)),
              onIncrease: () =>
                  widget.onSelected(dayOffset(widget.selected, 1)),
              onDecrease: () =>
                  widget.onSelected(dayOffset(widget.selected, -1)),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _selectAt(d.localPosition.dy, size.maxHeight),
                onTapUp: (_) => _release(),
                onTapCancel: _release,
                onVerticalDragStart: (d) =>
                    _selectAt(d.localPosition.dy, size.maxHeight),
                onVerticalDragUpdate: (d) =>
                    _selectAt(d.localPosition.dy, size.maxHeight),
                onVerticalDragEnd: (_) => _release(),
                onVerticalDragCancel: _release,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var tick = 0; tick <= 24; tick++)
                      Positioned(
                        left: 0,
                        top:
                            20 +
                            tick / 24 * math.max(1, size.maxHeight - 40) -
                            16,
                        height: 32,
                        width: size.maxWidth,
                        child: _tick(
                          context,
                          tick,
                          20 + tick / 24 * math.max(1, size.maxHeight - 40),
                          colors,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: UiStrings.of(context)!.nextWeek,
          onPressed: () => _week(1),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
      ],
    );
  }

  Widget _tick(BuildContext context, int tick, double y, ColorScheme colors) {
    final day = dayOffset(center, tick ~/ 4 - 3);
    final isDay = tick % 4 == 0;
    final isToday = isDay && DateUtils.isSameDay(day, DateTime.now());
    final selected = isDay && DateUtils.isSameDay(day, widget.selected);
    final influence = touch == null || MediaQuery.disableAnimationsOf(context)
        ? 0.0
        : (1 - (touch! - y).abs() / 48).clamp(0.0, 1.0);
    return Align(
      alignment: Alignment.centerLeft,
      child: isDay && (tick == 0 || tick == 24 || isToday || selected)
          ? Padding(
              padding: const EdgeInsets.only(left: 7),
              child: Transform.scale(
                alignment: Alignment.centerLeft,
                scale: 1 + influence * .25,
                child: Text(
                  '${isToday ? UiStrings.of(context)!.today2 : weekdayLabel(day)} ${day.day}',
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: selected || isToday
                        ? colors.primary
                        : colors.onSurface,
                    fontWeight: selected ? FontWeight.bold : null,
                  ),
                ),
              ),
            )
          : Container(
              width: (isDay ? 14 : 7) + influence * 10,
              height: isDay ? 2 : 1,
              color: influence > .5 ? colors.primary : colors.outlineVariant,
            ),
    );
  }
}

class CourseWeekGrid extends StatefulWidget {
  const CourseWeekGrid({
    super.key,
    required this.schedule,
    required this.selected,
    required this.onSelected,
  });
  final CourseSchedule schedule;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  @override
  State<CourseWeekGrid> createState() => _CourseWeekGridState();
}

class _CourseWeekGridState extends State<CourseWeekGrid> {
  final controller = ScrollController(keepScrollOffset: false);
  double? lastViewport;
  double? lastDayWidth;
  int? lastWeekday;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _revealDay(double width, double viewport) {
    final weekday = widget.selected.weekday;
    if (lastViewport == viewport &&
        lastDayWidth == width &&
        lastWeekday == weekday) {
      return;
    }
    lastDayWidth = width;
    lastViewport = viewport;
    lastWeekday = weekday;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !controller.hasClients) return;
      final visible = (viewport / width).round();
      final target = (weekday - 1 - visible ~/ 2) * width;
      controller.jumpTo(target.clamp(0.0, controller.position.maxScrollExtent));
    });
  }

  @override
  Widget build(BuildContext context) {
    final dates = widget.schedule.weekOf(widget.selected);
    final courses = dates.map(widget.schedule.on).toList();
    final starts =
        courses.expand((day) => day).map((c) => c.startMinutes).toSet().toList()
          ..sort();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scale = math.max(
      1.0,
      MediaQuery.textScalerOf(context).scale(12) / 12,
    );
    final headerHeight = 56 * scale;
    final rowHeight = 90 * scale;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 44 * scale,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: headerHeight),
              for (final start in starts)
                SizedBox(
                  height: rowHeight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      minuteLabel(start),
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, bounds) {
              final minWidth =
                  Localizations.localeOf(context).languageCode == 'en'
                  ? 116.0
                  : 84.0;
              final visibleDays = (bounds.maxWidth / (minWidth * scale))
                  .floor()
                  .clamp(1, 7);
              final width = bounds.maxWidth / visibleDays;
              _revealDay(width, bounds.maxWidth);
              return SingleChildScrollView(
                controller: controller,
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (index, day) in dates.indexed)
                      SizedBox(
                        width: width,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _dayColumn(
                            context,
                            day,
                            courses[index],
                            starts,
                            headerHeight,
                            rowHeight,
                            colors,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _dayColumn(
    BuildContext context,
    DateTime day,
    List<CampusCourse> courses,
    List<int> starts,
    double headerHeight,
    double rowHeight,
    ColorScheme colors,
  ) {
    final selected = DateUtils.isSameDay(day, widget.selected);
    final today = DateUtils.isSameDay(day, DateTime.now());
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: selected
              ? BorderSide(color: colors.primary, width: 1.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => widget.onSelected(day),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: headerHeight,
                child: Center(
                  child: Text(
                    '${today ? UiStrings.of(context)!.today2 : weekdayLabel(day)} ${day.day}',
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: selected
                          ? colors.onPrimaryContainer
                          : today
                          ? colors.primary
                          : colors.onSurface,
                    ),
                  ),
                ),
              ),
              if (starts.isEmpty)
                SizedBox(
                  height: rowHeight,
                  child: const Center(child: Text('—')),
                ),
              for (final start in starts)
                Container(
                  height: rowHeight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final course in courses.where(
                          (course) => course.startMinutes == start,
                        )) ...[
                          Text(
                            course.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelMedium,
                          ),
                          Text(
                            course.location,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class CourseDayTimeline extends StatelessWidget {
  const CourseDayTimeline({
    super.key,
    required this.courses,
    required this.onOpen,
  });
  final List<CampusCourse> courses;
  final ValueChanged<CampusCourse> onOpen;
  @override
  Widget build(BuildContext context) {
    if (courses.isEmpty) return const SizedBox.shrink();
    final placements = CoursePlacement.make(courses);
    final first = courses.map((c) => c.startMinutes).reduce(math.min);
    final last = courses.map((c) => c.endMinutes).reduce(math.max);
    final start = first ~/ 60 * 60, end = (last / 60).ceil() * 60;
    final textScale = math.max(
      1.0,
      MediaQuery.textScalerOf(context).scale(12) / 12,
    );
    final scale = 1.1 * textScale;
    final height = (end - start) * scale + 24 * textScale;
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, bounds) {
        final rail = 44 * textScale;
        return SizedBox(
          height: height,
          child: Stack(
            children: [
              for (var minute = start; minute <= end; minute += 60)
                Positioned(
                  top: (minute - start) * scale,
                  left: 0,
                  right: 0,
                  child: Row(
                    children: [
                      SizedBox(
                        width: rail,
                        child: Text(
                          minuteLabel(minute),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(fontSize: 11),
                        ),
                      ),
                      Expanded(
                        child: Divider(height: 1, color: colors.outlineVariant),
                      ),
                    ],
                  ),
                ),
              for (final p in placements)
                Positioned(
                  top: (p.course.startMinutes - start) * scale + 1,
                  left:
                      rail +
                      (bounds.maxWidth - rail) * p.column / p.columns +
                      2,
                  width: math.max(1, (bounds.maxWidth - rail) / p.columns - 4),
                  height: math.max(
                    18,
                    (p.course.endMinutes - p.course.startMinutes) * scale - 3,
                  ),
                  child: Material(
                    color: colors.secondaryContainer,
                    borderRadius: BorderRadius.circular(10),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onOpen(p.course),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: LayoutBuilder(
                          builder: (context, size) => SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.course.title,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                if (size.maxHeight > 40) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    p.course.timeLabel,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall,
                                  ),
                                  Text(
                                    p.course.location,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

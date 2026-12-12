import '../../l10n/ui_strings.dart';

import 'package:flutter/material.dart';

import '../demo_data.dart';
import '../schedule/course_schedule.dart';
import '../widgets/detail_scaffold.dart';

/// The dashboard uses fewer days when five legible dates won't fit.
class CalendarDateWheel extends StatelessWidget {
  const CalendarDateWheel({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 16 + 4 * MediaQuery.textScalerOf(context).scale(12),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final count = constraints.maxWidth >= 5 * 38 * scale ? 5 : 3;
        // Integral page extents avoid precision drift over decades of dates.
        final width = (constraints.maxWidth / count).floorToDouble() * count;
        return Center(
          child: SizedBox(
            width: width,
            child: _DatePages(
              key: ValueKey(count),
              count: count,
              selected: selected,
              onChanged: onChanged,
            ),
          ),
        );
      },
    ),
  );
}

class _DatePages extends StatefulWidget {
  final int count;
  const _DatePages({
    required this.count,
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;
  @override
  State<_DatePages> createState() => _CalendarDateWheelState();
}

class _CalendarDateWheelState extends State<_DatePages> {
  static final epoch = DateTime(2000);
  int index(DateTime d) => DateTime.utc(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime.utc(2000)).inDays;
  late final controller = PageController(
    initialPage: index(widget.selected),
    viewportFraction: 1 / widget.count,
    keepPage: false,
  );
  @override
  void didUpdateWidget(_DatePages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (DateUtils.isSameDay(widget.selected, oldWidget.selected)) return;
    if (controller.hasClients &&
        controller.page?.round() != index(widget.selected)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && controller.hasClients) {
          controller.jumpToPage(index(widget.selected));
        }
      });
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    return SizedBox(
      height: 16 + 48 * scale,
      child: Stack(
        children: [
          Align(
            child: FractionallySizedBox(
              widthFactor: 1 / widget.count,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          PageView.builder(
            controller: controller,
            itemCount: 36525,
            onPageChanged: (i) => widget.onChanged(dayOffset(epoch, i)),
            itemBuilder: (context, i) {
              final day = dayOffset(epoch, i);
              final selected = DateUtils.isSameDay(day, widget.selected);
              final hasEvents = DemoData.calendarEvents.any(
                (e) => e.includes(day),
              );
              return Semantics(
                label: dateLabel(day),
                selected: selected,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => controller.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        weekdayLabel(day),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(fontSize: 10),
                      ),
                      Text(
                        '${day.day}',
                        maxLines: 1,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: selected
                                  ? colors.onPrimaryContainer
                                  : colors.onSurface,
                            ),
                      ),
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.only(top: 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hasEvents
                              ? colors.primary
                              : Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class CalendarTileContent extends StatelessWidget {
  const CalendarTileContent({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final events = DemoData.calendarEvents
        .where((e) => e.includes(selected))
        .toList();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          UiStrings.of(context)!
              .dateEventCount(shortDateLabel(selected), events.length),
          style: text.labelMedium,
        ),
        const SizedBox(height: 8),
        CalendarDateWheel(selected: selected, onChanged: onChanged),
        const SizedBox(height: 12),
        if (events.isEmpty)
          Text(
            UiStrings.of(context)!.noAcademicEventsOnThisDay,
            style: text.bodySmall,
          )
        else ...[
          for (final event in events.take(2))
            Text(event.title, style: text.titleSmall),
          if (events.length > 2)
            Text(
              UiStrings.of(context)!
                  .moreEventOtherMoreEvents(events.length - 2),
              style: text.bodySmall,
            ),
        ],
      ],
    );
  }
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, this.initialDate});
  final DateTime? initialDate;
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime selected = dayOnly(widget.initialDate ?? DateTime.now());
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void _openEvent(CampusCalendarEvent event) {
    setState(() => selected = event.start);
    if (MediaQuery.disableAnimationsOf(context)) {
      scroll.jumpTo(0);
    } else {
      scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = [...DemoData.calendarEvents]
      ..sort((a, b) => a.start.compareTo(b.start));
    final dayEvents = events.where((e) => e.includes(selected)).toList();
    final months = events
        .map((e) => DateTime(e.start.year, e.start.month))
        .toSet();
    return DetailScaffold(
      title: UiStrings.of(context)!.academicCalendar,
      feature: 'schoolCalendar',
      child: ListView(
        controller: scroll,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            DemoData.schoolName,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(UiStrings.of(context)!.viewTermEventsDemoCalendar),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  dateLabel(selected),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: UiStrings.of(context)!.chooseACalendarDate,
                icon: const Icon(Icons.calendar_month_rounded),
                onPressed: () async {
                  final day = await showDatePicker(
                    context: context,
                    initialDate: selected,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2099, 12, 31),
                  );
                  if (mounted && day != null) setState(() => selected = day);
                },
              ),
              TextButton(
                onPressed: () =>
                    setState(() => selected = dayOnly(DateTime.now())),
                child: Text(UiStrings.of(context)!.today2),
              ),
            ],
          ),
          CalendarDateWheel(
            selected: selected,
            onChanged: (day) => setState(() => selected = day),
          ),
          const SizedBox(height: 14),
          Card.filled(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateUtils.isSameDay(selected, DateTime.now())
                        ? UiStrings.of(context)!.today2
                        : UiStrings.of(context)!.eventsOnThisDay,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (dayEvents.isEmpty)
                    Text(UiStrings.of(context)!.noAcademicEventsOnThisDay),
                  for (final event in dayEvents)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(event.title),
                    ),
                ],
              ),
            ),
          ),
          for (final month in months) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
              child: Text(
                monthLabel(month),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final event in events.where(
              (e) => e.start.year == month.year && e.start.month == month.month,
            ))
              Card(
                child: ListTile(
                  leading: SizedBox(
                    width:
                        42 *
                        (MediaQuery.textScalerOf(context).scale(24) / 24).clamp(
                          1,
                          1.5,
                        ),
                    child: Text(
                      '${event.start.day}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  title: Text(event.title),
                  subtitle: Text(
                    DateUtils.isSameDay(event.start, event.end)
                        ? '${shortDateLabel(event.start)} · ${event.category}'
                        : '${shortDateLabel(event.start)} — ${shortDateLabel(event.end)} · ${event.category}',
                  ),
                  onTap: () => _openEvent(event),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

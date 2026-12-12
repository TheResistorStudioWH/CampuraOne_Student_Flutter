import '../../l10n/ui_strings.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../announcement_controller.dart';
import '../demo_data.dart';
import '../schedule/course_schedule.dart';
import 'detail_scaffold.dart';

String announcementDate(CampusAnnouncement item) {
  if (item.startTime == null && item.endTime == null) {
    return uiStrings.noExpiration;
  }
  return '${item.startTime == null ? uiStrings.fromNow : dateLabel(item.startTime!.toLocal())} — ${item.endTime == null ? uiStrings.noEndDate : dateLabel(item.endTime!.toLocal())}';
}

String announcementRemaining(CampusAnnouncement item) {
  if (item.endTime == null) return uiStrings.noEndDate;
  final minutes = item.endTime!.difference(DateTime.now()).inMinutes;
  if (minutes < 0) return uiStrings.ended;
  if (minutes < 60) return uiStrings.endingSoon;
  if (minutes < 1440) return uiStrings.hourLeftOtherHoursLeft(minutes ~/ 60);
  return uiStrings.dayLeftOtherDaysLeft((minutes / 1440).ceil());
}

class AnnouncementBanner extends StatefulWidget {
  const AnnouncementBanner({super.key, required this.controller});
  final AnnouncementController controller;
  @override
  State<AnnouncementBanner> createState() => _AnnouncementBannerState();
}

class _AnnouncementBannerState extends State<AnnouncementBanner> {
  bool expanded = false, showAll = false;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final colors = Theme.of(context).colorScheme;
      final compact =
          MediaQuery.sizeOf(context).width < 360 ||
          MediaQuery.textScalerOf(context).scale(14) > 18;
      return Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: compact ? 64 : 76,
                  child: Card(
                    key: const ValueKey('important-notice-entry'),
                    margin: EdgeInsets.zero,
                    color: colors.errorContainer,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              MarkdownAnnouncementsPage(controller: controller),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              Icon(
                                Icons.priority_high_rounded,
                                size: 20,
                                color: colors.onErrorContainer,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${controller.important.length}',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(color: colors.onErrorContainer),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Card(
                    key: const ValueKey('short-notice-entry'),
                    margin: EdgeInsets.zero,
                    color: colors.tertiaryContainer,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => setState(() {
                        expanded = !expanded;
                        if (!expanded) showAll = false;
                      }),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 10 : 14,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            if (!compact) ...[
                              Icon(
                                Icons.campaign_rounded,
                                color: colors.onTertiaryContainer,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    controller.loadFailed
                                        ? UiStrings.of(context)!
                                              .couldNotLoadAnnouncements
                                        : UiStrings.of(context)!
                                              .campusAnnouncements,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge,
                                  ),
                                  Text(
                                    controller.summaryLabel,
                                    maxLines: expanded || compact ? 2 : 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            AnimatedRotation(
                              turns: expanded ? .25 : 0,
                              duration: const Duration(milliseconds: 200),
                              child: const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 240),
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Card.filled(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            if (showAll) ...[
                              if (controller.short.isEmpty)
                                Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text(
                                    UiStrings.of(context)!
                                        .noNewShortAnnouncements,
                                  ),
                                ),
                              for (final item in controller.short)
                                _ShortNoticeRow(
                                  item: item,
                                  controller: controller,
                                ),
                            ],
                            Row(
                              children: [
                                Expanded(
                                  child: TextButton(
                                    onPressed: () =>
                                        setState(() => showAll = !showAll),
                                    child: Text(
                                      showAll
                                          ? UiStrings.of(context)!.collapse
                                          : UiStrings.of(context)!.readMore,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: UiStrings.of(context)!
                                      .openShortAnnouncements,
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => AnnouncementsPage(
                                        controller: controller,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.north_east_rounded),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      );
    },
  );
}

class _ShortNoticeRow extends StatelessWidget {
  const _ShortNoticeRow({required this.item, this.controller});
  final CampusAnnouncement item;
  final AnnouncementController? controller;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    leading: Icon(
      item.type == 1
          ? Icons.warning_amber_rounded
          : Icons.notifications_none_rounded,
      size: 20,
    ),
    title: Text(item.content, maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      '${announcementDate(item)} · ${announcementRemaining(item)}',
    ),
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ShortNoticePage(item: item, controller: controller),
      ),
    ),
  );
}

class _ShortNoticePage extends StatelessWidget {
  const _ShortNoticePage({required this.item, this.controller});
  final CampusAnnouncement item;
  final AnnouncementController? controller;
  @override
  Widget build(BuildContext context) {
    Widget body() {
      final current = controller == null
          ? item
          : controller!.notices.where((n) => n.id == item.id).firstOrNull;
      return DetailScaffold(
        title: UiStrings.of(context)!.announcement((item.category).toString()),
        child: current == null
            ? Center(
                child: Text(
                  UiStrings.of(context)!.thisAnnouncementIsNoLongerActive,
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller?.isDemo == true
                          ? UiStrings.of(context)!
                                .demoNoticeDated(announcementDate(current))
                          : announcementDate(current),
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 16),
                    SelectableText(
                      current.content,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
      );
    }

    return controller == null
        ? body()
        : ListenableBuilder(listenable: controller!, builder: (_, _) => body());
  }
}

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key, this.announcements, this.controller});
  final List<CampusAnnouncement>? announcements;
  final AnnouncementController? controller;
  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  int? filter;
  @override
  Widget build(BuildContext context) {
    Widget page() {
      final items =
          (widget.controller?.short ??
                  widget.announcements ??
                  DemoData.announcements)
              .where(
                (n) =>
                    n.type != 2 &&
                    n.isActive(DateTime.now()) &&
                    (filter == null || filter == n.type),
              );
      return DetailScaffold(
        title: UiStrings.of(context)!.shortAnnouncements,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.controller?.isDemo ?? widget.announcements == null)
              Text(
                UiStrings.of(context)!.demoNotice,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            Wrap(
              spacing: 8,
              children: [
                for (final type in <int?>[null, 1, 0])
                  ChoiceChip(
                    label: Text(
                      type == null
                          ? UiStrings.of(context)!.all
                          : type == 1
                          ? UiStrings.of(context)!.urgent
                          : UiStrings.of(context)!.general,
                    ),
                    selected: type == filter,
                    onSelected: (_) => setState(() => filter = type),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              Padding(
                padding: EdgeInsets.all(24),
                child: Text(UiStrings.of(context)!.noShortAnnouncements),
              ),
            for (final item in items)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: _ShortNoticeRow(
                    item: item,
                    controller: widget.controller,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return widget.controller == null
        ? page()
        : ListenableBuilder(
            listenable: widget.controller!,
            builder: (_, _) => page(),
          );
  }
}

class MarkdownAnnouncementsPage extends StatefulWidget {
  const MarkdownAnnouncementsPage({
    super.key,
    this.announcements,
    this.controller,
  });
  final List<CampusAnnouncement>? announcements;
  final AnnouncementController? controller;
  @override
  State<MarkdownAnnouncementsPage> createState() =>
      _MarkdownAnnouncementsPageState();
}

class _MarkdownAnnouncementsPageState extends State<MarkdownAnnouncementsPage> {
  Timer? timer;
  @override
  void initState() {
    super.initState();
    if (widget.controller == null &&
        (widget.announcements ?? []).any((n) => n.endTime != null)) {
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget page() {
      final items =
          widget.controller?.important ??
          (widget.announcements ?? DemoData.announcements)
              .where((n) => n.type == 2 && n.isActive(DateTime.now()))
              .toList();
      return DetailScaffold(
        title: UiStrings.of(context)!.importantAnnouncements,
        child: items.isEmpty
            ? Center(
                child: Text(UiStrings.of(context)!.noImportantAnnouncements),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Divider(),
                ),
                itemBuilder: (context, i) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (widget.controller?.isDemo ??
                              widget.announcements == null)
                          ? UiStrings.of(context)!
                                .demoNoticeDated(announcementDate(items[i]))
                          : announcementDate(items[i]),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 12),
                    MarkdownBody(data: items[i].content, selectable: true),
                  ],
                ),
              ),
      );
    }

    return widget.controller == null
        ? page()
        : ListenableBuilder(
            listenable: widget.controller!,
            builder: (_, _) => page(),
          );
  }
}

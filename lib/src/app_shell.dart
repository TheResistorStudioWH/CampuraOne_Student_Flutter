import '../l10n/ui_strings.dart';

import 'package:flutter/material.dart';

import 'demo_data.dart';
import 'announcement_feed.dart';
import 'home_page.dart';
import 'map_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.studentToken, this.apiBaseUri});
  final String? studentToken;
  final Uri? apiBaseUri;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selected = 0;
  bool mapVisited = false;
  final homeScroll = ScrollController();
  AnnouncementFeed? _announcementFeed;

  @override
  void initState() {
    super.initState();
    if (widget.studentToken != null && widget.apiBaseUri != null) {
      _announcementFeed = AnnouncementFeed(baseUri: widget.apiBaseUri!);
    }
  }

  @override
  void dispose() {
    homeScroll.dispose();
    _announcementFeed?.dispose();
    super.dispose();
  }

  void _openProfile() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      final colors = Theme.of(context).colorScheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: colors.primaryContainer,
                child: Icon(
                  Icons.person_rounded,
                  size: 38,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                UiStrings.of(context)!
                    .studentDisplayName((DemoData.studentName).toString()),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(UiStrings.of(context)!.demoStudentSignInIsUnavailable),
              const SizedBox(height: 20),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.school_rounded),
                title: Text(DemoData.schoolName),
                subtitle: Text(
                  UiStrings.of(context)!.schoolAndStudentProfilesWillBe,
                ),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.palette_rounded),
                title: Text(UiStrings.of(context)!.useSystemColors),
                subtitle: Text(
                  UiStrings.of(context)!.androidAndLaterUseColorsFrom,
                ),
                trailing: Icon(
                  Icons.check_circle_rounded,
                  color: colors.primary,
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.info_outline_rounded),
                title: Text(UiStrings.of(context)!.demoMode2),
                subtitle: Text(
                  UiStrings.of(context)!
                      .classesAnnouncementsMerchantsAndCalendarEvents,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: IndexedStack(
        index: selected,
        children: [
          HomePage(
            onOpenProfile: _openProfile,
            scrollController: homeScroll,
            announcementFeed: _announcementFeed,
            studentToken: widget.studentToken,
          ),
          if (mapVisited)
            MapPage(onOpenProfile: _openProfile, active: selected == 1)
          else
            const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Material(
              key: const ValueKey('floating-tab-bar'),
              elevation: 1,
              shadowColor: colors.shadow.withValues(alpha: .24),
              color: colors.surfaceContainerHigh,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: NavigationBar(
                height: MediaQuery.sizeOf(context).height < 450 ? 64 : 72,
                backgroundColor: Colors.transparent,
                indicatorColor: colors.secondaryContainer,
                selectedIndex: selected,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (value) {
                  if (value == selected &&
                      value == 0 &&
                      homeScroll.hasClients) {
                    homeScroll.animateTo(
                      0,
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                    );
                  }
                  setState(() {
                    selected = value;
                    if (value == 1) mapVisited = true;
                  });
                },
                destinations: [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard_rounded),
                    label: UiStrings.of(context)!.home,
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.map_outlined),
                    selectedIcon: Icon(Icons.map_rounded),
                    label: UiStrings.of(context)!.map,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

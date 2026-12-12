import '../l10n/ui_strings.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:amap_flutter_base/amap_flutter_base.dart';
import 'package:amap_flutter_map/amap_flutter_map.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'detail_pages.dart';
import 'search_page.dart';
import 'schedule/course_schedule.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key, required this.onOpenProfile, this.active = true});
  final bool active;
  final VoidCallback onOpenProfile;
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> with WidgetsBindingObserver {
  static const _amapKey = String.fromEnvironment('AMAP_ANDROID_KEY');
  static const _consentPreference = 'campura.amap.consent.v1';
  AMapController? controller;
  AMapLocation? location;
  bool? consent;
  bool locationAllowed = false;
  Timer? minuteTimer;
  bool foreground = true;
  bool requestingLocation = false;
  String? locationMessage;
  bool centeredOnce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    minuteTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && widget.active && foreground) setState(() {});
    });
    _loadConsent();
  }

  Future<void> _loadConsent() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => consent = prefs.getBool(_consentPreference) ?? false);
    if (consent == true && _amapKey.isNotEmpty && widget.active) {
      _requestLocation();
    }
  }

  Future<void> _acceptMapPrivacy() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_consentPreference, true);
    if (!mounted) return;
    setState(() => consent = true);
    await _requestLocation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    minuteTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(MapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      controller = null;
      centeredOnce = false;
      if (widget.active && consent == true && _amapKey.isNotEmpty) {
        _requestLocation();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    setState(() {
      foreground = state == AppLifecycleState.resumed;
    });
    if (foreground && widget.active && consent == true && _amapKey.isNotEmpty) {
      _requestLocation();
    }
  }

  Future<void> _requestLocation() async {
    if (requestingLocation ||
        consent != true ||
        _amapKey.isEmpty ||
        !widget.active) {
      return;
    }
    requestingLocation = true;
    try {
      await _requestLocationOnce();
    } catch (_) {
      if (mounted) _locationUnavailable(uiStrings.couldNotGetYourLocationTry);
    } finally {
      requestingLocation = false;
    }
  }

  Future<void> _requestLocationOnce() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted) _locationUnavailable(uiStrings.locationServicesAreOff);
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (!mounted) return;
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _locationUnavailable(uiStrings.allowLocationAccessInSystemSettings);
      return;
    }
    setState(() {
      locationAllowed = true;
      locationMessage = null;
    });
  }

  void _locationUnavailable(String message) => setState(() {
    locationAllowed = false;
    location = null;
    locationMessage = message;
  });

  void _recenter() {
    if (location != null) {
      controller?.moveCamera(CameraUpdate.newLatLngZoom(location!.latLng, 17));
    } else {
      _requestLocation();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _amapKey.isNotEmpty && consent == true;
    final next = CourseSchedule.demo.nextAfter(DateTime.now());
    final bottom = MediaQuery.paddingOf(context).bottom + 12;
    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          if (ready && widget.active && foreground)
            Positioned.fill(child: _mapBody(context)),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, bottom),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final compact =
                    bounds.maxHeight < 380 ||
                    MediaQuery.textScalerOf(context).scale(14) > 20;
                final controls = _controls(
                  context,
                  next,
                  ready: ready,
                  compact: compact,
                );
                final placeholder = ready
                    ? null
                    : Center(
                        child: SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: _mapBody(context),
                          ),
                        ),
                      );
                if (placeholder != null &&
                    bounds.maxHeight < 300 &&
                    bounds.maxWidth >= 560) {
                  return Row(
                    spacing: 16,
                    children: [
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: Column(
                              spacing: 16,
                              children: [_searchRow(context), controls],
                            ),
                          ),
                        ),
                      ),
                      Expanded(child: placeholder),
                    ],
                  );
                }
                return Column(
                  children: [
                    _searchRow(context),
                    const SizedBox(height: 8),
                    Expanded(child: placeholder ?? const SizedBox.shrink()),
                    const SizedBox(height: 8),
                    controls,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchRow(BuildContext context) => Row(
    children: [
      Expanded(
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(28),
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const SearchPage())),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(Icons.search_rounded),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      UiStrings.of(context)!
                          .searchPromotionsProductsAndMerchants,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      IconButton.filledTonal(
        tooltip: UiStrings.of(context)!.profile,
        onPressed: widget.onOpenProfile,
        icon: const Icon(Icons.person_rounded),
      ),
    ],
  );

  Widget _controls(
    BuildContext context,
    CourseOccurrence? next, {
    required bool ready,
    required bool compact,
  }) {
    final theme = Theme.of(context);
    final tools = IconButton.filledTonal(
      tooltip: UiStrings.of(context)!.showUtilities,
      style: IconButton.styleFrom(minimumSize: const Size.square(52)),
      onPressed: _showTools,
      icon: const Icon(Icons.menu_rounded),
    );
    final shortcuts = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          if (next != null) ...[
            ActionChip(
              avatar: const Icon(Icons.menu_book_rounded, size: 18),
              label: Text(
                UiStrings.of(context)!.demo(
                  (_countdown(next.course.startOn(next.day))).toString(),
                  (next.course.title).toString(),
                ),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CoursePage(initialDate: next.day),
                ),
              ),
            ),
            ActionChip(
              avatar: const Icon(Icons.place_outlined, size: 18),
              label: Text(next.course.location),
              onPressed: () => _courseLocation(next),
            ),
          ],
          ActionChip(
            avatar: const Icon(Icons.shield_outlined, size: 18),
            label: Text(UiStrings.of(context)!.safetyCheckIn),
            onPressed: () => _pending(UiStrings.of(context)!.safetyCheckIn),
          ),
        ],
      ),
    );
    final recenter = IconButton.filledTonal(
      tooltip:
          locationMessage ?? UiStrings.of(context)!.centerOnCurrentLocation,
      onPressed: _recenter,
      icon: Icon(
        locationMessage == null
            ? Icons.my_location_rounded
            : Icons.location_disabled_rounded,
      ),
    );
    if (compact || !ready) {
      return Row(
        spacing: 8,
        children: [
          tools,
          Expanded(child: shortcuts),
          if (ready) recenter,
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        shortcuts,
        const SizedBox(height: 8),
        Row(
          spacing: 10,
          children: [
            tools,
            Expanded(
              child: Card(
                key: const ValueKey('map-location-card'),
                margin: EdgeInsets.zero,
                color: theme.colorScheme.surfaceContainerHigh,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              location != null
                                  ? UiStrings.of(context)!.currentLocation
                                  : locationMessage != null
                                  ? UiStrings.of(context)!
                                        .couldNotGetYourLocation
                                  : UiStrings.of(context)!.findingYourLocation,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              location != null
                                  ? UiStrings.of(context)!.locationAccuracyM(
                                      (location!.accuracy.toStringAsFixed(0))
                                          .toString(),
                                    )
                                  : locationMessage ??
                                        UiStrings.of(context)!
                                            .theFirstLocationFixMayTake,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      recenter,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _countdown(DateTime start) {
    final minutes = math.max(1, start.difference(DateTime.now()).inMinutes);
    if (minutes < 60) return uiStrings.inMinuteOtherInMinutes(minutes);
    if (minutes < 1440) return uiStrings.inHourOtherInHours(minutes ~/ 60);
    return '${start.month}/${start.day} ${minuteLabel(start.hour * 60 + start.minute)}';
  }

  Future<void> _courseLocation(CourseOccurrence next) =>
      showModalBottomSheet<void>(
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
                  next.course.location,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text('${next.course.title} · ${next.course.timeLabel}'),
                const SizedBox(height: 8),
                Text(uiStrings.demoClassroomCampusDataIsRequired),
              ],
            ),
          ),
        ),
      );
  Future<void> _pending(String title) => showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Text(uiStrings.comingSoon2),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(uiStrings.gotIt),
        ),
      ],
    ),
  );

  Future<void> _showTools() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                uiStrings.utilities,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              trailing: IconButton(
                tooltip: uiStrings.hideUtilities,
                onPressed: () => Navigator.pop(sheet),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            for (final item in [
              (
                Icons.storefront_rounded,
                uiStrings.campusMerchants,
                const ShopsPage(),
              ),
              (
                Icons.sell_outlined,
                uiStrings.recentPromotions,
                const PromotionsPage(),
              ),
              (Icons.grid_view_rounded, uiStrings.tools, const ToolboxPage()),
            ])
              ListTile(
                leading: Icon(item.$1),
                title: Text(item.$2),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(sheet);
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => item.$3));
                },
              ),
            const Divider(),
            for (final item in [
              (Icons.auto_awesome_rounded, uiStrings.recommendations),
              (Icons.history_rounded, uiStrings.lastOrder),
              (Icons.shopping_cart_outlined, uiStrings.cart),
              (Icons.shield_outlined, uiStrings.safetyCheckIn),
            ])
              ListTile(
                enabled: false,
                leading: Icon(item.$1),
                title: Text(item.$2),
                subtitle: Text(uiStrings.comingSoon),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _mapBody(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (consent == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_amapKey.isEmpty) {
      return _MapPlaceholder(
        icon: Icons.map_rounded,
        title: UiStrings.of(context)!.amapSetupRequired,
        message: UiStrings.of(context)!.amapMissingKey,
        actionLabel: UiStrings.of(context)!.browseCampusMerchants,
        onAction: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const ShopsPage())),
      );
    }
    if (consent == false) {
      return _MapPlaceholder(
        icon: Icons.privacy_tip_rounded,
        title: UiStrings.of(context)!.beforeUsingAmap,
        message: UiStrings.of(context)!.amapProvidesMapsAndLocationServices,
        actionLabel: UiStrings.of(context)!.agreeAndOpenMap,
        onAction: _acceptMapPrivacy,
        footer: TextButton(
          onPressed: () => launchUrl(
            Uri.parse('https://lbs.amap.com/pages/privacy/'),
            mode: LaunchMode.externalApplication,
          ),
          child: Text(UiStrings.of(context)!.readTheAmapPrivacyPolicy),
        ),
      );
    }
    return AMapWidget(
      apiKey: const AMapApiKey(androidKey: _amapKey),
      privacyStatement: const AMapPrivacyStatement(
        hasContains: true,
        hasShow: true,
        hasAgree: true,
      ),
      initialCameraPosition: const CameraPosition(
        target: LatLng(30.315, 114.340),
        zoom: 14,
      ),
      myLocationStyleOptions: MyLocationStyleOptions(
        locationAllowed,
        circleFillColor: colors.primary.withValues(alpha: .12),
        circleStrokeColor: colors.primary,
      ),
      compassEnabled: true,
      scaleEnabled: true,
      onMapCreated: (mapController) => controller = mapController,
      onLocationChanged: (newLocation) {
        if (!mounted || !widget.active || !locationAllowed) return;
        setState(() => location = newLocation);
        if (!centeredOnce) {
          centeredOnce = true;
          controller?.moveCamera(
            CameraUpdate.newLatLngZoom(newLocation.latLng, 17),
          );
        }
      },
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.footer,
  });
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final compact = MediaQuery.sizeOf(context).height < 680;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: EdgeInsets.all(compact ? 14 : 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!compact) ...[
              Icon(icon, size: 56, color: colors.primary),
              const SizedBox(height: 16),
            ],
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 18),
            ?footer,
            if (actionLabel != null)
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      ),
    );
  }
}

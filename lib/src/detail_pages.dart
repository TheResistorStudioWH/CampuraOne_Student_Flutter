import '../l10n/ui_strings.dart';

import 'package:flutter/material.dart';

import 'demo_data.dart';
import 'schedule/course_page.dart';
import 'calendar/calendar_widgets.dart';
import 'widgets/detail_scaffold.dart';
export 'schedule/course_page.dart';
export 'calendar/calendar_widgets.dart' show CalendarPage;
export 'widgets/detail_scaffold.dart';
export 'widgets/announcements.dart'
    show AnnouncementsPage, MarkdownAnnouncementsPage;
export 'widgets/advertisement_deck.dart' show AdvertisementPage;

List<CampusPromotion> activePromotions({required bool hot}) {
  final sales = DemoData.promotions.where((sale) => sale.isActive).toList();
  if (hot) {
    sales.sort(
      (a, b) =>
          (a.endTime ?? DateTime(9999)).compareTo(b.endTime ?? DateTime(9999)),
    );
  } else {
    sales.shuffle();
  }
  return sales;
}

class PromotionsPage extends StatefulWidget {
  const PromotionsPage({super.key, this.initialHot = false, this.initialOrder});
  final List<CampusPromotion>? initialOrder;
  final bool initialHot;
  @override
  State<PromotionsPage> createState() => _PromotionsPageState();
}

class _PromotionsPageState extends State<PromotionsPage> {
  late bool hot = widget.initialHot;
  late List<CampusPromotion> random =
      !widget.initialHot && widget.initialOrder != null
      ? widget.initialOrder!
      : activePromotions(hot: false);

  @override
  Widget build(BuildContext context) {
    final events = hot
        ? activePromotions(hot: true)
        : random.where((sale) => sale.isActive).toList();
    return DetailScaffold(
      title: UiStrings.of(context)!.recentPromotions,
      feature: 'salesTimeline',
      actions: [
        if (!hot)
          IconButton(
            tooltip: UiStrings.of(context)!.refreshSuggestions,
            onPressed: () =>
                setState(() => random = activePromotions(hot: false)),
            icon: const Icon(Icons.refresh_rounded),
          ),
      ],
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                label: Text(UiStrings.of(context)!.randomPicks),
                icon: Icon(Icons.shuffle_rounded),
              ),
              ButtonSegment(
                value: true,
                label: Text(UiStrings.of(context)!.trending),
                icon: Icon(Icons.local_fire_department_rounded),
              ),
            ],
            selected: {hot},
            onSelectionChanged: (value) => setState(() => hot = value.first),
          ),
          const SizedBox(height: 14),
          if (hot)
            Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(UiStrings.of(context)!.demoRankingByEndDate),
            ),
          if (events.isEmpty)
            Text(UiStrings.of(context)!.noActiveDemoPromotions),
          for (final sale in events)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: PromotionRow(sale: sale),
            ),
        ],
      ),
    );
  }
}

class PromotionRow extends StatelessWidget {
  const PromotionRow({super.key, required this.sale});
  final CampusPromotion sale;

  @override
  Widget build(BuildContext context) {
    final product = DemoData.products.firstWhere((p) => p.id == sale.productId);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      leading: CircleAvatar(child: Icon(product.icon)),
      title: Text(sale.rule),
      subtitle: Text('${product.name} · ${sale.remainingLabel}'),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ProductPage(product: product)),
      ),
    );
  }
}

class ToolboxPage extends StatelessWidget {
  const ToolboxPage({super.key});
  @override
  Widget build(BuildContext context) => DetailScaffold(
    title: UiStrings.of(context)!.tools,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.calendar_month_rounded),
            title: Text(UiStrings.of(context)!.classSchedule),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const CoursePage())),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.event_note_rounded),
            title: Text(UiStrings.of(context)!.academicCalendar),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CalendarPage()),
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.storefront_rounded),
            title: Text(UiStrings.of(context)!.campusMerchants),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const ShopsPage())),
          ),
        ),
        const SizedBox(height: 16),
        for (final item in [
          (Icons.wc_rounded, UiStrings.of(context)!.findTheNearestRestroom),
          (Icons.directions_run_rounded, UiStrings.of(context)!.errands),
          (
            Icons.inventory_2_outlined,
            UiStrings.of(context)!.deliveriesAndTakeout,
          ),
          (
            Icons.medical_services_outlined,
            UiStrings.of(context)!.medicalSupplies,
          ),
          (Icons.shopping_bag_outlined, UiStrings.of(context)!.personalCare),
        ])
          ListTile(
            enabled: false,
            leading: Icon(item.$1),
            title: Text(item.$2),
            subtitle: Text(UiStrings.of(context)!.comingSoon),
          ),
      ],
    ),
  );
}

class ShopsPage extends StatelessWidget {
  const ShopsPage({super.key});
  @override
  Widget build(BuildContext context) => DetailScaffold(
    title: UiStrings.of(context)!.campusMerchants,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(UiStrings.of(context)!.demoMerchants),
        ),
        for (final shop in DemoData.shops)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(child: Icon(shop.icon)),
              title: Text(shop.name),
              subtitle: Text('${shop.slogan}\n${shop.address}'),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => ShopPage(shop: shop)),
              ),
            ),
          ),
      ],
    ),
  );
}

class ShopPage extends StatelessWidget {
  const ShopPage({super.key, required this.shop});
  final CampusShop shop;
  @override
  Widget build(BuildContext context) {
    final products = DemoData.products
        .where((p) => p.shopId == shop.id)
        .toList();
    return DetailScaffold(
      title: shop.name,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(shop.icon, size: 42),
                  const SizedBox(height: 12),
                  Text(
                    shop.slogan,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(shop.address),
                  const SizedBox(height: 8),
                  Text(
                    UiStrings.of(context)!.demoMerchants,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            UiStrings.of(context)!.products,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          for (final product in products)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Icon(product.icon)),
                title: Text(product.name),
                subtitle: Text(product.introduction),
                trailing: Text(formatDemoPrice(product.price)),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProductPage(product: product),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ProductPage extends StatelessWidget {
  const ProductPage({super.key, required this.product});
  final CampusProduct product;
  @override
  Widget build(BuildContext context) {
    final shop = DemoData.shops.firstWhere((s) => s.id == product.shopId);
    final sales = DemoData.promotions.where(
      (s) => s.productId == product.id && s.isActive,
    );
    return DetailScaffold(
      title: product.name,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 210,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Icon(product.icon, size: 100),
          ),
          const SizedBox(height: 20),
          Text(product.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
            formatDemoPrice(product.price, fractionDigits: 2),
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: Theme.of(context).colorScheme.primary),
          ),
          const SizedBox(height: 16),
          Text(product.introduction),
          const SizedBox(height: 8),
          Text(
            UiStrings.of(context)!.demoProducts,
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 14),
          for (final sale in sales)
            Chip(
              avatar: const Icon(Icons.sell_rounded, size: 18),
              label: Text(sale.rule),
            ),
          const SizedBox(height: 16),
          ListTile(
            leading: Icon(shop.icon),
            title: Text(shop.name),
            subtitle: Text(shop.address),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => ShopPage(shop: shop)),
            ),
          ),
        ],
      ),
    );
  }
}

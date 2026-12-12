import '../l10n/ui_strings.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_data.dart';
import 'detail_pages.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const _historyKey = 'campura.search.history';
  final controller = TextEditingController();
  final modeMenu = MenuController();
  SearchMode mode = SearchMode.smart;
  List<String> history = [];
  String query = '';
  bool submitted = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (!mounted || raw == null) return;
    try {
      final value = jsonDecode(raw);
      setState(
        () => history = value is List
            ? value.whereType<String>().take(8).toList()
            : [],
      );
    } on FormatException {
      setState(() => history = []);
    }
  }

  Future<void> _submit(String value) async {
    final cleaned = value.trim();
    if (cleaned.isEmpty) return;
    modeMenu.close();
    FocusScope.of(context).unfocus();
    final updated = [
      cleaned,
      ...history.where((item) => item.toLowerCase() != cleaned.toLowerCase()),
    ].take(8).toList();
    setState(() {
      query = cleaned;
      submitted = true;
      history = updated;
      controller.text = cleaned;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, jsonEncode(updated));
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hits = searchDemo(query, mode);
    return Scaffold(
      appBar: AppBar(title: Text(UiStrings.of(context)!.campusSearch)),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SearchBar(
                controller: controller,
                elevation: const WidgetStatePropertyAll(0),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 16),
                ),
                autoFocus: true,
                onTap: modeMenu.close,
                hintText: UiStrings.of(context)!
                    .searchPromotionsProductsAndMerchants,
                leading: const Icon(Icons.search_rounded),
                trailing: [
                  if (query.isNotEmpty)
                    IconButton(
                      tooltip: UiStrings.of(context)!.clear,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        controller.clear();
                        setState(() {
                          query = '';
                          submitted = false;
                        });
                      },
                    ),
                ],
                onChanged: (value) => setState(() {
                  query = value;
                  submitted = false;
                }),
                onSubmitted: _submit,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: MenuAnchor(
                  controller: modeMenu,
                  menuChildren: [
                    for (final option in SearchMode.values)
                      MenuItemButton(
                        leadingIcon: Icon(
                          mode == option
                              ? Icons.check_rounded
                              : Icons.search_rounded,
                        ),
                        onPressed: () => setState(() => mode = option),
                        child: Text(option.title),
                      ),
                  ],
                  builder: (context, menu, _) => TextButton.icon(
                    key: const ValueKey('search-mode-menu'),
                    onPressed: () {
                      if (menu.isOpen) {
                        menu.close();
                      } else {
                        FocusScope.of(context).unfocus();
                        menu.open();
                      }
                    },
                    icon: const Icon(Icons.tune_rounded),
                    label: Text(
                      UiStrings.of(context)!
                          .searchScope((mode.title).toString()),
                    ),
                  ),
                ),
              ),
            ),
            if (query.trim().isEmpty)
              ..._historyList()
            else if (hits.isEmpty)
              Center(child: Text(UiStrings.of(context)!.noMatchingDemoResults))
            else ...[
              Text(
                submitted
                    ? UiStrings.of(context)!.searchResults
                    : UiStrings.of(context)!.liveSuggestions,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              for (final hit in hits)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(child: Icon(hit.icon)),
                    title: Text(hit.title),
                    subtitle: Text(hit.subtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      if (!submitted) _submit(query);
                      _openHit(hit);
                    },
                  ),
                ),
            ],
            const SizedBox(height: 14),
            Text(
              UiStrings.of(context)!.demoSearch,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _historyList() {
    if (history.isEmpty) {
      return [Center(child: Text(uiStrings.enterAKeywordToFindCampus))];
    }
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              uiStrings.recentSearches,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          TextButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove(_historyKey);
              if (mounted) setState(() => history = []);
            },
            child: Text(uiStrings.clear),
          ),
        ],
      ),
      for (final item in history)
        ListTile(
          leading: const Icon(Icons.history_rounded),
          title: Text(item),
          onTap: () => _submit(item),
          trailing: IconButton(
            tooltip: uiStrings.deleteSearchFromHistory,
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: () async {
              setState(() => history.remove(item));
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString(_historyKey, jsonEncode(history));
            },
          ),
        ),
    ];
  }

  void _openHit(SearchHit hit) {
    Widget page;
    switch (hit.kind) {
      case 'shop':
        page = ShopPage(
          shop: DemoData.shops.firstWhere((s) => s.id == hit.targetId),
        );
      case 'product':
        page = ProductPage(
          product: DemoData.products.firstWhere((p) => p.id == hit.targetId),
        );
      default:
        final sale = DemoData.promotions.firstWhere(
          (s) => s.id == hit.targetId,
        );
        page = ProductPage(
          product: DemoData.products.firstWhere((p) => p.id == sale.productId),
        );
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

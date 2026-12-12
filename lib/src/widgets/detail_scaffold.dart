import '../../l10n/ui_strings.dart';

import 'package:flutter/material.dart';

import 'tile_settings.dart';

class DetailScaffold extends StatelessWidget {
  const DetailScaffold({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.feature,
  });
  final String title;
  final Widget child;
  final List<Widget>? actions;
  final String? feature;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 4,
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        ...?actions,
        if (feature != null)
          IconButton(
            tooltip: UiStrings.of(context)!.tileSettings,
            onPressed: () => showTileSettings(context, feature!, title),
            icon: const Icon(Icons.tune_rounded),
          ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: child,
        ),
      ),
    ),
  );
}

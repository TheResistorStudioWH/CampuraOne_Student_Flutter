import '../l10n/ui_strings.dart';

import 'package:flutter/material.dart';

class SchoolConfigurationError extends StatelessWidget {
  const SchoolConfigurationError({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.dns_outlined, size: 56),
              const SizedBox(height: 16),
              Text(
                UiStrings.of(context)!.schoolServerSetupRequired,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                UiStrings.of(context)!.setCampuraApiBaseUrlIn,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

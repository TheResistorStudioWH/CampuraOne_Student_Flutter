import 'package:flutter/material.dart';

class SchoolConfigurationError extends StatelessWidget {
  const SchoolConfigurationError({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.dns_outlined, size: 56),
              const SizedBox(height: 16),
              Text(
                '学校服务器尚未配置',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                '请在构建配置中设置 CAMPURA_API_BASE_URL。'
                '地址必须是仅含 HTTPS 域名的根地址。',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

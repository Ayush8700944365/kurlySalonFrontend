import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/server_config_sheet.dart';

class ActionResultArgs {
  const ActionResultArgs({
    required this.isSuccess,
    required this.title,
    required this.message,
    this.primaryLabel = 'Continue',
    this.primaryRoute,
    this.secondaryLabel,
    this.secondaryRoute,
  });

  final bool isSuccess;
  final String title;
  final String message;
  final String primaryLabel;
  final String? primaryRoute;
  final String? secondaryLabel;
  final String? secondaryRoute;
}

class ActionResultScreen extends StatelessWidget {
  const ActionResultScreen({super.key, required this.args});

  final ActionResultArgs args;

  @override
  Widget build(BuildContext context) {
    final color = args.isSuccess ? AppColors.success : AppColors.error;
    return Scaffold(
      appBar: AppBar(title: Text(args.isSuccess ? 'Success' : 'Action Failed')),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 500,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: AppSurfaceCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        args.isSuccess
                            ? Icons.check_circle_rounded
                            : Icons.error_outline_rounded,
                        color: color,
                        size: 42,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      args.title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      args.message,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          if (args.primaryRoute != null) {
                            context.go(args.primaryRoute!);
                          } else {
                            Navigator.of(context).pop();
                          }
                        },
                        child: Text(args.primaryLabel),
                      ),
                    ),
                    if (args.secondaryLabel != null) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () {
                            if (args.secondaryRoute != null) {
                              context.go(args.secondaryRoute!);
                            } else {
                              Navigator.of(context).pop();
                            }
                          },
                          child: Text(args.secondaryLabel!),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SystemStatusScreen extends StatelessWidget {
  const SystemStatusScreen({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.accentColor = AppColors.error,
    this.primaryLabel = 'Try Again',
    this.onPrimary,
    this.showServerConfig = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color accentColor;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final bool showServerConfig;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 500,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: AppSurfaceCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 40, color: accentColor),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onPrimary ?? () => context.go('/explore'),
                        child: Text(primaryLabel),
                      ),
                    ),
                    if (showServerConfig) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => showServerConfigSheet(context),
                          icon: const Icon(Icons.dns_outlined, size: 18),
                          label: const Text('Server Settings'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

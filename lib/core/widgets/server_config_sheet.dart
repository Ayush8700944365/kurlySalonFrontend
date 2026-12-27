import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/data/repositories/auth_repository.dart';

Future<void> showServerConfigSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => const _ServerConfigSheet(),
  );
}

class _ServerConfigSheet extends ConsumerStatefulWidget {
  const _ServerConfigSheet();

  @override
  ConsumerState<_ServerConfigSheet> createState() => _ServerConfigSheetState();
}

class _ServerConfigSheetState extends ConsumerState<_ServerConfigSheet> {
  late final TextEditingController _controller;
  bool _testing = false;
  String? _healthStatus;
  bool? _healthy;

  @override
  void initState() {
    super.initState();
    _controller =
        TextEditingController(text: ref.read(appConfigProvider).baseUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest() async {
    await ref.read(appConfigProvider.notifier).setBaseUrl(_controller.text);
    setState(() {
      _testing = true;
      _healthStatus = null;
    });
    try {
      final health = await ref.read(authRepositoryProvider).checkHealth();
      if (!mounted) return;
      final status = (health['status'] ?? 'UP').toString();
      final db = (health['database'] ?? 'UP').toString();
      setState(() {
        _healthy = status == 'UP';
        _healthStatus = 'Connected: Service $status • MongoDB $db';
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.displayMessage : e.toString();
      var hint = '';
      if (kIsWeb) {
        final uri = Uri.base;
        final origin = (uri.scheme == 'http' || uri.scheme == 'https')
            ? '${uri.scheme}://${uri.authority}'
            : 'this web origin';
        hint =
            '\nWeb Note: Browser requests originate from $origin. Your Spring Boot server must allow $origin in CORS (or run Chrome with --web-port=5173 or --web-port=3000).';
      } else if (_controller.text.contains('10.0.2.2')) {
        hint =
            '\nNote: 10.0.2.2 only works on Android Emulator. On a physical phone, tap ADB / Localhost (with adb reverse tcp:8080 tcp:8080) or enter your PC Wi-Fi IP.';
      } else if (_controller.text.contains('127.0.0.1') ||
          _controller.text.contains('localhost')) {
        hint =
            '\nNote: On a physical phone over USB, run: adb reverse tcp:8080 tcp:8080. Over Wi-Fi, enter your PC LAN IP (e.g. http://192.168.1.10:8080).';
      }
      setState(() {
        _healthy = false;
        _healthStatus = '$msg$hint';
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Backend Server Configuration',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Connect to your KurlySaloon Spring Boot API (Emulator, LAN IP, or HTTPS production).',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (kIsWeb)
                ActionChip(
                  avatar: const Icon(Icons.public_rounded, size: 16),
                  label: const Text('Local Web (localhost:8080)'),
                  onPressed: () =>
                      _controller.text = AppConfigPresets.webLocalhost,
                )
              else ...[
                ActionChip(
                  avatar: const Icon(Icons.phone_android_rounded, size: 16),
                  label: const Text('Emulator (10.0.2.2:8080)'),
                  onPressed: () =>
                      _controller.text = AppConfigPresets.androidEmulator,
                ),
                ActionChip(
                  avatar: const Icon(Icons.usb_rounded, size: 16),
                  label: const Text('ADB / Localhost'),
                  onPressed: () =>
                      _controller.text = AppConfigPresets.localhostAdb,
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _testing ? null : _saveAndTest(),
            decoration: const InputDecoration(
              labelText: 'API Base URL',
              hintText: kIsWeb
                  ? AppConfigPresets.webLocalhost
                  : AppConfigPresets.androidEmulator,
              prefixIcon: Icon(Icons.link_rounded),
            ),
          ),
          if (_healthStatus != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (_healthy == true ? AppColors.success : AppColors.error)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _healthStatus!,
                style: TextStyle(
                  color:
                      _healthy == true ? AppColors.success : AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await ref
                        .read(appConfigProvider.notifier)
                        .setBaseUrl(_controller.text);
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      AppSnackbar.showSuccess(
                        context,
                        'Server URL saved: ${ref.read(appConfigProvider).baseUrl}',
                      );
                    }
                  },
                  child: const Text('Save Only'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _testing ? null : _saveAndTest,
                  icon: _testing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.bolt_rounded, size: 18),
                  label: const Text('Save & Test'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

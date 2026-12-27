import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/qr_session_helper.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/booking_repository.dart';
import 'package:kurly_saloon/data/repositories/service_session_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/service_session_models.dart';
import 'package:kurly_saloon/features/customer/booking/my_bookings_provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key, this.expectedBooking});

  final BookingModel? expectedBooking;

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

enum _ScanOutcomeType { scanning, verifying, verified, invalid, expired, denied }

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final MobileScannerController _scannerCtrl = MobileScannerController();
  bool _torchOn = false;
  bool _processing = false;
  _ScanOutcomeType _state = _ScanOutcomeType.scanning;
  String? _statusTitle;
  String? _statusMessage;
  BookingModel? _verifiedBooking;
  ServiceSessionModel? _verifiedSession;

  @override
  void dispose() {
    _scannerCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRawCode(String raw) async {
    if (_processing) return;
    _processing = true;
    setState(() => _state = _ScanOutcomeType.verifying);

    final trimmed = raw.trim();
    final payload = QrSessionPayload.tryDecode(trimmed);

    // Path A: Server-issued dynamic qrToken (Postman Section 13)
    if (payload == null) {
      if (trimmed.length < 6 || trimmed.startsWith('{')) {
        setState(() {
          _state = _ScanOutcomeType.invalid;
          _statusTitle = 'Invalid Session QR Code';
          _statusMessage =
              'This QR code does not belong to a KurlySaloon active service session.';
        });
        return;
      }

      try {
        final sessionRepo = ref.read(serviceSessionRepositoryProvider);
        var session = await sessionRepo.customerScanQr(trimmed);

        if (widget.expectedBooking != null &&
            session.bookingId.isNotEmpty &&
            session.bookingId != widget.expectedBooking!.id) {
          setState(() {
            _state = _ScanOutcomeType.denied;
            _statusTitle = 'Wrong Booking QR';
            _statusMessage =
                'This QR belongs to booking ${session.bookingReference ?? session.bookingId}, not your selected booking.';
          });
          return;
        }

        if (session.sessionId.isNotEmpty && !session.isActive) {
          try {
            session =
                await sessionRepo.customerActivateSession(session.sessionId);
          } catch (_) {
            // Scan alone may already activate on some backend setups
          }
        }

        BookingModel? booking;
        final targetBookingId =
            session.bookingId.isNotEmpty ? session.bookingId : widget.expectedBooking?.id;
        if (targetBookingId != null && targetBookingId.isNotEmpty) {
          try {
            booking = await ref
                .read(bookingRepositoryProvider)
                .getMyBookingById(targetBookingId);
          } catch (_) {}
        }

        await ref.read(myBookingsProvider.notifier).refresh();
        if (!mounted) return;
        setState(() {
          _verifiedSession = session;
          _verifiedBooking = booking;
          _state = _ScanOutcomeType.verified;
          _statusTitle = 'Session Activated!';
          _statusMessage = session.message ??
              'Verified with ${session.barberName ?? booking?.barberName ?? 'your barber'}. Track live service progress below.';
        });
      } on ApiException catch (e) {
        if (!mounted) return;
        final msg = e.displayMessage.toLowerCase();
        final outcome = msg.contains('expir')
            ? _ScanOutcomeType.expired
            : (msg.contains('used') || msg.contains('invalid'))
                ? _ScanOutcomeType.invalid
                : _ScanOutcomeType.denied;
        setState(() {
          _state = outcome;
          _statusTitle = outcome == _ScanOutcomeType.expired
              ? 'QR Code Expired'
              : outcome == _ScanOutcomeType.invalid
                  ? 'Invalid or Used QR'
                  : 'Verification Denied';
          _statusMessage = e.displayMessage;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _state = _ScanOutcomeType.denied;
          _statusTitle = 'Verification Failed';
          _statusMessage = 'Unable to verify session QR against server.';
        });
      }
      return;
    }

    // Path B: Client-wrapped structured JSON payload fallback
    if (payload.isExpired) {
      setState(() {
        _state = _ScanOutcomeType.expired;
        _statusTitle = 'QR Code Expired';
        _statusMessage =
            'This dynamic QR expired after 5 minutes. Ask your barber to generate a fresh QR code.';
      });
      return;
    }

    final nonceStore = ref.read(usedQrNonceStoreProvider);
    if (nonceStore.isUsed(payload.nonce)) {
      setState(() {
        _state = _ScanOutcomeType.invalid;
        _statusTitle = 'QR Already Used';
        _statusMessage =
            'Duplicate scan blocked. Single-use session QR codes cannot be reused.';
      });
      return;
    }

    if (widget.expectedBooking != null &&
        widget.expectedBooking!.id != payload.bookingId) {
      setState(() {
        _state = _ScanOutcomeType.denied;
        _statusTitle = 'Wrong Booking QR';
        _statusMessage =
            'This QR code is issued for booking ${payload.bookingReference}, not your selected booking.';
      });
      return;
    }

    try {
      final repo = ref.read(bookingRepositoryProvider);
      var booking = await repo.getMyBookingById(payload.bookingId);

      if (booking.branchId != payload.branchId) {
        setState(() {
          _state = _ScanOutcomeType.denied;
          _statusTitle = 'Branch Mismatch';
          _statusMessage =
              'Scanned QR belongs to a different salon branch and was blocked.';
        });
        return;
      }

      if (booking.barberProfileId != payload.barberProfileId) {
        setState(() {
          _state = _ScanOutcomeType.denied;
          _statusTitle = 'Barber Mismatch';
          _statusMessage =
              'This QR code belongs to another stylist and cannot activate your session.';
        });
        return;
      }

      if (payload.salonId != null &&
          booking.salonId != null &&
          payload.salonId != booking.salonId) {
        setState(() {
          _state = _ScanOutcomeType.denied;
          _statusTitle = 'Salon Mismatch';
          _statusMessage = 'QR code belongs to another salon.';
        });
        return;
      }

      if (booking.status == BookingStatus.confirmed) {
        booking = await repo.checkInBooking(booking.id);
      }

      await nonceStore.markUsed(payload.nonce);
      await ref.read(myBookingsProvider.notifier).refresh();

      if (!mounted) return;
      setState(() {
        _verifiedBooking = booking;
        _state = _ScanOutcomeType.verified;
        _statusTitle = 'Session Verified!';
        _statusMessage = booking.status == BookingStatus.inProgress
            ? 'Your service session with ${booking.barberName ?? 'your barber'} is now active.'
            : 'Checked in successfully for ${booking.serviceName ?? 'your appointment'}.';
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException
          ? e.displayMessage
          : 'Unable to verify this session against the backend.';
      setState(() {
        _state = _ScanOutcomeType.denied;
        _statusTitle = 'Unauthorized or Unverified Session';
        _statusMessage = msg;
      });
    }
  }

  void _resetScanner() {
    setState(() {
      _processing = false;
      _state = _ScanOutcomeType.scanning;
      _statusTitle = null;
      _statusMessage = null;
      _verifiedBooking = null;
      _verifiedSession = null;
    });
  }

  Future<void> _openManualEntrySheet() async {
    final ctrl = TextEditingController();
    final submitted = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter Barber QR Token'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'If camera preview is unavailable, paste the server QR token or dynamic QR payload shown on your barber screen.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Session QR Token / Payload',
                hintText: 'Paste dynamic token or QR JSON',
              ),
            ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (submitted != null && submitted.isNotEmpty) {
      await _handleRawCode(submitted);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Barber Session QR'),
        actions: [
          IconButton(
            tooltip: 'Toggle flash',
            onPressed: () async {
              await _scannerCtrl.toggleTorch();
              setState(() => _torchOn = !_torchOn);
            },
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Paste QR Payload',
            onPressed: _openManualEntrySheet,
            icon: const Icon(Icons.qr_code_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: _state == _ScanOutcomeType.scanning
            ? _buildScannerView(context)
            : _buildOutcomeView(context),
      ),
    );
  }

  Widget _buildScannerView(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                controller: _scannerCtrl,
                onDetect: (capture) {
                  for (final barcode in capture.barcodes) {
                    final value = barcode.rawValue;
                    if (value != null && value.isNotEmpty) {
                      _handleRawCode(value);
                      break;
                    }
                  }
                },
                errorBuilder: (context, error) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: AppSurfaceCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.no_photography_outlined,
                              size: 46,
                              color: AppColors.error,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Camera Unavailable or Denied',
                              style: Theme.of(context).textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Grant camera access in system settings or paste the QR payload directly.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                OutlinedButton(
                                  onPressed: openAppSettings,
                                  child: const Text('App Settings'),
                                ),
                                FilledButton(
                                  onPressed: _openManualEntrySheet,
                                  child: const Text('Enter QR Payload'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              IgnorePointer(
                child: Center(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.secondaryLight,
                        width: 3,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          color: Theme.of(context).colorScheme.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Point camera at your barber’s live session QR code',
                style: Theme.of(context).textTheme.titleSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Single-use dynamic QR • 5-minute expiry • Branch & barber verified',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOutcomeView(BuildContext context) {
    if (_state == _ScanOutcomeType.verifying) {
      return const AppLoadingView(message: 'Verifying session with server...');
    }

    final isVerified = _state == _ScanOutcomeType.verified;
    final accent = isVerified
        ? AppColors.success
        : (_state == _ScanOutcomeType.expired
            ? AppColors.warning
            : AppColors.error);
    final icon = isVerified
        ? Icons.verified_rounded
        : (_state == _ScanOutcomeType.expired
            ? Icons.timer_off_rounded
            : Icons.gpp_bad_rounded);

    return ResponsiveContainer(
      maxWidth: 540,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: AppSurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 42, color: accent),
                ),
                const SizedBox(height: 16),
                Text(
                  _statusTitle ?? 'Scan Complete',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _statusMessage ?? '',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (_verifiedBooking != null || _verifiedSession != null) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  AppKeyValueRow(
                    label: 'Reference',
                    value: _verifiedBooking?.bookingReference ??
                        _verifiedSession?.bookingReference ??
                        _verifiedSession?.bookingId ??
                        '-',
                  ),
                  AppKeyValueRow(
                    label: 'Service',
                    value: _verifiedBooking?.serviceName ??
                        _verifiedSession?.serviceName ??
                        'Salon Service',
                  ),
                  AppKeyValueRow(
                    label: 'Barber',
                    value: _verifiedBooking?.barberName ??
                        _verifiedSession?.barberName ??
                        'Assigned Barber',
                  ),
                  if (_verifiedSession != null)
                    AppKeyValueRow(
                      label: 'Progress',
                      value: '${_verifiedSession!.progressPercentage}%',
                    ),
                  const SizedBox(height: 8),
                  StatusPill(
                    label: _verifiedBooking?.status.label ??
                        _verifiedSession?.status ??
                        'ACTIVE',
                    color: _verifiedBooking != null
                        ? bookingStatusColor(_verifiedBooking!.status)
                        : AppColors.success,
                  ),
                ],
                const SizedBox(height: 22),
                if (isVerified &&
                    (_verifiedBooking != null ||
                        (_verifiedSession?.bookingId.isNotEmpty ?? false))) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => context.go(
                        '/queue/${_verifiedBooking?.id ?? _verifiedSession!.bookingId}',
                      ),
                      icon: const Icon(Icons.radar_rounded),
                      label: const Text('Track Service Session'),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _resetScanner,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: Text(isVerified ? 'Scan Another QR' : 'Try Again'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

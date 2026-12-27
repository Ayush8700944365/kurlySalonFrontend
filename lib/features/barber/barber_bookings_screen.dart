import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/barber_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';

class BarberBookingsScreen extends ConsumerStatefulWidget {
  const BarberBookingsScreen({super.key});

  @override
  ConsumerState<BarberBookingsScreen> createState() =>
      _BarberBookingsScreenState();
}

class _BarberBookingsScreenState extends ConsumerState<BarberBookingsScreen> {
  BookingStatus? _status;
  List<BookingModel> _items = [];
  int _page = 0;
  bool _hasNext = false;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _load(reset: true));
  }

  Future<void> _load({bool reset = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final targetPage = reset ? 0 : _page + 1;
      final paged = await ref.read(barberRepositoryProvider).getMyBookingsPaged(
            status: _status,
            page: targetPage,
          );
      if (!mounted) return;
      setState(() {
        _items = reset ? paged.content : [..._items, ...paged.content];
        _page = paged.page;
        _hasNext = paged.hasNext;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        actions: const [NotificationBellButton()],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  selected: _status == null,
                  label: const Text('All'),
                  onSelected: (_) {
                    setState(() => _status = null);
                    _load(reset: true);
                  },
                ),
                const SizedBox(width: 8),
                ...BookingStatus.values.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: _status == s,
                      label: Text(s.label),
                      onSelected: (_) {
                        setState(() => _status = s);
                        _load(reset: true);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading && _items.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: ShimmerListPlaceholder(count: 4, height: 110),
                  )
                : _error != null && _items.isEmpty
                    ? ErrorStateView(
                        error: _error!,
                        onRetry: () => _load(reset: true),
                      )
                    : _items.isEmpty
                        ? const EmptyStateView(
                            icon: Icons.history_rounded,
                            title: 'No Bookings Found',
                            subtitle: 'Bookings matching this filter appear here.',
                          )
                        : RefreshIndicator(
                            onRefresh: () => _load(reset: true),
                            child: ResponsiveContainer(
                              child: ListView.separated(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                itemCount: _items.length + (_hasNext ? 1 : 0),
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) {
                                  if (i >= _items.length) {
                                    return Center(
                                      child: OutlinedButton(
                                        onPressed: () => _load(reset: false),
                                        child: const Text('Load More'),
                                      ),
                                    );
                                  }
                                  final b = _items[i];
                                  return Card(
                                    child: ListTile(
                                      title: Text(
                                        '${b.serviceName ?? 'Service'} • ${b.customerName ?? 'Guest'}',
                                      ),
                                      subtitle: Text(
                                        '${DateTimeUtils.displayDateTime(b.scheduledStartAt)} • ${CurrencyUtils.formatInr(b.servicePrice)}',
                                      ),
                                      trailing: StatusPill(
                                        label: b.status.label,
                                        color: bookingStatusColor(b.status),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

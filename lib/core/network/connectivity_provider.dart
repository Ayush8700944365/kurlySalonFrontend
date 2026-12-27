import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final connectivityStreamProvider =
    StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

final isOfflineProvider = Provider<bool>((ref) {
  final status = ref.watch(connectivityStreamProvider);
  return status.maybeWhen(
    data: (results) =>
        results.isNotEmpty && results.every((r) => r == ConnectivityResult.none),
    orElse: () => false,
  );
});

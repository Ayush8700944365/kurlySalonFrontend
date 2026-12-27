import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kurly_saloon/data/repositories/public_repository.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';

class ExploreFilter {
  const ExploreFilter({
    this.query = '',
    this.city = '',
    this.onlyOpen = false,
    this.minRating,
    this.sortBy = 'rating',
    this.lat,
    this.lng,
    this.radiusKm = 15,
  });

  final String query;
  final String city;
  final bool onlyOpen;
  final double? minRating;
  final String sortBy;
  final double? lat;
  final double? lng;
  final double radiusKm;

  bool get hasLocation => lat != null && lng != null;

  ExploreFilter copyWith({
    String? query,
    String? city,
    bool? onlyOpen,
    double? minRating,
    bool clearMinRating = false,
    String? sortBy,
    double? lat,
    double? lng,
    bool clearLocation = false,
    double? radiusKm,
  }) {
    return ExploreFilter(
      query: query ?? this.query,
      city: city ?? this.city,
      onlyOpen: onlyOpen ?? this.onlyOpen,
      minRating: clearMinRating ? null : (minRating ?? this.minRating),
      sortBy: sortBy ?? this.sortBy,
      lat: clearLocation ? null : (lat ?? this.lat),
      lng: clearLocation ? null : (lng ?? this.lng),
      radiusKm: radiusKm ?? this.radiusKm,
    );
  }
}

class ExploreState {
  const ExploreState({
    this.filter = const ExploreFilter(),
    this.salons = const [],
    this.featuredSalons = const [],
    this.queueWaitBySalon = const {},
    this.queueCountBySalon = const {},
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isLocating = false,
    this.hasNext = false,
    this.page = 0,
    this.totalElements = 0,
    this.locationNotice,
    this.error,
  });

  final ExploreFilter filter;
  final List<SalonModel> salons;
  final List<SalonModel> featuredSalons;
  final Map<String, int> queueWaitBySalon;
  final Map<String, int> queueCountBySalon;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isLocating;
  final bool hasNext;
  final int page;
  final int totalElements;
  final String? locationNotice;
  final Object? error;

  int? effectiveWaitMinutes(SalonModel s) =>
      s.estimatedWaitMinutes ?? queueWaitBySalon[s.id];

  int? effectiveQueueCount(SalonModel s) =>
      s.activeQueueCount ?? queueCountBySalon[s.id];

  ExploreState copyWith({
    ExploreFilter? filter,
    List<SalonModel>? salons,
    List<SalonModel>? featuredSalons,
    Map<String, int>? queueWaitBySalon,
    Map<String, int>? queueCountBySalon,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isLocating,
    bool? hasNext,
    int? page,
    int? totalElements,
    String? locationNotice,
    bool clearLocationNotice = false,
    Object? error,
    bool clearError = false,
  }) {
    return ExploreState(
      filter: filter ?? this.filter,
      salons: salons ?? this.salons,
      featuredSalons: featuredSalons ?? this.featuredSalons,
      queueWaitBySalon: queueWaitBySalon ?? this.queueWaitBySalon,
      queueCountBySalon: queueCountBySalon ?? this.queueCountBySalon,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isLocating: isLocating ?? this.isLocating,
      hasNext: hasNext ?? this.hasNext,
      page: page ?? this.page,
      totalElements: totalElements ?? this.totalElements,
      locationNotice: clearLocationNotice
          ? null
          : (locationNotice ?? this.locationNotice),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ExploreNotifier extends StateNotifier<ExploreState> {
  ExploreNotifier(this._repo) : super(const ExploreState()) {
    refresh();
  }

  final PublicRepository _repo;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final f = state.filter;
      final useNearbyEndpoint = f.hasLocation &&
          f.query.trim().isEmpty &&
          f.city.trim().isEmpty &&
          f.minRating == null;

      PagedResponse<SalonModel> paged;
      if (useNearbyEndpoint) {
        try {
          paged = await _repo.getNearbySalons(
            latitude: f.lat!,
            longitude: f.lng!,
            radiusKm: f.radiusKm,
            page: 0,
          );
        } catch (_) {
          paged = await _repo.searchSalons(
            query: f.query,
            city: f.city,
            isOpen: f.onlyOpen ? true : null,
            minRating: f.minRating,
            lat: f.lat,
            lng: f.lng,
            radiusKm: f.hasLocation ? f.radiusKm : null,
            sortBy: f.sortBy == 'queueWait' ? 'rating' : f.sortBy,
            page: 0,
          );
        }
      } else {
        paged = await _repo.searchSalons(
          query: f.query,
          city: f.city,
          isOpen: f.onlyOpen ? true : null,
          minRating: f.minRating,
          lat: f.lat,
          lng: f.lng,
          radiusKm: f.hasLocation ? f.radiusKm : null,
          sortBy: f.sortBy == 'queueWait' ? 'rating' : f.sortBy,
          page: 0,
        );
      }

      List<SalonModel> featured = state.featuredSalons;
      try {
        featured = await _repo.getPublicSalons(isOpen: true);
      } catch (_) {}

      var list = paged.content;
      if (useNearbyEndpoint && f.onlyOpen) {
        list = list.where((s) => s.isOpen).toList();
      }

      final waitMap = Map<String, int>.from(state.queueWaitBySalon);
      final countMap = Map<String, int>.from(state.queueCountBySalon);

      // Hydrate live queue metrics for up to 6 visible salons if backend search didn't embed them
      final missingQueue = list
          .where(
            (s) => s.estimatedWaitMinutes == null && !waitMap.containsKey(s.id),
          )
          .take(6)
          .toList();
      if (missingQueue.isNotEmpty) {
        await Future.wait(
          missingQueue.map((s) async {
            try {
              final branches = await _repo.getSalonBranches(s.id);
              if (branches.isEmpty) return;
              final q = await _repo.getBranchQueue(branches.first.id);
              final activeWait = q.barberQueues.isNotEmpty
                  ? q.barberQueues
                      .map((b) => b.estimatedWaitMinutes)
                      .reduce((a, b) => a < b ? a : b)
                  : q.totalWaiting * 15;
              waitMap[s.id] = activeWait;
              countMap[s.id] = q.totalWaiting + q.inProgressCount;
            } catch (_) {
              // Non-fatal if salon has no branches or queue endpoint is 404
            }
          }),
        );
      }

      if (f.sortBy == 'queueWait') {
        list = [...list]..sort((a, b) {
            if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
            final wa = a.estimatedWaitMinutes ?? waitMap[a.id] ?? 9999;
            final wb = b.estimatedWaitMinutes ?? waitMap[b.id] ?? 9999;
            if (wa != wb) return wa.compareTo(wb);
            final da = a.distanceKm ?? 9999.0;
            final db = b.distanceKm ?? 9999.0;
            if (da != db) return da.compareTo(db);
            return b.rating.compareTo(a.rating);
          });
      }

      if (!mounted) return;
      state = state.copyWith(
        salons: list,
        featuredSalons: featured.take(6).toList(),
        queueWaitBySalon: waitMap,
        queueCountBySalon: countMap,
        hasNext: paged.hasNext,
        page: paged.page,
        totalElements: paged.totalElements,
        isLoading: false,
      );
    } catch (e) {
      if (mounted) {
        state = state.copyWith(isLoading: false, error: e);
      }
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasNext) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final f = state.filter;
      final paged = await _repo.searchSalons(
        query: f.query,
        city: f.city,
        isOpen: f.onlyOpen ? true : null,
        minRating: f.minRating,
        lat: f.lat,
        lng: f.lng,
        radiusKm: f.hasLocation ? f.radiusKm : null,
        sortBy: f.sortBy == 'queueWait' ? 'rating' : f.sortBy,
        page: state.page + 1,
      );
      if (!mounted) return;
      state = state.copyWith(
        salons: [...state.salons, ...paged.content],
        hasNext: paged.hasNext,
        page: paged.page,
        totalElements: paged.totalElements,
        isLoadingMore: false,
      );
    } catch (e) {
      if (mounted) {
        state = state.copyWith(isLoadingMore: false, error: e);
      }
    }
  }

  void setQuery(String q) {
    state = state.copyWith(filter: state.filter.copyWith(query: q));
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 380), refresh);
  }

  void updateFilter(ExploreFilter nextFilter) {
    state = state.copyWith(filter: nextFilter);
    refresh();
  }

  Future<void> detectGpsLocation() async {
    state = state.copyWith(isLocating: true, clearLocationNotice: true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        state = state.copyWith(
          isLocating: false,
          locationNotice: 'Location services are off on this device.',
        );
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        state = state.copyWith(
          isLocating: false,
          locationNotice: 'Location permission denied. Filter by city instead.',
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 8),
      );
      state = state.copyWith(
        isLocating: false,
        filter: state.filter.copyWith(
          lat: pos.latitude,
          lng: pos.longitude,
          sortBy: 'distance',
        ),
        locationNotice:
            'GPS active (${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)})',
      );
      await refresh();
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          isLocating: false,
          locationNotice: 'Could not read GPS position; showing all cities.',
        );
      }
    }
  }

  void clearGpsLocation() {
    state = state.copyWith(
      clearLocationNotice: true,
      filter: state.filter.copyWith(
        clearLocation: true,
        sortBy: state.filter.sortBy == 'distance' ? 'rating' : null,
      ),
    );
    refresh();
  }
}

final exploreProvider =
    StateNotifierProvider<ExploreNotifier, ExploreState>((ref) {
  return ExploreNotifier(ref.watch(publicRepositoryProvider));
});

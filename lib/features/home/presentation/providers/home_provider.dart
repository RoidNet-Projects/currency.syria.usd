import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../../domain/models/snapshot.dart';
import '../../domain/models/currency.dart';
import '../../data/api_repository.dart';
import '../../data/cache_repository.dart';
import '../../data/sse_repository.dart';
import '../../../../core/providers/connection_provider.dart';

final cacheRepositoryProvider = Provider((ref) => CacheRepository());
final apiRepositoryProvider = Provider((ref) => ApiRepository());
final sseRepositoryProvider = Provider((ref) => SseRepository());


final homeStateProvider = StateNotifierProvider<HomeStateNotifier, AsyncValue<Snapshot>>((ref) {
  final cache = ref.watch(cacheRepositoryProvider);
  final api = ref.watch(apiRepositoryProvider);
  final sse = ref.watch(sseRepositoryProvider);
  return HomeStateNotifier(cache, api, sse, ref);
});

class HomeStateNotifier extends StateNotifier<AsyncValue<Snapshot>> {
  final CacheRepository _cacheRepo;
  final ApiRepository _apiRepo;
  final SseRepository _sseRepo;
  final Ref _ref;
  Timer? _heartbeatTimer;

  HomeStateNotifier(this._cacheRepo, this._apiRepo, this._sseRepo, this._ref) : super(const AsyncValue.loading()) {
    _init();
    _startHeartbeat();
  }

  void _startHeartbeat() {
    _heartbeatTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      final isOnline = _ref.read(connectionStatusProvider);
      if (isOnline) {
        final currentSnapshot = state.value;
        if (currentSnapshot != null) {
          state = AsyncValue.data(
            currentSnapshot.copyWith(lastUpdated: DateTime.now()),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    super.dispose();
  }


  Future<void> _init() async {
    // 1. Instant-on capability: Always render cached Hive data instantly
    try {
      final cachedData = _cacheRepo.getCachedSnapshot();
      if (cachedData != null) {
        state = AsyncValue.data(cachedData);
      }
    } catch (e) {
      // Ignore cache errors
    }

    // 2. Fetch fresh snapshot
    try {
      final freshData = await _apiRepo.fetchSnapshot();
      await _cacheRepo.saveSnapshot(freshData);
      state = AsyncValue.data(freshData);
    } catch (e, st) {
      if (state.value == null) {
        state = AsyncValue.error(e, st);
      }
    }

    // 3. Connect to live stream
    _sseRepo.connectToLiveStream().listen((eventData) {
      final currentSnapshot = state.value;
      if (currentSnapshot != null) {
        // We received a price update event
        final String? code = eventData['code'];
        if (code != null) {
          final updatedCurrencies = currentSnapshot.currencies.map((currency) {
            if (currency.code == code) {
              final damascusMap = eventData['damascus'] as Map<String, dynamic>?;
              final directionStr = eventData['direction'] as String?;
              
              if (damascusMap != null) {
                return currency.copyWith(
                  damascus: CurrencyRate.fromJson(damascusMap),
                  direction: directionStr,
                );
              }
            }
            return currency;
          }).toList();
          
          state = AsyncValue.data(
            currentSnapshot.copyWith(currencies: updatedCurrencies),
          );
        }
      }
    }, onError: (e) {
      // Handle stream errors silently and maybe attempt reconnect
    });
  }
}

// Provider for old vs new currency toggle (divide by 100)
final newCurrencyModeProvider = StateProvider<bool>((ref) => false);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../../domain/models/snapshot.dart';
import '../../domain/models/currency.dart';
import '../../domain/models/crypto.dart';
import '../../data/api_repository.dart';
import '../../data/cache_repository.dart';
import '../../data/sse_repository.dart';
import '../../../../core/providers/connection_provider.dart';

final cacheRepositoryProvider = Provider((ref) => CacheRepository());
final apiRepositoryProvider = Provider((ref) => ApiRepository());
final sseRepositoryProvider = Provider((ref) => SseRepository());

final cryptoStateProvider = FutureProvider.autoDispose<List<CryptoCoin>>((ref) async {
  final api = ref.watch(apiRepositoryProvider);
  
  final timer = Timer(const Duration(seconds: 30), () {
    ref.invalidateSelf();
  });
  ref.onDispose(() {
    timer.cancel();
  });

  return api.fetchCryptoCoins();
});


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
  StreamSubscription? _sseSubscription;
  bool _isReconnectingSse = false;

  HomeStateNotifier(this._cacheRepo, this._apiRepo, this._sseRepo, this._ref) : super(const AsyncValue.loading()) {
    _init();
    _startHeartbeat();
    _listenToConnection();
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

  void _listenToConnection() {
    _ref.listen<bool>(connectionStatusProvider, (previous, next) {
      if (next && previous == false) {
        // Connection came back! Fetch fresh data and reconnect SSE
        _fetchFreshData();
        _connectSse();
      }
    });
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _sseSubscription?.cancel();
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
    await _fetchFreshData();

    // 3. Connect to live stream
    _connectSse();
  }

  Future<void> _fetchFreshData() async {
    try {
      final freshData = await _apiRepo.fetchSnapshot();
      await _cacheRepo.saveSnapshot(freshData);
      state = AsyncValue.data(freshData);
    } catch (e, st) {
      if (state.value == null) {
        state = AsyncValue.error(e, st);
      }
    }
  }

  void _connectSse() {
    _sseSubscription?.cancel();
    
    final isOnline = _ref.read(connectionStatusProvider);
    if (!isOnline) return;

    _sseSubscription = _sseRepo.connectToLiveStream().listen(
      (eventData) {
        final currentSnapshot = state.value;
        if (currentSnapshot != null) {
          // We received a price update event
          final String? code = eventData['code'];
          if (code != null) {
            final updatedCurrencies = currentSnapshot.currencies.map((currency) {
              if (currency.code == code) {
                final damascusMap = eventData['damascus'] as Map<String, dynamic>?;
                final hassakahMap = eventData['hassakah'] as Map<String, dynamic>?;
                final directionStr = eventData['direction'] as String?;
                
                if (damascusMap != null || hassakahMap != null) {
                  return currency.copyWith(
                    damascus: damascusMap != null ? CurrencyRate.fromJson(damascusMap) : currency.damascus,
                    hassakah: hassakahMap != null ? CurrencyRate.fromJson(hassakahMap) : currency.hassakah,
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
      },
      onError: (e) {
        _handleSseFailure();
      },
      onDone: () {
        _handleSseFailure();
      },
    );
  }

  void _handleSseFailure() {
    if (_isReconnectingSse) return;
    _isReconnectingSse = true;

    // Retry connecting after 5 seconds if we are still online
    Future.delayed(const Duration(seconds: 5), () {
      _isReconnectingSse = false;
      if (mounted) {
        _connectSse();
      }
    });
  }
}

// Provider for old vs new currency toggle (divide by 100)
final newCurrencyModeProvider = StateProvider<bool>((ref) => false);

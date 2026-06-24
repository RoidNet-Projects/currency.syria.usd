import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

final connectionStatusProvider = StateNotifierProvider<ConnectionStatusNotifier, bool>((ref) {
  return ConnectionStatusNotifier();
});

class ConnectionStatusNotifier extends StateNotifier<bool> {
  late StreamSubscription<List<ConnectivityResult>> _subscription;

  ConnectionStatusNotifier() : super(true) {
    _init();
  }

  void _init() async {
    try {
      final results = await Connectivity().checkConnectivity();
      state = results.any((result) => result != ConnectivityResult.none);
    } catch (_) {
      state = true; // default fallback
    }

    _subscription = Connectivity().onConnectivityChanged.listen((results) {
      state = results.any((result) => result != ConnectivityResult.none);
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

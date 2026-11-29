
import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

enum AppConnectivityStatus {
  checking,
  online,
  noNetwork,
  noInternet,
}

class ConnectivityService extends ChangeNotifier
    with WidgetsBindingObserver {
  ConnectivityService._();

  static final ConnectivityService instance =
  ConnectivityService._();

  final Connectivity _connectivity = Connectivity();

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _periodicTimer;

  AppConnectivityStatus _status =
      AppConnectivityStatus.checking;

  int _checkGeneration = 0;
  bool _initialized = false;

  AppConnectivityStatus get status => _status;

  bool get hasInternet =>
      _status == AppConnectivityStatus.online;

  bool get isOffline =>
      _status == AppConnectivityStatus.noNetwork ||
          _status == AppConnectivityStatus.noInternet;

  bool get hasNetwork =>
      _status != AppConnectivityStatus.noNetwork;

  void initialize() {
    if (_initialized) return;

    _initialized = true;

    WidgetsBinding.instance.addObserver(this);

    _subscription = _connectivity.onConnectivityChanged.listen(
      _handleConnectivityChange,
      onError: (Object error) {
        _setStatus(AppConnectivityStatus.noInternet);
      },
    );

    _startPeriodicChecks();

    // Start checking without delaying application startup.
    unawaited(refresh());
  }

  void _startPeriodicChecks() {
    _periodicTimer?.cancel();

    // Also catches situations where Wi-Fi remains connected
    // but the router loses its internet connection.
    _periodicTimer = Timer.periodic(
      const Duration(seconds: 20),
          (_) => unawaited(refresh()),
    );
  }

  void _handleConnectivityChange(
      List<ConnectivityResult> results,
      ) {
    final bool noConnection = results.isEmpty ||
        results.every(
              (result) => result == ConnectivityResult.none,
        );

    if (noConnection) {
      _checkGeneration++;
      _setStatus(AppConnectivityStatus.noNetwork);
      return;
    }

    final int generation = ++_checkGeneration;

    // Having Wi-Fi or mobile data does not guarantee
    // that the device can actually access the internet.
    unawaited(_checkInternet(generation));
  }

  Future<void> refresh() async {
    final int generation = ++_checkGeneration;

    try {
      final List<ConnectivityResult> results =
      await _connectivity
          .checkConnectivity()
          .timeout(const Duration(seconds: 4));

      if (generation != _checkGeneration) return;

      final bool noConnection = results.isEmpty ||
          results.every(
                (result) => result == ConnectivityResult.none,
          );

      if (noConnection) {
        _setStatus(AppConnectivityStatus.noNetwork);
        return;
      }

      await _checkInternet(generation);
    } catch (_) {
      if (generation == _checkGeneration) {
        _setStatus(AppConnectivityStatus.noInternet);
      }
    }
  }

  Future<void> _checkInternet(int generation) async {
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 4);

    try {
      final Uri uri = Uri.parse(
        'https://www.google.com/generate_204',
      );

      final HttpClientRequest request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 5));

      request.followRedirects = false;

      request.headers.set(
        HttpHeaders.cacheControlHeader,
        'no-cache',
      );

      final HttpClientResponse response = await request
          .close()
          .timeout(const Duration(seconds: 5));

      final bool internetAvailable =
          response.statusCode == HttpStatus.noContent;

      await response.drain<void>();

      if (generation != _checkGeneration) return;

      _setStatus(
        internetAvailable
            ? AppConnectivityStatus.online
            : AppConnectivityStatus.noInternet,
      );
    } catch (_) {
      if (generation == _checkGeneration) {
        _setStatus(AppConnectivityStatus.noInternet);
      }
    } finally {
      client.close(force: true);
    }
  }

  void _setStatus(AppConnectivityStatus newStatus) {
    if (_status == newStatus) return;

    _status = newStatus;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPeriodicChecks();
      unawaited(refresh());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _periodicTimer?.cancel();
      _periodicTimer = null;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _periodicTimer?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }
}

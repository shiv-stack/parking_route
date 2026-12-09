import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Monitors device GPS (location services) and internet connectivity status.
class DeviceStatusService {
  final Connectivity _connectivity;
  final Future<bool> Function()? _internetReachabilityChecker;

  DeviceStatusService({
    Connectivity? connectivity,
    this._internetReachabilityChecker,
  }) : _connectivity = connectivity ?? Connectivity();

  /// Checks whether device GPS / location services are currently enabled.
  Future<bool> isGpsEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return false;
    }
  }

  /// Real-time stream emitting `true` when GPS is enabled and `false` when disabled.
  Stream<bool> get gpsStatusStream {
    try {
      return Geolocator.getServiceStatusStream()
          .map((status) => status == ServiceStatus.enabled)
          .handleError((_) {});
    } catch (_) {
      return const Stream<bool>.empty();
    }
  }

  /// Opens the operating system's location settings page.
  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  /// Checks whether the device has an active network transport and internet access.
  Future<bool> hasInternetConnection() async {
    try {
      final results = await _connectivity.checkConnectivity();
      if (!_hasNetworkTransport(results)) {
        return false;
      }
      return await _verifyInternetReachability();
    } catch (_) {
      return false;
    }
  }

  /// Real-time stream emitting `true` when internet is available and `false` when offline.
  Stream<bool> get internetStatusStream {
    try {
      return _connectivity.onConnectivityChanged.asyncMap((results) async {
        if (!_hasNetworkTransport(results)) {
          return false;
        }
        return _verifyInternetReachability();
      }).handleError((_) {});
    } catch (_) {
      return const Stream<bool>.empty();
    }
  }

  bool _hasNetworkTransport(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<bool> _verifyInternetReachability() async {
    if (_internetReachabilityChecker != null) {
      return _internetReachabilityChecker();
    }
    if (kIsWeb) {
      return true;
    }
    try {
      final lookup = await InternetAddress.lookup('tile.openstreetmap.org')
          .timeout(const Duration(seconds: 3));
      return lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}

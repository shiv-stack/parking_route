import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:park_locator/data/services/device_status_service.dart';
import 'package:park_locator/presentation/blocs/device_status/device_status_state.dart';

/// Tracks device GPS and internet connectivity status in real time.
class DeviceStatusCubit extends Cubit<DeviceStatusState> {
  final DeviceStatusService _service;
  StreamSubscription<bool>? _gpsSubscription;
  StreamSubscription<bool>? _internetSubscription;
  bool _started = false;

  DeviceStatusCubit({DeviceStatusService? service})
      : _service = service ?? DeviceStatusService(),
        super(const DeviceStatusState());

  /// Starts listening to real-time GPS and internet streams and runs an initial check.
  Future<void> startMonitoring() async {
    if (_started) return;
    _started = true;

    _gpsSubscription = _service.gpsStatusStream.listen((enabled) {
      if (!isClosed) {
        emit(state.copyWith(isGpsEnabled: enabled));
      }
    });

    _internetSubscription = _service.internetStatusStream.listen((connected) {
      if (!isClosed) {
        emit(state.copyWith(isInternetConnected: connected));
      }
    });

    await refreshStatus();
  }

  /// Re-checks GPS and internet connectivity immediately.
  Future<void> refreshStatus() async {
    await Future.wait([
      _refreshGps(),
      _refreshInternet(),
    ]);
  }

  Future<void> _refreshGps() async {
    final enabled = await _service.isGpsEnabled();
    if (!isClosed) {
      emit(state.copyWith(isGpsEnabled: enabled));
    }
  }

  Future<void> _refreshInternet() async {
    final connected = await _service.hasInternetConnection();
    if (!isClosed) {
      emit(state.copyWith(isInternetConnected: connected));
    }
  }

  /// Opens the device location settings screen.
  Future<bool> openLocationSettings() => _service.openLocationSettings();

  @override
  Future<void> close() async {
    await _gpsSubscription?.cancel();
    await _internetSubscription?.cancel();
    return super.close();
  }
}

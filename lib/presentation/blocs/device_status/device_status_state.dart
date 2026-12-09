import 'package:equatable/equatable.dart';

class DeviceStatusState extends Equatable {
  /// Null until the initial GPS status check completes.
  final bool? isGpsEnabled;

  /// Null until the initial internet connectivity check completes.
  final bool? isInternetConnected;

  const DeviceStatusState({
    this.isGpsEnabled,
    this.isInternetConnected,
  });

  bool get isGpsDisabled => isGpsEnabled == false;
  bool get isInternetDisabled => isInternetConnected == false;

  DeviceStatusState copyWith({
    bool? isGpsEnabled,
    bool? isInternetConnected,
  }) {
    return DeviceStatusState(
      isGpsEnabled: isGpsEnabled ?? this.isGpsEnabled,
      isInternetConnected: isInternetConnected ?? this.isInternetConnected,
    );
  }

  @override
  List<Object?> get props => [isGpsEnabled, isInternetConnected];
}

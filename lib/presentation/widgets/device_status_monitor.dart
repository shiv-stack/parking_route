import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:park_locator/core/theme/app_theme.dart';
import 'package:park_locator/presentation/blocs/device_status/device_status_cubit.dart';
import 'package:park_locator/presentation/blocs/device_status/device_status_state.dart';
import 'package:park_locator/presentation/blocs/parking/parking_bloc.dart';
import 'package:park_locator/presentation/blocs/parking/parking_event.dart';
import 'package:park_locator/presentation/blocs/parking/parking_state.dart';

/// Listens to [DeviceStatusCubit] and app lifecycle changes to immediately
/// notify the user via Alert Dialogs or Snackbars when GPS or internet is disabled.
class DeviceStatusMonitor extends StatefulWidget {
  final Widget child;

  const DeviceStatusMonitor({
    super.key,
    required this.child,
  });

  /// Shows the GPS disabled dialog immediately if GPS is currently disabled.
  static void checkAndPromptGps(BuildContext context) {
    final state = context.findAncestorStateOfType<_DeviceStatusMonitorState>();
    state?._showGpsDisabledDialog();
  }

  /// Shows the offline snackbar immediately if internet is currently disabled.
  static void checkAndPromptInternet(BuildContext context) {
    final state = context.findAncestorStateOfType<_DeviceStatusMonitorState>();
    state?._showInternetDisabledSnackBar();
  }

  @override
  State<DeviceStatusMonitor> createState() => _DeviceStatusMonitorState();
}

class _DeviceStatusMonitorState extends State<DeviceStatusMonitor>
    with WidgetsBindingObserver {
  Route<dynamic>? _gpsDialogRoute;
  bool _isGpsDialogShowing = false;
  bool _wasGpsDisabled = false;
  bool _wasInternetDisabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DeviceStatusCubit>().startMonitoring();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<DeviceStatusCubit>().refreshStatus();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _dismissGpsDialogIfOpen() {
    final route = _gpsDialogRoute;
    _gpsDialogRoute = null;
    _isGpsDialogShowing = false;
    if (route != null && route.isActive && mounted) {
      Navigator.of(context, rootNavigator: true).removeRoute(route);
    }
  }

  Future<void> _showGpsDisabledDialog() async {
    if (!mounted || _isGpsDialogShowing || (_gpsDialogRoute?.isActive ?? false)) {
      return;
    }
    _isGpsDialogShowing = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        _gpsDialogRoute = ModalRoute.of(dialogContext);
        return AlertDialog(
          backgroundColor: AppTheme.surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.errorRed.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.gps_off_rounded,
              color: AppTheme.errorRed,
              size: 28,
            ),
          ),
          title: const Text(
            'GPS is Disabled',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              fontSize: 20,
            ),
          ),
          content: const Text(
            'Location services (GPS) are turned off. Please enable GPS to locate your parking spot and navigate back to your car.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                if (mounted &&
                    context.read<DeviceStatusCubit>().state.isGpsDisabled) {
                  _showSnackBar(
                    icon: Icons.location_off_rounded,
                    message: 'GPS is off. Location features are unavailable.',
                    backgroundColor: AppTheme.errorRed,
                    duration: const Duration(seconds: 4),
                  );
                }
              },
              child: const Text(
                'Dismiss',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () =>
                  context.read<DeviceStatusCubit>().openLocationSettings(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.settings_rounded, size: 18),
              label: const Text(
                'Open Settings',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        );
      },
    ).whenComplete(() {
      _gpsDialogRoute = null;
      _isGpsDialogShowing = false;
    });
  }

  void _showInternetDisabledSnackBar() {
    if (!mounted) return;
    _showSnackBar(
      icon: Icons.wifi_off_rounded,
      message:
          'No internet connection. Map tiles and address lookup require internet.',
      backgroundColor: AppTheme.errorRed,
      duration: const Duration(seconds: 6),
      actionLabel: 'Retry',
      onAction: () async {
        final cubit = context.read<DeviceStatusCubit>();
        await cubit.refreshStatus();
        if (mounted && cubit.state.isInternetDisabled) {
          _showInternetDisabledSnackBar();
        }
      },
    );
  }

  void _showSnackBar({
    required IconData icon,
    required String message,
    required Color backgroundColor,
    required Duration duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: backgroundColor,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          duration: duration,
          showCloseIcon: actionLabel == null,
          closeIconColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          action: actionLabel != null && onAction != null
              ? SnackBarAction(
                  label: actionLabel,
                  textColor: Colors.white,
                  onPressed: onAction,
                )
              : null,
        ),
      );
  }

  void _recoverLocationIfNeeded() {
    final parkingBloc = context.read<ParkingBloc>();
    switch (parkingBloc.state.status) {
      case ParkingStatus.error:
        parkingBloc.add(const ParkingInitialized());
      case ParkingStatus.idle:
        parkingBloc.add(const LocationRefreshed());
      case ParkingStatus.navigating:
        parkingBloc.add(const NavigationStarted());
      case ParkingStatus.initial:
      case ParkingStatus.locating:
      case ParkingStatus.saving:
      case ParkingStatus.details:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<DeviceStatusCubit, DeviceStatusState>(
          listenWhen: (previous, current) =>
              previous.isGpsEnabled != current.isGpsEnabled,
          listener: (context, state) {
            if (state.isGpsDisabled) {
              _wasGpsDisabled = true;
              _showGpsDisabledDialog();
            } else if (state.isGpsEnabled == true && _wasGpsDisabled) {
              _wasGpsDisabled = false;
              _dismissGpsDialogIfOpen();
              _showSnackBar(
                icon: Icons.gps_fixed_rounded,
                message: 'GPS enabled. Updating your location.',
                backgroundColor: AppTheme.successGreen,
                duration: const Duration(seconds: 3),
              );
              _recoverLocationIfNeeded();
            }
          },
        ),
        BlocListener<DeviceStatusCubit, DeviceStatusState>(
          listenWhen: (previous, current) =>
              previous.isInternetConnected != current.isInternetConnected,
          listener: (context, state) {
            if (state.isInternetDisabled) {
              _wasInternetDisabled = true;
              _showInternetDisabledSnackBar();
            } else if (state.isInternetConnected == true &&
                _wasInternetDisabled) {
              _wasInternetDisabled = false;
              _showSnackBar(
                icon: Icons.wifi_rounded,
                message: 'Internet connection restored.',
                backgroundColor: AppTheme.successGreen,
                duration: const Duration(seconds: 3),
              );
            }
          },
        ),
      ],
      child: widget.child,
    );
  }
}

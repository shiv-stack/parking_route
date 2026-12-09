import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:park_locator/data/models/parking_spot.dart';
import 'package:park_locator/data/repositories/parking_repository.dart';
import 'package:park_locator/data/services/device_status_service.dart';
import 'package:park_locator/main.dart';
import 'package:park_locator/presentation/blocs/device_status/device_status_cubit.dart';
import 'package:park_locator/presentation/blocs/parking/parking_bloc.dart';
import 'package:park_locator/presentation/widgets/device_status_monitor.dart';

class _FakeDeviceStatusService extends DeviceStatusService {
  bool gpsEnabled;
  bool internetConnected;
  bool openedSettings = false;

  final _gpsController = StreamController<bool>.broadcast();
  final _internetController = StreamController<bool>.broadcast();

  _FakeDeviceStatusService({
    this.gpsEnabled = true,
    this.internetConnected = true,
  });

  @override
  Future<bool> isGpsEnabled() async => gpsEnabled;

  @override
  Future<bool> hasInternetConnection() async => internetConnected;

  @override
  Stream<bool> get gpsStatusStream => _gpsController.stream;

  @override
  Stream<bool> get internetStatusStream => _internetController.stream;

  @override
  Future<bool> openLocationSettings() async {
    openedSettings = true;
    return true;
  }

  void emitGps(bool enabled) {
    gpsEnabled = enabled;
    _gpsController.add(enabled);
  }

  void emitInternet(bool connected) {
    internetConnected = connected;
    _internetController.add(connected);
  }

  Future<void> dispose() async {
    await _gpsController.close();
    await _internetController.close();
  }
}

class _FakeParkingRepository implements ParkingRepository {
  @override
  Future<ParkingSpot?> loadSavedParking() async => null;

  @override
  Future<Position> getCurrentPosition() async {
    throw Exception('Location services are disabled.');
  }

  @override
  Future<String?> capturePhoto() async => null;

  @override
  Future<void> clearParking() async {}

  @override
  double distanceBetween(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) =>
      0;

  @override
  Future<Map<String, String>> getAddress(double lat, double lng) async => {
        'address': 'Unknown Location',
        'city': '',
      };

  @override
  Stream<Position> getPositionStream() => const Stream<Position>.empty();

  @override
  Future<String?> pickFromGallery() async => null;

  @override
  Future<ParkingSpot> saveParking({
    required double latitude,
    required double longitude,
    String? photoPath,
  }) {
    throw UnimplementedError();
  }
}

void main() {
  testWidgets('ParkLocatorApp renders SplashScreen and HomeScreen cleanly',
      (WidgetTester tester) async {
    final fakeStatusService = _FakeDeviceStatusService();
    final fakeRepo = _FakeParkingRepository();

    await tester.pumpWidget(
      ParkLocatorApp(
        parkingRepository: fakeRepo,
        deviceStatusService: fakeStatusService,
      ),
    );
    await tester.pump();

    expect(find.text('Park'), findsOneWidget);
    expect(find.text('Route'), findsOneWidget);

    // Advance past the 2200ms splash timer and transition.
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();

    expect(find.text('Try Again'), findsOneWidget);

    await fakeStatusService.dispose();
  });

  testWidgets(
      'Shows AlertDialog immediately when GPS is disabled and dismisses on restore',
      (WidgetTester tester) async {
    final fakeStatusService = _FakeDeviceStatusService(
      gpsEnabled: false,
      internetConnected: true,
    );
    final fakeRepo = _FakeParkingRepository();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ParkingBloc(repository: fakeRepo)),
          BlocProvider(
              create: (_) => DeviceStatusCubit(service: fakeStatusService)),
        ],
        child: const MaterialApp(
          home: DeviceStatusMonitor(
            child: Scaffold(body: SizedBox.shrink()),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('GPS is Disabled'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);

    await tester.tap(find.text('Open Settings'));
    expect(fakeStatusService.openedSettings, isTrue);

    fakeStatusService.emitGps(true);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('GPS is Disabled'), findsNothing);
    expect(find.text('GPS enabled. Updating your location.'), findsOneWidget);

    await fakeStatusService.dispose();
  });

  testWidgets(
      'Shows Snackbar immediately when Internet is disabled and restored',
      (WidgetTester tester) async {
    final fakeStatusService = _FakeDeviceStatusService(
      gpsEnabled: true,
      internetConnected: true,
    );
    final fakeRepo = _FakeParkingRepository();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ParkingBloc(repository: fakeRepo)),
          BlocProvider(
              create: (_) => DeviceStatusCubit(service: fakeStatusService)),
        ],
        child: const MaterialApp(
          home: DeviceStatusMonitor(
            child: Scaffold(body: SizedBox.shrink()),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.text(
          'No internet connection. Map tiles and address lookup require internet.'),
      findsNothing,
    );

    fakeStatusService.emitInternet(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text(
          'No internet connection. Map tiles and address lookup require internet.'),
      findsOneWidget,
    );

    fakeStatusService.emitInternet(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Internet connection restored.'), findsOneWidget);

    await fakeStatusService.dispose();
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:park_locator/data/models/parking_spot.dart';
import 'package:park_locator/data/repositories/parking_repository.dart';
import 'package:park_locator/presentation/blocs/parking/parking_bloc.dart';
import 'package:park_locator/presentation/blocs/parking/parking_event.dart';
import 'package:park_locator/presentation/blocs/parking/parking_state.dart';

class _StubParkingRepository implements ParkingRepository {
  String? photoToReturn;
  bool saveParkingCalled = false;

  @override
  Future<ParkingSpot?> loadSavedParking() async => null;

  @override
  Future<Position> getCurrentPosition() async => Position(
        longitude: 77.2090,
        latitude: 28.6139,
        timestamp: DateTime(2026),
        accuracy: 5,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );

  @override
  Future<String?> capturePhoto() async => photoToReturn;

  @override
  Future<ParkingSpot> saveParking({
    required double latitude,
    required double longitude,
    String? photoPath,
  }) async {
    saveParkingCalled = true;
    return ParkingSpot(
      id: 'test-id',
      latitude: latitude,
      longitude: longitude,
      address: '123 Test St',
      city: 'Test City',
      savedAt: DateTime(2026),
      photoPath: photoPath,
      isActive: true,
    );
  }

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
        'address': '123 Test St',
        'city': 'Test City',
      };

  @override
  Stream<Position> getPositionStream() => const Stream<Position>.empty();

  @override
  Future<String?> pickFromGallery() async => null;
}

void main() {
  group('ParkingBloc ParkingSaved', () {
    test('halts saving and returns to idle when camera is cancelled', () async {
      final repo = _StubParkingRepository()..photoToReturn = null;
      final bloc = ParkingBloc(repository: repo);
      addTearDown(bloc.close);

      bloc.add(const ParkingInitialized());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<ParkingState>().having((s) => s.status, 'status', ParkingStatus.idle),
        ),
      );

      bloc.add(const ParkingSaved());
      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<ParkingState>()
              .having((s) => s.status, 'status', ParkingStatus.saving),
          isA<ParkingState>()
              .having((s) => s.status, 'status', ParkingStatus.idle)
              .having((s) => s.savedSpot, 'savedSpot', isNull),
        ]),
      );

      expect(repo.saveParkingCalled, isFalse);
    });

    test('saves parking spot when photo is captured', () async {
      final repo = _StubParkingRepository()
        ..photoToReturn = '/tmp/captured.jpg';
      final bloc = ParkingBloc(repository: repo);
      addTearDown(bloc.close);

      bloc.add(const ParkingInitialized());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<ParkingState>().having((s) => s.status, 'status', ParkingStatus.idle),
        ),
      );

      bloc.add(const ParkingSaved());
      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<ParkingState>()
              .having((s) => s.status, 'status', ParkingStatus.saving),
          isA<ParkingState>()
              .having((s) => s.status, 'status', ParkingStatus.details)
              .having(
                  (s) => s.capturedPhotoPath, 'capturedPhotoPath', '/tmp/captured.jpg')
              .having((s) => s.savedSpot, 'savedSpot', isNotNull),
        ]),
      );

      expect(repo.saveParkingCalled, isTrue);
    });
  });
}

import 'package:e_presensimobile/features/attendance/data/attendance_capture_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

class _FakeGeolocator extends GeolocatorPlatform {
  final bool isMocked;

  _FakeGeolocator({required this.isMocked});

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => Position(
    latitude: 1.5,
    longitude: 101.4,
    timestamp: DateTime(2026, 12, 19),
    accuracy: 8,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
    isMocked: isMocked,
  );
}

void main() {
  late GeolocatorPlatform original;

  setUp(() => original = GeolocatorPlatform.instance);
  tearDown(() => GeolocatorPlatform.instance = original);

  test('a genuine position is returned', () async {
    GeolocatorPlatform.instance = _FakeGeolocator(isMocked: false);
    final location = await DeviceAttendanceCaptureService()
        .getCurrentLocation();
    expect(location.latitude, 1.5);
    expect(location.longitude, 101.4);
    expect(location.accuracyMeters, 8);
  });

  test('a mocked position is refused', () async {
    GeolocatorPlatform.instance = _FakeGeolocator(isMocked: true);
    await expectLater(
      DeviceAttendanceCaptureService().getCurrentLocation(),
      throwsA(
        isA<AttendanceCaptureException>()
            .having(
              (e) => e.kind,
              'kind',
              AttendanceCaptureErrorKind.mockedLocation,
            )
            .having((e) => e.settingsTarget, 'settingsTarget', isNull),
      ),
    );
  });
}

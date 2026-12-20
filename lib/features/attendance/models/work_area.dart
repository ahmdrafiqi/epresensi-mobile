import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:geolocator/geolocator.dart';

/// Where attendance is allowed. The server applies the same rule when the
/// attendance is sent; here it only avoids a useless photo.
class WorkArea {
  final List<WorkLocation> locations;

  /// On an official trip: accepted anywhere, marked when outside.
  final bool isExempt;

  const WorkArea({required this.locations, this.isExempt = false});

  /// Null when the server sent none (older backend) or no location is usable.
  static WorkArea? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final items = json['locations'];
    final locations = [
      if (items is List)
        for (final item in items)
          if (item case {
            'latitude': final num latitude,
            'longitude': final num longitude,
            'radius_meters': final num radius,
          })
            WorkLocation(
              latitude: latitude.toDouble(),
              longitude: longitude.toDouble(),
              radiusMeters: radius.toDouble(),
            ),
    ];
    if (locations.isEmpty) return null;
    return WorkArea(locations: locations, isExempt: json['exempt'] == true);
  }

  /// Position relative to the closest work location.
  WorkAreaPosition locate(AttendanceLocation position) => locations
      .map(
        (location) => WorkAreaPosition(
          distanceMeters: Geolocator.distanceBetween(
            location.latitude,
            location.longitude,
            position.latitude,
            position.longitude,
          ),
          radiusMeters: location.radiusMeters,
        ),
      )
      .reduce((a, b) => a._overshoot <= b._overshoot ? a : b);
}

class WorkLocation {
  final double latitude;
  final double longitude;
  final double radiusMeters;

  const WorkLocation({
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
  });
}

class WorkAreaPosition {
  final double distanceMeters;
  final double radiusMeters;

  const WorkAreaPosition({
    required this.distanceMeters,
    required this.radiusMeters,
  });

  double get _overshoot => distanceMeters - radiusMeters;

  bool get isOutside => _overshoot > 0;

  /// "120 m" or "5,7 km".
  String get distanceLabel => distanceMeters < 1000
      ? '${distanceMeters.ceil()} m'
      : '${(distanceMeters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}

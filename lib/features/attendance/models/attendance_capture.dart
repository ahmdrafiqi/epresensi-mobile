class AttendanceLocation {
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime recordedAt;

  const AttendanceLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.recordedAt,
  });
}

class AttendanceEvidence {
  final String photoPath;
  final AttendanceLocation location;
  final DateTime photoTakenAt;

  const AttendanceEvidence({
    required this.photoPath,
    required this.location,
    required this.photoTakenAt,
  });
}

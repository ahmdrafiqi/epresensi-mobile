class AttendancePreviewData {
  final String officeName;
  final String siteName;
  final String geofenceRadius;

  const AttendancePreviewData({
    required this.officeName,
    required this.siteName,
    required this.geofenceRadius,
  });

  static const sample = AttendancePreviewData(
    officeName: 'PT Pertamina Patra Niaga',
    siteName: 'Fuel Terminal Sei Siak',
    geofenceRadius: 'Radius 50 meter',
  );
}

import 'package:e_presensimobile/features/attendance/models/work_area.dart';

/// Today's attendance as recorded by the server. Times are local.
class AttendanceToday {
  final DateTime? checkIn;
  final DateTime? checkOut;

  /// Null when attendance is not limited to a place.
  final WorkArea? workArea;

  const AttendanceToday({this.checkIn, this.checkOut, this.workArea});
}

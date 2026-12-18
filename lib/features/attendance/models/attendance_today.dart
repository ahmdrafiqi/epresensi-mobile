/// Today's attendance as recorded by the server. Times are local.
class AttendanceToday {
  final DateTime? checkIn;
  final DateTime? checkOut;

  const AttendanceToday({this.checkIn, this.checkOut});
}

/// Declarative route paths for StampGo screens S01–S06 (`RF-002`).
class AppRoutes {
  const AppRoutes._();

  static const String auth = '/auth';
  static const String events = '/events';
  static const String eventManage = '/events/manage';
  static const String eventDetailPattern = '/events/:eventId';
  static const String tickets = '/tickets';
  static const String checkinPattern = '/events/:eventId/checkin';

  static String eventDetail(String eventId) => '/events/$eventId';
  static String checkin(String eventId) => '/events/$eventId/checkin';
}

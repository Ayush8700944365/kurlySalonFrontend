class AppConstants {
  AppConstants._();

  static const Duration connectTimeout = Duration(seconds: 12);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 15);

  /// Live queue polling interval kept well under backend's 180 req/min API cap.
  static const Duration queuePollingInterval = Duration(seconds: 12);
  static const Duration notificationPollingInterval = Duration(seconds: 30);

  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;
}

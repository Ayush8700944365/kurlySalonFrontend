class ApiEndpoints {
  ApiEndpoints._();

  // Health & Observability
  static const String health = '/api/health';
  static const String actuatorHealth = '/actuator/health';
  static const String actuatorMetrics = '/actuator/metrics';
  static String actuatorMetricByName(String name) => '/actuator/metrics/$name';

  // Auth & Self-Service
  static const String register = '/api/auth/register';
  static const String registerSalonOwner = '/api/auth/register/salon-owner';
  static const String login = '/api/auth/login';
  static const String refresh = '/api/auth/refresh';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String resetPassword = '/api/auth/reset-password';
  static const String logout = '/api/auth/logout';
  static const String me = '/api/auth/me';
  static const String changePassword = '/api/auth/change-password';

  // Public Discovery
  static const String publicSalons = '/api/public/salons';
  static const String publicSalonsSearch = '/api/public/salons/search';
  static String publicSalonBranches(String salonId) =>
      '/api/public/salons/$salonId/branches';
  static String publicBranchServices(String branchId) =>
      '/api/public/branches/$branchId/services';
  static String publicBranchBarbers(String branchId) =>
      '/api/public/branches/$branchId/barbers';
  static String publicBranchSlots(String branchId) =>
      '/api/public/branches/$branchId/slots';
  static String publicBranchQueue(String branchId) =>
      '/api/public/branches/$branchId/queue';
  static String publicSalonReviews(String salonId) =>
      '/api/public/salons/$salonId/reviews';
  static String publicBranchReviews(String branchId) =>
      '/api/public/branches/$branchId/reviews';

  // Customer Profile
  static const String customerProfile = '/api/customers/profile';

  // Customer Bookings
  static const String bookings = '/api/bookings';
  static const String myBookings = '/api/bookings/my-bookings';
  static const String myBookingsPaged = '/api/bookings/my-bookings/paged';
  static String myBookingById(String bookingId) =>
      '/api/bookings/my-bookings/$bookingId';
  static String myBookingQueue(String bookingId) =>
      '/api/bookings/my-bookings/$bookingId/queue';
  static String myBookingsByStatus(String status) =>
      '/api/bookings/my-bookings/status/$status';
  static String rescheduleBooking(String bookingId) =>
      '/api/bookings/$bookingId/reschedule';
  static String checkInBooking(String bookingId) =>
      '/api/bookings/$bookingId/check-in';
  static String cancelBooking(String bookingId) =>
      '/api/bookings/$bookingId/cancel';

  // Customer Payments & Reviews
  static const String payments = '/api/payments';
  static String confirmPayment(String paymentId) =>
      '/api/payments/$paymentId/confirm';
  static const String myPayments = '/api/payments/my';
  static String paymentByBooking(String bookingId) =>
      '/api/payments/booking/$bookingId';
  static const String reviews = '/api/reviews';
  static const String myReviews = '/api/reviews/my';

  // Shared Notifications
  static const String notifications = '/api/notifications';
  static const String notificationsPaged = '/api/notifications/paged';
  static const String notificationsUnreadCount =
      '/api/notifications/unread-count';
  static String notificationMarkRead(String id) =>
      '/api/notifications/$id/read';
  static const String notificationsReadAll = '/api/notifications/read-all';

  // Owner: Salons
  static const String salons = '/api/salons';
  static const String mySalons = '/api/salons/my';
  static String salonById(String salonId) => '/api/salons/$salonId';
  static String salonLiveStatus(String salonId) =>
      '/api/salons/$salonId/live-status';

  // Owner: Branches
  static String createBranch(String salonId) => '/api/branches/salon/$salonId';
  static String branchesBySalon(String salonId) =>
      '/api/branches/salon/$salonId';
  static const String ownerBranches = '/api/branches/owner';
  static String branchById(String branchId) => '/api/branches/$branchId';
  static String branchStatus(String branchId) =>
      '/api/branches/$branchId/status';
  static String branchLiveStatus(String branchId) =>
      '/api/branches/$branchId/live-status';

  // Owner: Master Catalog & Branch Service Offerings
  static String salonServices(String salonId) => '/api/services/salon/$salonId';
  static String serviceById(String serviceId) => '/api/services/$serviceId';
  static String serviceStatus(String serviceId) =>
      '/api/services/$serviceId/status';
  static String assignServiceToBranch(String branchId, String serviceId) =>
      '/api/branch-services/$branchId/$serviceId';
  static String branchServices(String branchId) => '/api/branch-services/$branchId';
  static String branchServiceById(String offeringId) =>
      '/api/branch-services/$offeringId';
  static String branchServiceAvailability(String offeringId) =>
      '/api/branch-services/$offeringId/availability';

  // Owner: Barbers, Assignments & Schedules
  static String barbersBySalon(String salonId) => '/api/barbers/salon/$salonId';
  static String barberStatus(String barberProfileId) =>
      '/api/barbers/$barberProfileId/status';
  static String barberById(String barberProfileId) =>
      '/api/barbers/$barberProfileId';
  static String assignBarberToBranch(
    String barberProfileId,
    String branchId,
  ) =>
      '/api/barber-assignments/barber/$barberProfileId/branch/$branchId';
  static String branchBarberAssignments(String branchId) =>
      '/api/barber-assignments/branch/$branchId';
  static String barberAssignmentStatus(String assignmentId) =>
      '/api/barber-assignments/$assignmentId/status';
  static String barberAvailabilityForBranch(
    String barberProfileId,
    String branchId,
  ) =>
      '/api/barber-availability/barber/$barberProfileId/branch/$branchId';
  static String barberAvailabilityByBarber(String barberProfileId) =>
      '/api/barber-availability/barber/$barberProfileId';
  static String barberAvailabilityByBranch(String branchId) =>
      '/api/barber-availability/branch/$branchId';

  // Owner: Bookings, Walk-in Desk, Payments & Analytics
  static String ownerWalkIn(String branchId) =>
      '/api/bookings/owner/branches/$branchId/walk-in';
  static String ownerBranchPendingBookings(String branchId) =>
      '/api/bookings/owner/branches/$branchId/pending';
  static String ownerBranchBookings(String branchId) =>
      '/api/bookings/owner/branches/$branchId';
  static String ownerBranchBookingsPaged(String branchId) =>
      '/api/bookings/owner/branches/$branchId/paged';
  static String ownerApproveBooking(String branchId, String bookingId) =>
      '/api/bookings/owner/branches/$branchId/bookings/$bookingId/approve';
  static String ownerRejectBooking(String branchId, String bookingId) =>
      '/api/bookings/owner/branches/$branchId/bookings/$bookingId/reject';
  static String ownerStartBooking(String branchId, String bookingId) =>
      '/api/bookings/owner/branches/$branchId/bookings/$bookingId/start';
  static String ownerCompleteBooking(String branchId, String bookingId) =>
      '/api/bookings/owner/branches/$branchId/bookings/$bookingId/complete';
  static String ownerNoShowBooking(String branchId, String bookingId) =>
      '/api/bookings/owner/branches/$branchId/bookings/$bookingId/no-show';
  static String ownerBranchPayments(String branchId) =>
      '/api/payments/owner/branches/$branchId';
  static String ownerCollectPayment(String branchId, String bookingId) =>
      '/api/payments/owner/branches/$branchId/bookings/$bookingId/collect';
  static String ownerRefundPayment(String branchId, String bookingId) =>
      '/api/payments/owner/branches/$branchId/bookings/$bookingId/refund';
  static const String ownerAnalyticsSummary = '/api/analytics/owner/summary';
  static String ownerBranchAnalytics(String branchId) =>
      '/api/analytics/owner/branches/$branchId';

  // Barber Module
  static const String barberMe = '/api/barbers/me';
  static String barberCheckIn(String branchId) =>
      '/api/barber-live-status/check-in/$branchId';
  static String barberLiveStatusUpdate(String branchId) =>
      '/api/barber-live-status/status/$branchId';
  static String barberCheckOut(String branchId) =>
      '/api/barber-live-status/check-out/$branchId';
  static const String barberMyBookings = '/api/bookings/barber/my-bookings';
  static const String barberMyBookingsPaged =
      '/api/bookings/barber/my-bookings/paged';
  static String barberMyBookingsByStatus(String status) =>
      '/api/bookings/barber/my-bookings/status/$status';
  static String barberStartBooking(String bookingId) =>
      '/api/bookings/barber/$bookingId/start';
  static String barberCompleteBooking(String bookingId) =>
      '/api/bookings/barber/$bookingId/complete';
  static String barberNoShowBooking(String bookingId) =>
      '/api/bookings/barber/$bookingId/no-show';

  // Admin Module
  static const String adminSalons = '/api/admin/salons';
  static const String adminSalonsPaged = '/api/admin/salons/paged';
  static String adminUpdateSalonStatus(String salonId) =>
      '/api/admin/salons/$salonId/status';
  static const String adminPlatformAnalytics =
      '/api/analytics/admin/platform';
  static const String adminUsers = '/api/users';
  static const String adminUsersPaged = '/api/users/paged';
  static String adminUserById(String id) => '/api/users/$id';
  static String adminWalletAdjust(String customerId) =>
      '/api/wallet/admin/$customerId/adjust';
  static String adminCoinsAdjust(String customerId) =>
      '/api/coins/admin/$customerId/adjust';
  static const String adminCoinsExpire = '/api/coins/admin/expire';

  // Section 13: QR Check-In Service Sessions
  static String barberSessionQr(String bookingId) =>
      '/api/service-sessions/barber/bookings/$bookingId/qr';
  static String barberSessionQrStatus(String sessionId) =>
      '/api/service-sessions/barber/$sessionId/qr-status';
  static String barberSessionRegenerateQr(String sessionId) =>
      '/api/service-sessions/barber/$sessionId/regenerate-qr';
  static const String barberActiveSessions =
      '/api/service-sessions/barber/active';
  static String barberSessionProgress(String sessionId) =>
      '/api/service-sessions/barber/$sessionId/progress';
  static String barberSessionComplete(String sessionId) =>
      '/api/service-sessions/barber/$sessionId/complete';
  static const String customerScanQr = '/api/service-sessions/customer/scan';
  static const String customerVerifyQr =
      '/api/service-sessions/customer/verify-qr';
  static String customerActivateSession(String sessionId) =>
      '/api/service-sessions/customer/$sessionId/activate';
  static const String customerActiveSessions =
      '/api/service-sessions/customer/active';
  static String customerSessionById(String sessionId) =>
      '/api/service-sessions/customer/$sessionId';

  // Section 14 & 15: Customer Wallet & KurlySaloon Coins
  static const String walletCreate = '/api/wallet/create';
  static const String wallet = '/api/wallet';
  static const String walletTransactions = '/api/wallet/transactions';
  static const String walletTopupInitiate = '/api/wallet/topup/initiate';
  static const String walletTopupVerify = '/api/wallet/topup/verify';
  static const String coinsBalance = '/api/coins/balance';
  static const String coinsTransactions = '/api/coins/transactions';

  // Section 16: Global & Salon Offers Engine
  static const String offersActive = '/api/offers/active';
  static const String offersGlobal = '/api/offers/global';
  static String offersSalon(String salonId) => '/api/offers/salon/$salonId';
  static const String offersValidate = '/api/offers/validate';
  static const String offersCalculate = '/api/offers/calculate';
  static const String offersApply = '/api/offers/apply';
  static const String offersOwner = '/api/offers/owner';
  static String offersOwnerBySalon(String salonId) =>
      '/api/offers/owner/salons/$salonId';
  static String offersOwnerById(String offerId) =>
      '/api/offers/owner/$offerId';
  static String offersOwnerActivate(String offerId) =>
      '/api/offers/owner/$offerId/activate';
  static String offersOwnerDeactivate(String offerId) =>
      '/api/offers/owner/$offerId/deactivate';
  static String offersOwnerUsages(String offerId) =>
      '/api/offers/owner/$offerId/usages';
  static String offersOwnerPerformance(String offerId) =>
      '/api/offers/owner/$offerId/performance';
  static const String offersAdmin = '/api/offers/admin';
  static String offersAdminById(String offerId) =>
      '/api/offers/admin/$offerId';
  static String offersAdminActivate(String offerId) =>
      '/api/offers/admin/$offerId/activate';
  static String offersAdminDeactivate(String offerId) =>
      '/api/offers/admin/$offerId/deactivate';
  static String offersAdminUsages(String offerId) =>
      '/api/offers/admin/$offerId/usages';
  static String offersAdminPerformance(String offerId) =>
      '/api/offers/admin/$offerId/performance';

  // Section 17: Geolocation Discovery, Travel ETA & Smart Queue
  static const String publicSalonsNearby = '/api/public/salons/nearby';
  static const String locationEta = '/api/location/eta';
  static const String locationSnapshot = '/api/location/snapshot';
  static String smartQueueBooking(String bookingId) =>
      '/api/queue/bookings/$bookingId';
  static String smartQueueBarber(String branchId, String barberProfileId) =>
      '/api/queue/branches/$branchId/barbers/$barberProfileId';
  static String smartQueueBranch(String branchId) =>
      '/api/queue/branches/$branchId';
  static const String smartQueueBarberMy = '/api/queue/barbers/my-queue';
  static String smartQueueRecalculate(String branchId, String barberProfileId) =>
      '/api/queue/branches/$branchId/barbers/$barberProfileId/recalculate';

  // Section 18: Notification Preferences, FCM & Delivery Logs
  static const String notificationPreferences =
      '/api/notifications/preferences';
  static const String notificationDeviceToken =
      '/api/notifications/device-token';
  static const String notificationDeliveryLogs =
      '/api/notifications/delivery-logs';
  static String notificationScheduledBooking(String bookingId) =>
      '/api/notifications/scheduled/booking/$bookingId';

  // Section 19: Centralized Checkout & Coordinated Refunds
  static const String checkoutCalculate = '/api/checkout/calculate';
  static const String checkoutConfirm = '/api/checkout/confirm';
  static String checkoutRefundOwner(String branchId, String bookingId) =>
      '/api/checkout/refund/owner/branches/$branchId/bookings/$bookingId';
  static String checkoutRefundAdmin(String bookingId) =>
      '/api/checkout/refund/admin/bookings/$bookingId';
}

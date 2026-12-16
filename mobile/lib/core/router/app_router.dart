import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/s01_auth_screen.dart';
import '../../features/checkin/presentation/s06_checkin_scanner_screen.dart';
import '../../features/events/presentation/s02_events_screen.dart';
import '../../features/events/presentation/s03_manage_event_screen.dart';
import '../../features/events/presentation/s04_event_detail_screen.dart';
import '../../features/tickets/presentation/s05_my_tickets_screen.dart';
import '../config/app_config.dart';
import '../connectivity/connectivity_probe.dart';
import 'app_routes.dart';

/// Builds the [GoRouter] connecting S01–S06 without dead-end routes.
GoRouter buildAppRouter({
  required AppConfig config,
  bool initialAuthenticated = false,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: initialAuthenticated ? AppRoutes.events : AppRoutes.auth,
    routes: [
      GoRoute(
        path: AppRoutes.auth,
        name: 's01-auth',
        builder: (context, state) => S01AuthScreen(
          config: config,
          probe: ConnectivityProbe(config: config),
        ),
      ),
      GoRoute(
        path: AppRoutes.events,
        name: 's02-events',
        builder: (context, state) => S02EventsScreen(config: config),
      ),
      GoRoute(
        path: AppRoutes.eventManage,
        name: 's03-manage-event',
        builder: (context, state) => S03ManageEventScreen(
          config: config,
          eventId: state.uri.queryParameters['eventId'],
          probe: ConnectivityProbe(config: config),
        ),
      ),
      GoRoute(
        path: AppRoutes.eventDetailPattern,
        name: 's04-event-detail',
        builder: (context, state) => S04EventDetailScreen(
          config: config,
          eventId: state.pathParameters['eventId'] ?? 'demo-event',
        ),
      ),
      GoRoute(
        path: AppRoutes.tickets,
        name: 's05-my-tickets',
        builder: (context, state) => S05MyTicketsScreen(
          config: config,
          probe: ConnectivityProbe(config: config),
        ),
      ),
      GoRoute(
        path: AppRoutes.checkinPattern,
        name: 's06-checkin',
        builder: (context, state) => S06CheckinScannerScreen(
          config: config,
          eventId: state.pathParameters['eventId'] ?? 'demo-event',
          probe: ConnectivityProbe(config: config),
        ),
      ),
    ],
  );
}

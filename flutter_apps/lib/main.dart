import 'package:flutter/material.dart';
import 'package:flutter_apps/src/app.dart';
import 'package:flutter_apps/src/services/meta_app_events_service.dart';
import 'package:flutter_apps/src/services/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MetaAppEventsService.instance.initialize();
  await PushNotificationService.instance.initialize();
  runApp(const TrustRemitApp());
}

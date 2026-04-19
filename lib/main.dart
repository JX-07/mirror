import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kakitravel/apps/user/user_app.dart';
import 'package:kakitravel/apps/admin/admin_app.dart';
import 'package:kakitravel/core/services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await SupabaseService.initialize();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown, // Optional: allows upside-down portrait
  ]).then((_) {
    runApp(const UserApp());
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kakitravel/app.dart';
import 'package:kakitravel/core/services/supabase_service.dart';
import 'package:kakitravel/core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await SupabaseService.initialize();
  await AppTheme.initTheme();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]).then((_) {
    runApp(const KakiTravelApp());
  });
}

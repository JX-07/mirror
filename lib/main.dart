import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kakitravel/app.dart';
import 'package:kakitravel/core/services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await SupabaseService.initialize();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]).then((_) {
    runApp(const KakiTravelApp());
  });
}

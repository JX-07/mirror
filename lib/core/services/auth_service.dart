import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kakitravel/core/services/supabase_service.dart';

class AuthService {
  final SupabaseClient _client = SupabaseService.client;
  static Map<String, dynamic>? currentUserData;

  // Sign Up
  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signUp(
      email: email,
      password: password,
    );
  }

  // Sign In
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Sign Out
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  // Get current session
  Session? get currentSession => _client.auth.currentSession;

  Future<Map<String, dynamic>?> tableLogin({
    required String email,
    required String password,
  }) async {
    // 1. Check if email exists
    final response = await _client
        .from('user')
        .select()
        .eq('email', email)
        .maybeSingle();

    if (response == null) {
      throw 'email not found';
    }

    // 2. Check if password matches
    if (response['password'] != password) {
      throw 'password wrong';
    }

    currentUserData = response;
    return response;
  }

  // Custom Table Sign Up
  Future<void> tableSignUp({
    required String email,
    required String username,
    required String password,
  }) async {
    // 1. Check if email already exists
    final existingUser = await _client
        .from('user')
        .select()
        .eq('email', email)
        .maybeSingle();

    if (existingUser != null) {
      throw 'Email already registered';
    }

    // 2. Insert new user
    final newUser = await _client.from('user').insert({
      'email': email,
      'username': username,
      'password': password,
    }).select().single();

    currentUserData = newUser;
  }
}

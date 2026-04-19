import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kakitravel/core/services/supabase_service.dart';

class AuthService {
  final SupabaseClient _client = SupabaseService.client;
  static Map<String, dynamic>? currentUserData;

  static String? get currentUserId => currentUserData?['id']?.toString();

  Future<Map<String, dynamic>> getUserById(String id) async {
    return await _client.from('user').select().eq('id', id).single();
  }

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

  // Log Out
  Future<void> logOut() async {
    currentUserData = null;
  }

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

  //user create account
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

  // Update Profile
  Future<void> updateProfileTable({
    required String email,
    required String username,
    String? fullName,
    String? country,
    String? phoneNumber,
    File? imageFile,
  }) async {
    final userId = currentUserData?['id'];
    if (userId == null) throw 'User session not found';

    String? imageUrl = currentUserData?['profile_pic'];

    // upload new image to KakiTravel bucket
    if (imageFile != null) {
      final fileExt = imageFile.path.split('.').last;
      final filePath = 'profiles/$userId.$fileExt';

      await _client.storage.from('KakiTravel').upload(
        filePath,
        imageFile,
        fileOptions: const FileOptions(upsert: true), // Overwrites existing file
      );

      // Get public URL
      imageUrl = _client.storage.from('KakiTravel').getPublicUrl(filePath);

      // Cache busting: Append a timestamp so the UI knows the image changed
      imageUrl = '$imageUrl?t=${DateTime.now().millisecondsSinceEpoch}';
    }

    // 2. Update user table
    final updatedUser = await _client
        .from('user')
        .update({
      'email': email,
      'username': username,
      'name': fullName,      // Changed key to 'name' as per your earlier table info
      'country': country,
      'phone_no': phoneNumber, // Changed key to 'phone_no'
      'profile_pic': imageUrl, // Connected to 'profile_pic' column
    })
        .eq('id', userId)
        .select()
        .single();

    // 3. Update local state
    currentUserData = updatedUser;
  }
}

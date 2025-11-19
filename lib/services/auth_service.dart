import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final String baseUrl = 'https://bokmapservices.com/api';

  // Save token to local storage
  Future<void> saveToken(String token) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  // Retrieve token
  Future<String?> getToken() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Clear token (logout)
  Future<void> logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  // Login with phone number
  Future<Map<String, dynamic>> login(String phone) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone}),
    );
    return jsonDecode(response.body);
  }

  // Verify OTP for login
  Future<Map<String, dynamic>> verifyLoginOtp(String phone, String otp) async {
    final response = await http.post(
      Uri.parse('$baseUrl/verify-login-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone, 'otp': otp}),
    );

    final data = jsonDecode(response.body);
    if (data['token'] != null) {
      await saveToken(data['token']);
    }

    return data;
  }

  // Register new phone
  Future<Map<String, dynamic>> registerPhone(String phone) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone}),
    );
    return jsonDecode(response.body);
  }

  // Verify OTP for registration
  Future<Map<String, dynamic>> verifyRegisterOtp(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/verify-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    final result = jsonDecode(response.body);
    if (result['token'] != null) {
      await saveToken(result['token']);
    }

    return result;
  }
}

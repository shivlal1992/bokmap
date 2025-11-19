import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/token_util.dart';
import 'home_screen.dart';

class RegisterOtpScreen extends StatefulWidget {
  final String phone;
  const RegisterOtpScreen({required this.phone});

  @override
  State<RegisterOtpScreen> createState() => _RegisterOtpScreenState();
}

class _RegisterOtpScreenState extends State<RegisterOtpScreen> {
  final otpController = TextEditingController();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final auth = AuthService();

  void verifyAndRegister() async {
    final res = await auth.verifyRegisterOtp({
      "phone": widget.phone,
      "otp": otpController.text.trim(),
      "name": nameController.text.trim(),
      "email": emailController.text.trim(),
      "password": passwordController.text,
      "password_confirmation": passwordController.text,
    });

    if (res.containsKey('token')) {
      await TokenUtil.saveToken(res['token']);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HomeScreen()),
      );
    }
    // ✅ Show validation errors
    else if (res.containsKey('errors')) {
      final errors = res['errors'] as Map<String, dynamic>;
      String firstError = "Registration failed.";

      if (errors.isNotEmpty) {
        firstError = errors.values.first[0];
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(firstError)),
      );
    }
    // ✅ If OTP is wrong
    else if (res['message'] != null &&
        res['message'].toString().toLowerCase().contains("otp")) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Invalid OTP. Please check and try again.")),
      );
    }
    // ✅ Fallback
    else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Registration failed. Please try again.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text("Verify OTP & Register"),
        backgroundColor: Colors.deepPurple,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Welcome!",
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text(
              "Please verify your OTP and complete your registration.",
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: Colors.grey[700]),
            ),

            SizedBox(height: 20),

            // OTP Field
            TextField(
              controller: otpController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "OTP",
                prefixIcon: Icon(Icons.lock_outline),
                border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            SizedBox(height: 16),

            // Name Field
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: "Name",
                prefixIcon: Icon(Icons.person_outline),
                border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            SizedBox(height: 16),

            // Email Field
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: "Email",
                prefixIcon: Icon(Icons.email_outlined),
                border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            SizedBox(height: 16),

            // Password Field
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: "Password",
                prefixIcon: Icon(Icons.lock),
                border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            SizedBox(height: 30),

            // Submit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: verifyAndRegister,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  backgroundColor: Colors.deepPurple,
                ),
                child: Text(
                  "Register & Verify",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

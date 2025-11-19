import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'home_screen.dart';
import 'login_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final double total;

  CheckoutScreen({required this.total});

  @override
  _CheckoutScreenState createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool isPlacingOrder = false;
  String selectedPaymentType = "cod";
  late Razorpay _razorpay;

  double? _latitude;
  double? _longitude;
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    _fetchCurrentLocation();
  }

  Future<void> _fetchCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('Location services disabled.');

      LocationPermission permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission denied.');
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });
    } catch (e) {
      print("Location Error: $e");
      _showSnackBar("Unable to get location.", Colors.red);
    }
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> placeOrder() async {
    if (_latitude == null || _longitude == null) {
      _showSnackBar("Please wait, fetching location...", Colors.orange);
      return;
    }

    setState(() => isPlacingOrder = true);

    SharedPreferences prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      _handleSessionExpired();
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('https://bokmapservices.com/api/checkout'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          "payment_type": selectedPaymentType,
          "latitude": _latitude,
          "longitude": _longitude,
        }),
      );

      if (response.statusCode == 401) {
        _handleSessionExpired();
        return;
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (selectedPaymentType == "cod") {
          _showSnackBar(data['message'] ?? 'Booking Confirmed!', Colors.green);
          await Future.delayed(Duration(seconds: 2));
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => HomeScreen()),
                (route) => false,
          );
        } else if (selectedPaymentType == "razorpay") {
          _openRazorpayCheckout(data);
        }
      } else {
        _showSnackBar(data['message'] ?? 'Failed to place order', Colors.red);
      }
    } catch (e) {
      print("Checkout error: $e");
      _showSnackBar("Something went wrong.", Colors.red);
    }

    if (mounted) {
      setState(() => isPlacingOrder = false);
    }
  }

  void _openRazorpayCheckout(dynamic data) {
    var options = {
      'key': data['razorpay_key'],
      'amount': data['amount'],
      'name': 'Bokmap Services',
      'description': 'Service Payment',
      'order_id': data['razorpay_order_id'],
      'theme': {'color': '#1C9E59'},
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      print("Razorpay open error: $e");
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    print("Payment Success: ${response.paymentId}");

    SharedPreferences prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null || token.isEmpty) return;

    try {
      final verifyResponse = await http.post(
        Uri.parse('https://bokmapservices.com/api/verify-payment'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          "razorpay_order_id": response.orderId,
          "razorpay_payment_id": response.paymentId,
          "razorpay_signature": response.signature,
        }),
      );

      final verifyData = jsonDecode(verifyResponse.body);

      if (verifyResponse.statusCode == 200) {
        _showSnackBar("Payment successful!", Colors.green);
        await Future.delayed(Duration(seconds: 2));
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => HomeScreen()),
              (route) => false,
        );
      } else {
        _showSnackBar(verifyData['message'] ?? "Verification failed.", Colors.red);
      }
    } catch (e) {
      print("Verify payment error: $e");
      _showSnackBar("Something went wrong verifying payment.", Colors.red);
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    print("Payment Error: ${response.message}");
    _showSnackBar("Payment failed! Please try again.", Colors.red);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _showSnackBar("External wallet: ${response.walletName}", Colors.orange);
  }

  void _handleSessionExpired() {
    _showSnackBar("Session expired, please login again.", Colors.red);
    Future.delayed(Duration(seconds: 2), () {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => LoginScreen()),
            (route) => false,
      );
    });
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF9F9F9),
      appBar: AppBar(
        title: Text("Checkout", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: IconThemeData(color: Colors.black),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            if (_latitude != null && _longitude != null)
              Container(
                height: 200,
                margin: EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade400)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: GoogleMap(
                    onMapCreated: (controller) => _mapController = controller,
                    initialCameraPosition: CameraPosition(
                      target: LatLng(_latitude!, _longitude!),
                      zoom: 15,
                    ),
                    markers: {
                      Marker(
                        markerId: MarkerId('selected-location'),
                        position: LatLng(_latitude!, _longitude!),
                        draggable: true,
                        onDragEnd: (newPos) {
                          setState(() {
                            _latitude = newPos.latitude;
                            _longitude = newPos.longitude;
                          });
                        },
                      ),
                    },
                  ),
                ),
              )
            else
              Center(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: CircularProgressIndicator(),
                  )),
            Text(
              "Selected Location: ${_latitude?.toStringAsFixed(5) ?? '--'}, ${_longitude?.toStringAsFixed(5) ?? '--'}",
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
            SizedBox(height: 10),

            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(Icons.receipt_long, color: Colors.blueAccent),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text("Total Amount:",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                    ),
                    Text("₹${widget.total.toStringAsFixed(2)}",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: Text("Choose Payment Method",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            SizedBox(height: 8),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: Column(
                children: [
                  RadioListTile<String>(
                    title: Text("Cash on Delivery (COD)"),
                    value: "cod",
                    groupValue: selectedPaymentType,
                    activeColor: Colors.green,
                    onChanged: (value) {
                      setState(() => selectedPaymentType = value!);
                    },
                  ),
                  RadioListTile<String>(
                    title: Text("Pay Online (Razorpay)"),
                    value: "razorpay",
                    groupValue: selectedPaymentType,
                    activeColor: Colors.blue,
                    onChanged: (value) {
                      setState(() => selectedPaymentType = value!);
                    },
                  ),
                ],
              ),
            ),
            Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isPlacingOrder ? null : placeOrder,
                icon: isPlacingOrder
                    ? SizedBox(
                  width: 20,
                  height: 20,
                  child:
                  CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
                    : Icon(Icons.check_circle),
                label: Text(
                  isPlacingOrder ? "Placing Order..." : "Confirm Booking",
                  style: TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

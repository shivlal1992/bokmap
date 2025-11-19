import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'bottom_nav_bar.dart';
import 'home_screen.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';
import 'app_refresh.dart'; // ✅ added

class BookingScreen extends StatefulWidget {
  @override
  _BookingScreenState createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  List bookings = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchBookings();

    // 👂 listen for global refresh
    AppRefresh.notifier.addListener(() {
      fetchBookings();
    });
  }

  Future<void> fetchBookings() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('https://bokmapservices.com/api/bookings'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        bookings = data['bookings'];
        isLoading = false;
      });
    } else {
      print('Failed to load bookings');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _handleRefresh() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please log in again")),
      );
      return;
    }

    final response = await http.get(
      Uri.parse('https://bokmapservices.com/api/bookings'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final result = json.decode(response.body);
      if (result['status']) {
        setState(() {
          bookings = result['bookings'];
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Bookings refreshed")),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to refresh: ${response.statusCode}")),
      );
    }
  }

  void _onTabTapped(int index) {
    Widget screen;
    switch (index) {
      case 0:
        screen = HomeScreen();
        break;
      case 1:
        screen = BookingScreen(); // current screen
        break;
      case 2:
        screen = CartScreen();
        break;
      case 3:
        screen = ProfileScreen();
        break;
      default:
        screen = HomeScreen();
    }

    if (index != 1) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => screen),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => HomeScreen()),
              (route) => false,
        );
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('My Bookings', style: TextStyle(fontWeight: FontWeight.w600)),
          backgroundColor: Colors.deepPurple,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => HomeScreen()),
                  (route) => false,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.refresh, color: Colors.white),
              onPressed: _handleRefresh,
            ),
          ],
        ),
        body: isLoading
            ? Center(child: CircularProgressIndicator())
            : bookings.isEmpty
            ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.calendar_today, size: 64, color: Colors.grey),
              SizedBox(height: 10),
              Text('No bookings found.', style: TextStyle(fontSize: 18)),
            ],
          ),
        )
            : ListView.builder(
          padding: EdgeInsets.all(12),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final booking = bookings[index];
            final items = booking['items'];

            return Card(
              elevation: 6,
              margin: EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Booking #${booking['id']}",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Chip(
                          label: Text(booking['status']),
                          backgroundColor:
                          booking['status'] == 'pending'
                              ? Colors.orange[100]
                              : Colors.green[100],
                          labelStyle: TextStyle(
                            color: booking['status'] == 'pending'
                                ? Colors.orange[900]
                                : Colors.green[900],
                          ),
                        )
                      ],
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.payment,
                            size: 18, color: Colors.deepPurple),
                        SizedBox(width: 6),
                        Text("Payment: ${booking['payment_type']}"),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(Icons.attach_money,
                            size: 18, color: Colors.green[800]),
                        SizedBox(width: 6),
                        Text("Total: ₹${booking['total_price']}"),
                      ],
                    ),
                    Divider(height: 20, thickness: 1.2),
                    Text("Booked Services",
                        style:
                        TextStyle(fontWeight: FontWeight.w600)),
                    ...items.map<Widget>((item) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          item['image'],
                          height: 50,
                          width: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error,
                              stackTrace) =>
                              Icon(Icons.broken_image),
                        ),
                      ),
                      title: Text(item['service'],
                          style: TextStyle(
                              fontWeight: FontWeight.w500)),
                      subtitle: Text(
                          "Date: ${item['service_date']}"),
                      trailing: Column(
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        children: [
                          Text("₹${item['price']}"),
                          Text("x${item['quantity']}",
                              style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            );
          },
        ),
        bottomNavigationBar: BottomNavBar(
          currentIndex: 1,
          onTap: _onTabTapped,
        ),
      ),
    );
  }
}

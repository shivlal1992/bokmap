import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

import 'cart_screen.dart';
import 'login_screen.dart';
import 'booking_screen.dart';
import 'profile_screen.dart';
import 'bottom_nav_bar.dart';
import 'app_refresh.dart'; // 🔹 Import global refresh

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Service App',
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<dynamic> categories = [];
  List<dynamic> filteredCategories = [];
  int _selectedIndex = 0;
  TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchCategories();
    _searchController.addListener(_filterCategories);
  }

  Future<void> fetchCategories() async {
    final response = await http.get(Uri.parse('https://bokmapservices.com/api/services'));
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status']) {
        setState(() {
          categories = data['data'];
          filteredCategories = List.from(categories);
        });
      }
    }
  }

  /// 🔹 Global Refresh button
  Future<void> _handleRefresh() async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Refreshing...")),
    );

    // 🔹 Fetch services again
    await fetchCategories();

    // 🔹 Notify all other screens (Bookings, Cart, Profile)
    AppRefresh.trigger();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Data refreshed successfully")),
    );
  }

  void _filterCategories() {
    final query = _searchController.text.toLowerCase();

    if (query.isEmpty) {
      setState(() {
        filteredCategories = List.from(categories);
      });
      return;
    }

    List<dynamic> temp = [];

    for (var cat in categories) {
      final subCategories = cat['sub_categories'] ?? [];

      if (subCategories is! List) continue;

      final matchedSubs = subCategories.where((sub) {
        final name = sub['name'];
        return name is String && name.toLowerCase().contains(query);
      }).toList();

      final categoryMatches = cat['name'] != null &&
          cat['name'].toString().toLowerCase().contains(query);

      if (matchedSubs.isNotEmpty || categoryMatches) {
        temp.add({
          'name': cat['name'],
          'image': cat['image'],
          'sub_categories': matchedSubs,
        });
      }
    }

    setState(() {
      filteredCategories = temp;
    });
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;

    Widget nextScreen;
    switch (index) {
      case 0:
        nextScreen = HomeScreen();
        break;
      case 1:
        nextScreen = BookingScreen();
        break;
      case 2:
        nextScreen = CartScreen();
        break;
      case 3:
        nextScreen = ProfileScreen();
        break;
      default:
        return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFDF6FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: Container(
          height: 40,
          padding: EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(Icons.search, color: Colors.grey),
              SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => _filterCategories(),
                  decoration: InputDecoration(
                    hintText: 'Search services...',
                    border: InputBorder.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          // 🔹 Refresh Button
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.black),
            onPressed: _handleRefresh,
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: Colors.black),
            onSelected: (value) {
              if (value == 'logout') {
                _handleLogout(context);
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                PopupMenuItem<String>(
                  value: 'logout',
                  child: Text('Logout'),
                ),
              ];
            },
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: filteredCategories.length,
        itemBuilder: (context, index) {
          var cat = filteredCategories[index];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        cat['image'],
                        height: 35,
                        width: 35,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Icon(Icons.broken_image),
                      ),
                    ),
                    SizedBox(width: 10),
                    Text(
                      cat['name'],
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Container(
                height: 150,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: cat['sub_categories'].length,
                  itemBuilder: (context, subIndex) {
                    var sub = cat['sub_categories'][subIndex];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ServiceGroupScreen(subCategory: sub),
                          ),
                        );
                      },
                      child: Container(
                        width: 120,
                        margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black12,
                                blurRadius: 4,
                                offset: Offset(0, 2))
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                sub['image'],
                                height: 70,
                                width: 70,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Icon(Icons.broken_image),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(6.0),
                              child: Text(
                                sub['name'],
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

void _handleLogout(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  if (token != null) {
    final response = await http.post(
      Uri.parse('https://bokmapservices.com/api/logout'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final result = json.decode(response.body);
      if (result['message'] == 'Successfully logged out') {
        await prefs.remove('token');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Logged out successfully")),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => LoginScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Logout failed")),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${response.statusCode}")),
      );
    }
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Already logged out")),
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen()),
    );
  }
}

class ServiceGroupScreen extends StatefulWidget {
  final Map<String, dynamic> subCategory;

  const ServiceGroupScreen({Key? key, required this.subCategory})
      : super(key: key);

  @override
  State<ServiceGroupScreen> createState() => _ServiceGroupScreenState();
}

class _ServiceGroupScreenState extends State<ServiceGroupScreen> {
  int _selectedIndex = 0;
  List<dynamic> allServices = [];
  List<dynamic> filteredServices = [];
  TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchAllServices();
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;

    Widget nextScreen;
    switch (index) {
      case 0:
        nextScreen = HomeScreen();
        break;
      case 1:
        nextScreen = BookingScreen();
        break;
      case 2:
        nextScreen = CartScreen();
        break;
      case 3:
        nextScreen = ProfileScreen();
        break;
      default:
        return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
          (route) => false,
    );
  }

  Future<void> fetchAllServices() async {
    final serviceGroups = widget.subCategory['service_groups'] as List<dynamic>;
    List<dynamic> combinedServices = [];

    for (var group in serviceGroups) {
      final services = group['services'] as List<dynamic>;
      combinedServices.addAll(services);
    }

    setState(() {
      allServices = combinedServices;
      filteredServices = combinedServices;
    });
  }

  Future<void> searchServices(String query) async {
    if (query.isEmpty) {
      setState(() {
        filteredServices = allServices;
      });
      return;
    }

    final response =
    await http.get(Uri.parse('https://bokmapservices.com/api/search?query=$query'));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status']) {
        setState(() {
          filteredServices = data['results'];
        });
      } else {
        setState(() {
          filteredServices = [];
        });
      }
    } else {
      setState(() {
        filteredServices = [];
      });
    }
  }

  Future<void> addToCart(BuildContext context, int serviceItemId, int quantity,
      String serviceDate) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please log in to add items to cart")),
      );
      return;
    }

    final response = await http.post(
      Uri.parse('https://bokmapservices.com/api/cart/add'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json'
      },
      body: jsonEncode({
        "service_item_id": serviceItemId,
        "quantity": quantity,
        "service_date": serviceDate
      }),
    );

    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Added to cart")),
      );
      Navigator.push(context, MaterialPageRoute(builder: (_) => CartScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to add to cart")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFDF6FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Row(
          children: [
            Expanded(
              child: Container(
                height: 45,
                padding: EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search, color: Colors.grey.shade600),
                    SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: searchServices,
                        decoration: InputDecoration(
                          hintText: 'Search services...',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: Colors.grey[800]),
            onSelected: (value) {
              if (value == 'logout') {
                _handleLogout(context);
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(value: 'logout', child: Text('Logout')),
            ],
          ),
        ],
      ),
      body: filteredServices.isEmpty
          ? Center(child: Text('No services found'))
          : ListView.builder(
        itemCount: filteredServices.length,
        itemBuilder: (context, index) {
          final service = filteredServices[index];
          return Container(
            margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black12,
                    blurRadius: 6,
                    offset: Offset(0, 3)),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    service['image'],
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(Icons.broken_image),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(service['name'],
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600)),
                      SizedBox(height: 4),
                      Text("₹${service['price']}",
                          style: TextStyle(color: Colors.deepPurple)),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
                    addToCart(context, service['id'], 1, today);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: Text("Buy", style: TextStyle(fontSize: 14)),
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}

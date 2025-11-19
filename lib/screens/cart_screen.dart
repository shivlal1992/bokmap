import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../utils/token_util.dart';
import 'checkout_screen.dart';
import 'login_screen.dart';
import 'home_screen.dart'; // ✅ Add this
import 'app_refresh.dart'; // ✅ added

class CartScreen extends StatefulWidget {
  @override
  _CartScreenState createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List<dynamic> cartItems = [];
  double total = 0.0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchCart();
    // ✅ Listen to global refresh
    AppRefresh.notifier.addListener(() {
      fetchCart();
    });
  }

  Future<void> fetchCart() async {
    setState(() => isLoading = true);
    final token = await TokenUtil.getToken();

    if (token == null) {
      redirectToLogin("Please login to view your cart.");
      return;
    }

    final response = await http.get(
      Uri.parse('https://bokmapservices.com/api/cart'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        cartItems = data['items'];
        total = double.tryParse(data['total'].toString()) ?? 0.0;
        isLoading = false;
      });
    } else if (response.statusCode == 401) {
      await TokenUtil.clearToken();
      redirectToLogin("Session expired. Please login again.");
    } else {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load cart')),
      );
    }
  }

  Future<void> updateQuantity(int itemId, int quantity) async {
    final token = await TokenUtil.getToken();
    if (token == null) return redirectToLogin("Please login.");

    final response = await http.put(
      Uri.parse('https://bokmapservices.com/api/cart/item/$itemId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({"quantity": quantity}),
    );

    if (response.statusCode == 200) {
      await fetchCart();
    } else if (response.statusCode == 401) {
      await TokenUtil.clearToken();
      redirectToLogin("Session expired. Please login again.");
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update quantity')),
      );
    }
  }

  Future<void> deleteItem(int itemId) async {
    final token = await TokenUtil.getToken();
    if (token == null) return redirectToLogin("Please login.");

    final response = await http.delete(
      Uri.parse('https://bokmapservices.com/api/cart/item/$itemId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      await fetchCart();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to remove item')),
      );
    }
  }

  Future<void> clearCart() async {
    final token = await TokenUtil.getToken();
    if (token == null) return redirectToLogin("Please login.");

    final response = await http.delete(
      Uri.parse('https://bokmapservices.com/api/cart/clear'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      await fetchCart();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to clear cart')),
      );
    }
  }

  void redirectToLogin(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LoginScreen()));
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
          title: Text("My Cart", style: TextStyle(color: Colors.black)),
          backgroundColor: Colors.white,
          iconTheme: IconThemeData(color: Colors.black),
          leading: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => HomeScreen()),
                    (route) => false,
              );
            },
          ),
          elevation: 1,
          actions: [
            IconButton(
              icon: Icon(Icons.refresh, color: Colors.black), // 🔄 refresh button
              onPressed: () {
                fetchCart(); // just refresh cart
              },
            ),
            IconButton(
              icon: Icon(Icons.delete_forever, color: Colors.red),
              onPressed: () async {
                final confirm = await showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text("Clear Cart"),
                    content: Text("Are you sure you want to remove all items?"),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text("No"),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text("Yes"),
                      ),
                    ],
                  ),
                );
                if (confirm == true) clearCart();
              },
            ),
          ],
        ),

        body: isLoading
            ? Center(child: CircularProgressIndicator())
            : cartItems.isEmpty
            ? Center(child: Text("🛒 Your cart is empty"))
            : ListView.builder(
          padding: EdgeInsets.all(12),
          itemCount: cartItems.length,
          itemBuilder: (context, index) {
            final item = cartItems[index];
            return Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: EdgeInsets.symmetric(vertical: 8),
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    item['image'],
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(Icons.broken_image),
                  ),
                ),
                title: Text(item['service'], style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text("Date: ${item['service_date']}"),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.remove_circle_outline),
                          onPressed: () {
                            if (item['quantity'] > 1) {
                              updateQuantity(item['id'], item['quantity'] - 1);
                            }
                          },
                        ),
                        Text(item['quantity'].toString(), style: TextStyle(fontSize: 16)),
                        IconButton(
                          icon: Icon(Icons.add_circle_outline),
                          onPressed: () {
                            updateQuantity(item['id'], item['quantity'] + 1);
                          },
                        ),
                        IconButton(
                          icon: Icon(Icons.delete, color: Colors.red),
                          onPressed: () => deleteItem(item['id']),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        bottomNavigationBar: isLoading || cartItems.isEmpty
            ? null
            : Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Total: ₹${total.toStringAsFixed(2)}",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => CheckoutScreen(total: total)),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: Icon(Icons.payment),
                  label: Text("Book Now", style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

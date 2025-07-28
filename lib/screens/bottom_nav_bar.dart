import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'booking_screen.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const BottomNavBar({
    required this.currentIndex,
    required this.onTap,
  });

  void _navigate(BuildContext context, int index) {
    Widget screen;

    switch (index) {
      case 0:
      // Clear stack and go to HomeScreen
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => HomeScreen()),
              (route) => false,
        );
        return;
      case 1:
        screen = BookingScreen();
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

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WillPopScope(
          onWillPop: () async {
            // On back, return to HomeScreen
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => HomeScreen()),
                  (route) => false,
            );
            return false;
          },
          child: screen,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: (index) {
        onTap(index); // notify parent if needed
        _navigate(context, index);
      },
      type: BottomNavigationBarType.fixed,
      selectedItemColor: Colors.deepPurple,
      unselectedItemColor: Colors.grey,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Bookings'),
        BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: 'My Cart'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
      ],
    );
  }
}

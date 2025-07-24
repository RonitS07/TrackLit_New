import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:TrackLit/firebase/firebase_util.dart';
import 'package:TrackLit/routes/app_routes.dart';
import 'package:TrackLit/screens/add_device.dart';
import 'package:TrackLit/screens/lost_and_found.dart';
import 'package:TrackLit/screens/profile.dart';
import 'package:TrackLit/splash_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomeScreenContent(),
    const AddDevicePage(),
    const LostAndFoundPage(),
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          _pages[_currentIndex],
          Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.95),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.black26, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 6,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: BottomNavigationBar(
                  type: BottomNavigationBarType.fixed,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  selectedItemColor: Colors.black,
                  unselectedItemColor: Colors.black45,
                  currentIndex: _currentIndex,
                  onTap: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  items: [
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.home),
                      label: _currentIndex == 0 ? 'Home' : '',
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.bluetooth),
                      label: _currentIndex == 1 ? 'Add Device' : '',
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.search),
                      label: _currentIndex == 2 ? 'Lost & Found' : '',
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.person),
                      label: _currentIndex == 3 ? 'Profile' : '',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomeScreenContent extends StatefulWidget {
  const HomeScreenContent({super.key});

  @override
  State<HomeScreenContent> createState() => _HomeScreenContentState();
}

class _HomeScreenContentState extends State<HomeScreenContent> {
  final User? user = FirebaseUtil.getCurrentUser();

  @override
  void initState() {
    super.initState();
    print('HomeScreen loaded. Current user: ${user?.email ?? 'Guest'}');
  }

  Future<void> _handleLogout() async {
    print('Logout button pressed');
    try {
      await FirebaseUtil.signOut();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_completed', false);

      if (context.mounted) {
        print('Logout successful, navigating to SplashScreen');
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const SplashScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      print('Error during logout: ${e.toString()}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error during logout: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TrackLit Home'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'Profile',
            onPressed: () {
              print('Profile button pressed');
              Navigator.pushNamed(context, AppRoutes.profile);
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: Center(
        child: Text(
          'Welcome to TrackLit, ${user?.email ?? 'Guest'}!',
          style: const TextStyle(fontSize: 24),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

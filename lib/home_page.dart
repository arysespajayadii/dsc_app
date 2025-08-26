import 'package:flutter/material.dart';
import 'dashboard_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'activity_log_page.dart'; // Halaman log aktivitas kita
import 'education_page.dart';   // Halaman edukasi kita
import 'profile_page.dart';
import 'community_hub_page.dart'; // <-- 1. IMPOR HALAMAN BARU

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  // 2. TAMBAHKAN HALAMAN BARU KE DAFTAR
  static const List<Widget> _widgetOptions = <Widget>[
    DashboardPage(), 
    EducationPage(),
    CommunityHubPage(),
    ProfilePage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<String> titles = ['Beranda', 'Pojok Edukasi', 'Komunitas', 'Profil Saya']; // <-- Ganti judul

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_filled),
            label: 'Beranda',
          ),
          // ... (item lainnya tetap sama)
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: 'Edukasi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_alt_outlined),
            label: 'Komunitas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.pinkAccent,
        onTap: _onItemTapped,
      ),
    );
  }
}
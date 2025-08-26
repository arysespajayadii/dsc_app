import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

// Import semua halaman yang akan dituju
import 'activity_log_page.dart';
import 'article_detail_page.dart';
import 'forum_post_detail_page.dart';
import 'nutrition_log_page.dart';
import 'screening_page.dart';

const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  // Kita akan memisahkan data profil dari data lainnya
  late Future<Map<String, dynamic>> _profileDataFuture;
  late Future<Map<String, dynamic>> _shortcutDataFuture;

  @override
  void initState() {
    super.initState();
    _profileDataFuture = _fetchProfileData();
    _shortcutDataFuture = _fetchShortcutData();
  }

  // Fungsi untuk mengambil data profil saja
  Future<Map<String, dynamic>> _fetchProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('Token tidak ditemukan');
    final headers = {'Authorization': 'Bearer $token'};
    final response = await http.get(Uri.parse('$API_URL/profile'), headers: headers);
    if (response.statusCode == 200) return json.decode(response.body);
    throw Exception('Gagal memuat data profil');
  }

  // Fungsi untuk mengambil data shortcut (artikel, forum)
  Future<Map<String, dynamic>> _fetchShortcutData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('Token tidak ditemukan');
    final headers = {'Authorization': 'Bearer $token'};

    final responses = await Future.wait([
      http.get(Uri.parse('$API_URL/articles'), headers: headers),
      http.get(Uri.parse('$API_URL/forum/posts/in-topic/1'), headers: headers),
    ]);

    for (var response in responses) {
      if (response.statusCode != 200) throw Exception('Gagal memuat data shortcut');
    }

    return {
      'articles': json.decode(responses[0].body)['articles'],
      'posts': json.decode(responses[1].body),
    };
  }

  void _refreshData() {
    setState(() {
      _profileDataFuture = _fetchProfileData();
      _shortcutDataFuture = _fetchShortcutData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => _refreshData(),
        child: ListView(
          padding: EdgeInsets.zero, // Hapus padding default
          children: [
            // --- HEADER STATIS BARU ---
            _buildStaticHeader(),
            
            // --- KONTEN DINAMIS ---
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FutureBuilder<Map<String, dynamic>>(
                    future: _profileDataFuture,
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        return _buildDynamicWelcome(snapshot.data!['username']);
                      }
                      return SizedBox(height: 70); // Placeholder
                    },
                  ),
                  SizedBox(height: 20),
                  Text("Menu Utama", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  SizedBox(height: 10),
                  _buildMenuGrid(context), // Grid untuk menu utama
                  SizedBox(height: 20),
                  Text("Untuk Kamu", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  SizedBox(height: 10),
                  FutureBuilder<Map<String, dynamic>>(
                    future: _shortcutDataFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator());
                      } else if (snapshot.hasError) {
                        return Text("Gagal memuat data...");
                      }
                      final latestArticle = (snapshot.data!['articles'] as List).isNotEmpty ? snapshot.data!['articles'][0] : null;
                      final latestPost = (snapshot.data!['posts'] as List).isNotEmpty ? snapshot.data!['posts'][0] : null;

                      return Column(
                        children: [
                          if (latestArticle != null) _buildLatestArticleCard(context, latestArticle),
                          if (latestPost != null) SizedBox(height: 16),
                          if (latestPost != null) _buildLatestForumCard(context, latestPost),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- WIDGET BARU ---
  Widget _buildStaticHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 50, 20, 30),
      decoration: BoxDecoration(
        color: Colors.pink.shade50,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ganti 'assets/images/logo.png' dengan path logo Anda
          Image.asset('assets/images/bg.png', height: 40),
          SizedBox(height: 16),
          Text(
            "Selamat Datang di Aplikasi Digital Stunting Care",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8),
          Text(
            "Sahabat remajamu untuk masa depan bebas stunting!",
            style: TextStyle(fontSize: 16, color: Colors.black54),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDynamicWelcome(String username) {
      return Text(
          'Halo, $username!',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
      );
  }
  
  Widget _buildMenuGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      children: [
        _buildMenuItem(context, Icons.checklist_rtl, "Log TTD", () => Navigator.push(context, MaterialPageRoute(builder: (context) => ActivityLogPage()))),
        _buildMenuItem(context, Icons.restaurant_menu, "Log Gizi", () => Navigator.push(context, MaterialPageRoute(builder: (context) => NutritionLogPage()))),
        _buildMenuItem(context, Icons.health_and_safety_outlined, "Skrining", () => Navigator.push(context, MaterialPageRoute(builder: (context) => ScreeningPage()))),
      ],
    );
  }

  Widget _buildMenuItem(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 30, color: Colors.pink),
            SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildLatestArticleCard(BuildContext context, Map<String, dynamic> article) {
     return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(Icons.menu_book, color: Colors.pink),
        title: Text("Artikel Terbaru", style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(article['title'], maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ArticleDetailPage(articleId: article['id']))),
      ),
    );
  }
  
  Widget _buildLatestForumCard(BuildContext context, Map<String, dynamic> post) {
     return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(Icons.forum_outlined, color: Colors.pink),
        title: Text("Diskusi Terhangat", style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(post['title'], maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ForumPostDetailPage(postId: post['id']))),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

// Import halaman lain yang akan kita tuju
import 'activity_log_page.dart';
import 'article_detail_page.dart';
import 'forum_post_detail_page.dart';
import 'nutrition_log_page.dart';
import 'screening_page.dart';

//const String API_URL = 'http://10.0.2.2:5000'; // <--- PASTIKAN IP INI MASIH SAMA
const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<Map<String, dynamic>> _dashboardDataFuture;

  @override
  void initState() {
    super.initState();
    _dashboardDataFuture = _fetchDashboardData();
  }

  // Fungsi untuk mengambil semua data yang dibutuhkan dashboard secara bersamaan
  Future<Map<String, dynamic>> _fetchDashboardData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('Token tidak ditemukan');

    final headers = {'Authorization': 'Bearer $token'};

    // Kita akan menjalankan semua permintaan API secara paralel untuk efisiensi
    final responses = await Future.wait([
      http.get(Uri.parse('$API_URL/profile'), headers: headers),
      http.get(Uri.parse('$API_URL/logs'), headers: headers),
      http.get(Uri.parse('$API_URL/articles'), headers: headers),
      // Kita ambil postingan dari topik pertama sebagai contoh "diskusi terhangat"
      http.get(Uri.parse('$API_URL/forum/posts/in-topic/1'), headers: headers), 
    ]);

    // Periksa jika ada respons yang gagal
    for (var response in responses) {
      if (response.statusCode != 200) {
        throw Exception('Gagal memuat data dashboard. Status: ${response.statusCode}');
      }
    }

    // Dekode semua respons yang berhasil
    final profileData = json.decode(responses[0].body);
    final logData = json.decode(responses[1].body);
    final articleData = json.decode(responses[2].body);
    final forumData = json.decode(responses[3].body);

    return {
      'profile': profileData,
      'logs': logData['logs'],
      'articles': articleData['articles'],
      'posts': forumData,
    };
  }

  // Helper function untuk sapaan berdasarkan waktu
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Selamat Pagi';
    if (hour < 17) return 'Selamat Siang';
    if (hour < 20) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  void _navigateAndRefresh(BuildContext context) async {
  // Tunggu sampai kita kembali dari halaman ActivityLogPage
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => ActivityLogPage()),
  );

  // Setelah kembali, panggil setState untuk memuat ulang data dashboard
  // 'mounted' adalah pengecekan keamanan untuk memastikan widget masih ada
  if (mounted) {
    setState(() {
      _dashboardDataFuture = _fetchDashboardData();
    });
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _dashboardDataFuture = _fetchDashboardData();
          });
        },
        child: FutureBuilder<Map<String, dynamic>>(
          future: _dashboardDataFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            } else if (!snapshot.hasData) {
              return Center(child: Text('Tidak ada data.'));
            }

            final data = snapshot.data!;
            final profile = data['profile'];
            final latestLog = data['logs'].isNotEmpty ? data['logs'][0] : null;
            final latestArticle = data['articles'].isNotEmpty ? data['articles'][0] : null;
            final latestPost = data['posts'].isNotEmpty ? data['posts'][0] : null;

            final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
            final hasLoggedToday = latestLog != null && latestLog['tanggal'] == today;

            return ListView(
              padding: EdgeInsets.all(16.0),
              children: [
                _buildWelcomeCard(profile['username'], profile['points']),
                SizedBox(height: 20),
                _buildLogActivityCard(context, hasLoggedToday),
                SizedBox(height: 20),
                _buildNutritionCard(context), 
                SizedBox(height: 20),
                _buildScreeningCard(context),
                if (latestArticle != null) _buildLatestArticleCard(context, latestArticle),
                SizedBox(height: 20),
                if (latestPost != null) _buildLatestForumCard(context, latestPost),
              ],
            );
          },
        ),
      ),
    );
  }

  // Widget untuk kartu sapaan
  Widget _buildWelcomeCard(String username, int points) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: LinearGradient(
            colors: [Colors.pinkAccent, Colors.pink.shade300],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_getGreeting()},',
              style: TextStyle(color: Colors.white, fontSize: 20),
            ),
            Text(
              username,
              style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.star, color: Colors.yellow, size: 20),
                SizedBox(width: 8),
                Text('$points Poin', style: TextStyle(color: Colors.white, fontSize: 16)),
              ],
            )
          ],
        ),
      ),
    );
  }

  // Widget untuk kartu Log Aktivitas
Widget _buildLogActivityCard(BuildContext context, bool hasLoggedToday) {
  return Card(
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: hasLoggedToday ? Colors.green[100] : Colors.orange[100],
                child: Icon(
                  hasLoggedToday ? Icons.check_circle_outline : Icons.pending_actions_outlined,
                  color: hasLoggedToday ? Colors.green[800] : Colors.orange[800],
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Aktivitas Hari Ini", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(
                      hasLoggedToday ? "Anda sudah mencatat minum TTD hari ini. Hebat!" : "Jangan lupa catat minum TTD hari ini ya!",
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                  ],
                ),
              )
            ],
          ),
          SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                // --- UBAH DI SINI ---
                onPressed: () => _navigateAndRefresh(context),
                child: Text("Lihat Riwayat")
              ),
              SizedBox(width: 8),
              if (!hasLoggedToday)
                ElevatedButton(
                  // --- DAN UBAH DI SINI ---
                  onPressed: () => _navigateAndRefresh(context),
                  child: Text("Catat Sekarang"),
                ),
            ],
          )
        ],
      ),
    ),
  );
}


  // Widget untuk kartu Artikel Terbaru
  Widget _buildNutritionCard(BuildContext context) {
  return _buildShortcutCard(
    context: context,
    title: "Log Gizi Harian",
    subtitle: "Catat asupan gizimu sesuai 'Piring Makanku'",
    icon: Icons.restaurant_menu,
    buttonText: "Isi Log", // Tidak ditampilkan, tapi perlu ada
    onTap: () {
      Navigator.push(context, MaterialPageRoute(builder: (context) => NutritionLogPage()));
    },
  );
  }

    Widget _buildScreeningCard(BuildContext context) {
      return _buildShortcutCard(
        context: context,
        title: "Skrining Berkala",
        subtitle: "Catat dan pantau data kesehatan pentingmu",
        icon: Icons.health_and_safety_outlined,
        buttonText: "Isi Data",
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => ScreeningPage()));
        },
      );
    }
  Widget _buildLatestArticleCard(BuildContext context, Map<String, dynamic> article) {
    return _buildShortcutCard(
      context: context,
      title: "Artikel Terbaru",
      subtitle: article['title'],
      icon: Icons.menu_book,
      buttonText: "Baca Sekarang",
      onTap: () {
         Navigator.push(context, MaterialPageRoute(builder: (context) => ArticleDetailPage(articleId: article['id'])));
      },
    );
  }
  
  // Widget untuk kartu Diskusi Terhangat
  Widget _buildLatestForumCard(BuildContext context, Map<String, dynamic> post) {
     return _buildShortcutCard(
      context: context,
      title: "Diskusi Terhangat",
      subtitle: post['title'],
      icon: Icons.forum_outlined,
      buttonText: "Lihat Diskusi",
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => ForumPostDetailPage(postId: post['id'])));
      },
    );
  }

  // Widget template untuk kartu shortcut
  Widget _buildShortcutCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(icon, color: Colors.pink, size: 30),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[600])),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  
  }

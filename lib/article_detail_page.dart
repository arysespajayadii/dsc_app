import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart'; 
import 'quiz_page.dart';

//const String API_URL = 'http://10.0.2.2:5000'; // <--- PASTIKAN IP INI MASIH SAMA
const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com';

class ArticleDetailPage extends StatefulWidget {
  final int articleId;
  const ArticleDetailPage({super.key, required this.articleId});

  @override
  State<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends State<ArticleDetailPage> {
  late Future<Map<String, dynamic>> _articleDetailFuture;
  YoutubePlayerController? _youtubeController; // Controller untuk video

  @override
  void initState() {
    super.initState();
    _articleDetailFuture = _fetchArticleDetail();
  }

  Future<Map<String, dynamic>> _fetchArticleDetail() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('Token tidak ditemukan');

    final response = await http.get(
      Uri.parse('$API_URL/articles/${widget.articleId}'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      // Jika ada URL video, inisialisasi controller-nya
      if (data['video_url'] != null && data['video_url'].isNotEmpty) {
        final videoId = YoutubePlayer.convertUrlToId(data['video_url']);
        if (videoId != null) {
          _youtubeController = YoutubePlayerController(
            initialVideoId: videoId,
            flags: YoutubePlayerFlags(autoPlay: false),
          );
        }
      }
      return data;
    } else {
      throw Exception('Gagal memuat detail artikel');
    }
  }
  
  @override
  void dispose() {
    _youtubeController?.dispose(); // Jangan lupa dispose controller
    super.dispose();
  }

@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: Text("Detail Artikel"),
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _articleDetailFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        
        final article = snapshot.data!;
        final String? imageUrl = article['image_filename'] != null
            ? '$API_URL/static/uploads/${article['image_filename']}'
            : null;
        final int? quizId = article['quiz_id']; // <-- Ambil quiz_id dari data

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tampilkan gambar jika URL-nya ada
              if (imageUrl != null)
                Image.network(
                  imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (context, error, stackTrace) {
                    print("Error memuat gambar: $error"); // Tambahkan print untuk debug
                    return Icon(Icons.broken_image, size: 100, color: Colors.grey);
                  },
                ),
                
                // 2. KONTEN UTAMA (JUDUL & TEKS)
                Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article['title'],
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Diterbitkan pada: ${article['created_at']}',
                      style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                    ),
                    Divider(height: 30),
                    Text(
                      article['content'],
                      style: TextStyle(fontSize: 16, height: 1.5),
                    ),
                  ],
                ),
              ),

              if (_youtubeController != null)
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Tonton Video:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      SizedBox(height: 10),
                      YoutubePlayer(controller: _youtubeController!),
                    ],
                  ),
                ),
            // --- TAMBAHKAN TOMBOL KUIS DI SINI ---
              if (quizId != null)
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: Icon(Icons.quiz_outlined),
                      label: Text("Ikuti Kuis!"),
                      onPressed: () {
                        // Arahkan ke halaman kuis dengan membawa ID yang diperlukan
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => QuizPage(
                              articleId: article['id'],
                              quizId: quizId,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
} 
}
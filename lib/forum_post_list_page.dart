import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'forum_post_detail_page.dart'; 
import 'create_post_page.dart';

//const String API_URL = 'http://10.0.2.2:5000'; // <--- PASTIKAN IP INI MASIH SAMA
const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com';

class ForumPostListPage extends StatefulWidget {
  final int topicId;
  final String topicName;

  const ForumPostListPage({super.key, required this.topicId, required this.topicName});

  @override
  State<ForumPostListPage> createState() => _ForumPostListPageState();
}

class _ForumPostListPageState extends State<ForumPostListPage> {
  late Future<List<dynamic>> _postsFuture;

  @override
  void initState() {
    super.initState();
    _postsFuture = _fetchPosts();
  }

  Future<List<dynamic>> _fetchPosts() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('Token tidak ditemukan');

    final response = await http.get(
      Uri.parse('$API_URL/forum/posts/in-topic/${widget.topicId}'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Gagal memuat postingan');
    }
  }

  void _navigateToCreatePost() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatePostPage(topicId: widget.topicId),
      ),
    );

    // Jika kita kembali dengan hasil 'true', refresh daftar postingan
    if (result == true && mounted) {
      setState(() {
        _postsFuture = _fetchPosts();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.topicName),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _postsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('Belum ada diskusi di topik ini.'));
          }

          final posts = snapshot.data!;
          return ListView.builder(
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index];
              return Card(
                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text(post['title']),
                  subtitle: Text('oleh: ${post['author']}'),
                  trailing: Chip(
                    label: Text('${post['reply_count']} balasan'),
                    backgroundColor: Colors.pink[50],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ForumPostDetailPage(postId: post['id']),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      // Tombol untuk membuat postingan baru (akan kita buat fungsinya nanti)
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToCreatePost, // Panggil fungsi navigasi baru
        child: Icon(Icons.add),
        tooltip: 'Mulai Diskusi Baru',
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

//const String API_URL = 'http://10.0.2.2:5000'; // <--- PASTIKAN IP INI MASIH SAMA
const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com';

class ForumPostDetailPage extends StatefulWidget {
  final int postId;
  const ForumPostDetailPage({super.key, required this.postId});

  @override
  State<ForumPostDetailPage> createState() => _ForumPostDetailPageState();
}

class _ForumPostDetailPageState extends State<ForumPostDetailPage> {
  late Future<Map<String, dynamic>> _postDetailFuture;
  final _replyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _postDetailFuture = _fetchPostDetails();
  }

  Future<Map<String, dynamic>> _fetchPostDetails() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('Token tidak ditemukan');

    final response = await http.get(
      Uri.parse('$API_URL/forum/post/${widget.postId}'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Gagal memuat detail postingan');
    }
  }

  Future<void> _submitReply() async {
    if (_replyController.text.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final response = await http.post(
      Uri.parse('$API_URL/forum/reply/to-post/${widget.postId}'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: json.encode({'content': _replyController.text}),
    );

    if (response.statusCode == 201) {
      _replyController.clear();
      setState(() {
        _postDetailFuture = _fetchPostDetails(); // Refresh halaman
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengirim balasan.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Diskusi")),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _postDetailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          final post = snapshot.data!;
          final List<dynamic> replies = post['replies'];

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.all(8),
                  itemCount: replies.length + 1, // +1 untuk postingan utama
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      // Ini adalah postingan utama
                      return Card(
                        elevation: 4,
                        margin: EdgeInsets.all(8),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(post['title'], style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              SizedBox(height: 8),
                              Text('oleh ${post['author']} pada ${post['created_at']}', style: TextStyle(color: Colors.grey, fontSize: 12)),
                              Divider(height: 20),
                              Text(post['content'], style: TextStyle(fontSize: 16)),
                            ],
                          ),
                        ),
                      );
                    }
                    // Ini adalah balasan
                    final reply = replies[index - 1];
                    return Card(
                      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      color: Colors.grey[100],
                      child: ListTile(
                        title: Text(reply['content']),
                        subtitle: Text('oleh ${reply['author']} - ${reply['created_at']}'),
                      ),
                    );
                  },
                ),
              ),
              // Form untuk mengirim balasan
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _replyController,
                        decoration: InputDecoration(
                          hintText: 'Tulis balasan...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.send, color: Colors.pink),
                      onPressed: _submitReply,
                    ),
                  ],
                ),
              )
            ],
          );
        },
      ),
    );
  }
}
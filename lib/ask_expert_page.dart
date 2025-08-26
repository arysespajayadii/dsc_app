import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

//const String API_URL = 'http://10.0.2.2:5000'; // <--- PASTIKAN IP INI MASIH SAMA
const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com';

class AskExpertPage extends StatefulWidget {
  const AskExpertPage({super.key});

  @override
  State<AskExpertPage> createState() => _AskExpertPageState();
}

class _AskExpertPageState extends State<AskExpertPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _questionController = TextEditingController();
  Future<List<dynamic>>? _questionsFuture;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadQuestions(); // Muat riwayat saat halaman pertama kali dibuka
  }

  void _loadQuestions() {
    setState(() {
      _questionsFuture = _fetchMyQuestions();
    });
  }

  Future<List<dynamic>> _fetchMyQuestions() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('Token tidak ditemukan');

    final response = await http.get(
      Uri.parse('$API_URL/questions'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return json.decode(response.body)['questions'];
    } else {
      throw Exception('Gagal memuat riwayat pertanyaan');
    }
  }

  Future<void> _submitQuestion() async {
    if (_questionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pertanyaan tidak boleh kosong.')));
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sesi tidak valid.')));
      return;
    }

    final response = await http.post(
      Uri.parse('$API_URL/questions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'question_text': _questionController.text}),
    );

    if (response.statusCode == 201) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pertanyaan berhasil dikirim! ✅')));
      _questionController.clear();
      _loadQuestions(); // Refresh riwayat
      _tabController.animateTo(1); // Pindah ke tab riwayat
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengirim pertanyaan.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
    // 1. Gunakan AppBar yang sesungguhnya
    appBar: AppBar(
      // 2. Tambahkan judul untuk halaman ini
      title: Text("Tanya Ahli"),
      // 3. Pindahkan TabBar ke properti 'bottom' dari AppBar
      bottom: TabBar(
        controller: _tabController,
        tabs: const [
          Tab(icon: Icon(Icons.edit), text: "Tulis Pertanyaan"),
          Tab(icon: Icon(Icons.history), text: "Riwayat"),
        ],
        // Anda bisa mengatur warna di sini jika tema global tidak cukup
        labelColor: Colors.pink, 
        unselectedLabelColor: Colors.grey,
      ),
    ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // --- Tampilan Tab 1: Tulis Pertanyaan ---
          Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text("Ajukan Pertanyaan Anda:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              TextField(
                controller: _questionController,
                maxLines: 8,
                decoration: InputDecoration(
                  hintText: "Ketik pertanyaan Anda di sini...",
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submitQuestion,
                child: Text("Kirim Pertanyaan"),
              )
            ],
          ),
        ),
          // --- Tampilan Tab 2: Riwayat Pertanyaan ---
          // --- Tampilan Tab 2: Riwayat Pertanyaan ---
        FutureBuilder<List<dynamic>>(
          future: _questionsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(child: Text('Anda belum pernah bertanya.'));
            }

            final questions = snapshot.data!;
            return ListView.builder(
              itemCount: questions.length,
              itemBuilder: (context, index) {
                final q = questions[index];
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ExpansionTile(
                    title: Text(q['question_text'], maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text(q['status'], style: TextStyle(color: q['status'] == 'Dijawab' ? Colors.green : Colors.orange, fontWeight: FontWeight.bold)),
                    leading: Icon(Icons.live_help_outlined),
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Pertanyaan Anda:", style: TextStyle(fontWeight: FontWeight.bold)),
                              Text(q['question_text']),
                              SizedBox(height: 20),
                              Text("Jawaban Ahli:", style: TextStyle(fontWeight: FontWeight.bold)),
                              Text(q['answer_text']),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    ),
  );
  }
}
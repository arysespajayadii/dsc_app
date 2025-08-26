import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com'; // Sesuaikan

class QuizPage extends StatefulWidget {
  final int articleId;
  final int quizId;

  const QuizPage({super.key, required this.articleId, required this.quizId});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late Future<Map<String, dynamic>> _quizFuture;
  final Map<int, int> _selectedAnswers = {}; // Menyimpan jawaban: {questionId: choiceId}
  bool _quizSubmitted = false;
  int _score = 0;

  @override
  void initState() {
    super.initState();
    _quizFuture = _fetchQuiz();
  }

  Future<Map<String, dynamic>> _fetchQuiz() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final response = await http.get(
      Uri.parse('$API_URL/quiz/for-article/${widget.articleId}'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Gagal memuat kuis');
    }
  }

  Future<void> _submitQuiz() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    
    // Ubah format jawaban agar sesuai dengan yang diharapkan backend
    final Map<String, String> answersForApi = 
        _selectedAnswers.map((key, value) => MapEntry(key.toString(), value.toString()));

    final response = await http.post(
      Uri.parse('$API_URL/quiz/submit/${widget.quizId}'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: json.encode({'answers': answersForApi}),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        _score = data['score'];
        _quizSubmitted = true;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengirim jawaban kuis.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Kuis Edukasi")),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _quizFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (_quizSubmitted) {
            return _buildResultView();
          }

          final quiz = snapshot.data!;
          final List<dynamic> questions = quiz['questions'];

          return ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: questions.length + 1, // +1 untuk tombol submit
            itemBuilder: (context, index) {
              if (index == questions.length) {
                return ElevatedButton(
                  onPressed: _submitQuiz,
                  child: Text("Selesai & Lihat Hasil"),
                );
              }
              final question = questions[index];
              final int questionId = question['id'];
              final List<dynamic> choices = question['choices'];

              return Card(
                margin: EdgeInsets.only(bottom: 20),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pertanyaan ${index + 1}: ${question['text']}',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 10),
                      ...choices.map((choice) {
                        final int choiceId = choice['id'];
                        return RadioListTile<int>(
                          title: Text(choice['text']),
                          value: choiceId,
                          groupValue: _selectedAnswers[questionId],
                          onChanged: (value) {
                            setState(() {
                              _selectedAnswers[questionId] = value!;
                            });
                          },
                        );
                      }).toList(),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildResultView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _score >= 80 ? "Luar Biasa! 🎉" : "Bagus, Terus Belajar!",
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20),
            Text(
              "Skor Kamu:",
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              "$_score",
              style: TextStyle(fontSize: 80, fontWeight: FontWeight.bold, color: Colors.pink),
            ),
            SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Kembali ke Artikel"),
            ),
          ],
        ),
      ),
    );
  }
}
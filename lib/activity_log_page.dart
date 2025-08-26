import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';


//const String API_URL = 'http://10.0.2.2:5000';
const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com'; // Sesuaikan dengan URL Anda

// Halaman baru untuk form pencatatan
class LogEntryPage extends StatefulWidget {
  const LogEntryPage({super.key});

  @override
  State<LogEntryPage> createState() => _LogEntryPageState();
}

class _LogEntryPageState extends State<LogEntryPage> {
  String _status = 'Diminum'; // Nilai default
  TimeOfDay? _selectedTime;
  final _efekSampingController = TextEditingController();
  final _alasanLupaController = TextEditingController();
  final _dosisController = TextEditingController();

  Future<void> _submitLog() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final body = {
      'status': _status,
      'jam_konsumsi': _selectedTime != null ? '${_selectedTime!.hour}:${_selectedTime!.minute}' : null,
      'efek_samping': _efekSampingController.text,
      'alasan_lupa': _alasanLupaController.text,
      'dosis': _dosisController.text,  
    };

    final response = await http.post(
      Uri.parse('$API_URL/log'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: json.encode(body),
    );

    if (mounted) {
      final data = json.decode(response.body);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['msg'])));
      if (response.statusCode == 201 || response.statusCode == 200) {
        Navigator.pop(context, true); // Kembali & refresh
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Catat Konsumsi TTD Hari Ini")),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Status Konsumsi", style: Theme.of(context).textTheme.titleMedium),
            DropdownButtonFormField<String>(
              value: _status,
              items: ['Diminum', 'Lupa', 'Ditunda'].map((String value) {
                return DropdownMenuItem<String>(value: value, child: Text(value));
              }).toList(),
              onChanged: (newValue) => setState(() => _status = newValue!),
            ),
            SizedBox(height: 20),

            if (_status == 'Diminum') ...[
              Text("Jam Konsumsi (Opsional)", style: Theme.of(context).textTheme.titleMedium),
              ElevatedButton(
                onPressed: () async {
                  final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                  if (time != null) setState(() => _selectedTime = time);
                },
                child: Text(_selectedTime == null ? "Pilih Jam" : _selectedTime!.format(context)),
              ),
              SizedBox(height: 20),
              Text("Efek Samping (Opsional)", style: Theme.of(context).textTheme.titleMedium),
              TextField(
                controller: _efekSampingController,
                decoration: InputDecoration(hintText: "Contoh: Mual, pusing..."),
              ),
              SizedBox(height: 20),
              Text("Dosis (Opsional)", style: Theme.of(context).textTheme.titleMedium),
              TextField(
                controller: _dosisController, // <-- Gunakan controller baru
                decoration: InputDecoration(hintText: "Contoh: 1 tablet"),
              ),
            ],
            
            if (_status == 'Lupa') ...[
              Text("Alasan Lupa (Opsional)", style: Theme.of(context).textTheme.titleMedium),
              TextField(
                controller: _alasanLupaController,
                decoration: InputDecoration(hintText: "Contoh: Tidak sempat, ketiduran..."),
              ),
            ],
            SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitLog,
                child: Text("Simpan Catatan"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// Halaman utama yang menampilkan riwayat
class ActivityLogPage extends StatefulWidget {
  const ActivityLogPage({super.key});
  @override
  State<ActivityLogPage> createState() => _ActivityLogPageState();
}

class _ActivityLogPageState extends State<ActivityLogPage> {
  Future<List<dynamic>>? _logsFuture;

  @override
  void initState() {
    super.initState();
    _logsFuture = _fetchLogs();
  }

  Future<List<dynamic>> _fetchLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('Token tidak ditemukan');
    final response = await http.get(
      Uri.parse('$API_URL/logs'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      return json.decode(response.body)['logs'];
    } else {
      throw Exception('Gagal memuat log');
    }
  }

  void _navigateAndRefresh() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => LogEntryPage()),
    );
    if (result == true && mounted) {
      setState(() {
        _logsFuture = _fetchLogs();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Riwayat Aktivitas")),
      body: FutureBuilder<List<dynamic>>(
        future: _logsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('Belum ada log aktivitas.'));
          }
          final logs = snapshot.data!;
          return ListView.builder(
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              return Card(
                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: _getStatusIcon(log['status']),
                  title: Text(log['status'], style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(DateFormat('dd MMMM yyyy').format(DateTime.parse(log['tanggal']))),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateAndRefresh,
        label: Text('Catat Aktivitas Hari Ini'),
        icon: Icon(Icons.add),
      ),
    );
  }

  Widget _getStatusIcon(String status) {
    switch (status) {
      case 'Diminum':
        return Icon(Icons.check_circle, color: Colors.green);
      case 'Lupa':
        return Icon(Icons.cancel, color: Colors.red);
      case 'Ditunda':
        return Icon(Icons.hourglass_empty, color: Colors.orange);
      default:
        return Icon(Icons.help_outline, color: Colors.grey);
    }
  }
}
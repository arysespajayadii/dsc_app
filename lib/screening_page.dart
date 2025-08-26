import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com'; // Sesuaikan

class ScreeningPage extends StatefulWidget {
  const ScreeningPage({super.key});

  @override
  State<ScreeningPage> createState() => _ScreeningPageState();
}

class _ScreeningPageState extends State<ScreeningPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Controllers untuk form input
  final _bbController = TextEditingController();
  final _tbController = TextEditingController();
  final _hbController = TextEditingController();
  final _haidController = TextEditingController();
  
  Future<List<dynamic>>? _historyFuture;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadHistory();
  }

  void _loadHistory() {
    setState(() {
      _historyFuture = _fetchScreeningHistory();
    });
  }

  Future<List<dynamic>> _fetchScreeningHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final response = await http.get(
      Uri.parse('$API_URL/screening'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Gagal memuat riwayat');
    }
  }

  Future<void> _submitScreening() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    // Ganti koma dengan titik sebelum mengirim ke server
    String beratBadan = _bbController.text.replaceAll(',', '.');
    String tinggiBadan = _tbController.text.replaceAll(',', '.');
    String kadarHb = _hbController.text.replaceAll(',', '.');
    
    final response = await http.post(
      Uri.parse('$API_URL/screening'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: json.encode({
        'berat_badan': beratBadan,
        'tinggi_badan': tinggiBadan,
        'kadar_hb': kadarHb,
        'riwayat_haid': _haidController.text,
      }),
    );
    
    if (mounted) {
        final data = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['msg'])));
        if(response.statusCode == 201) {
            // Clear form, refresh riwayat, dan pindah tab
            _bbController.clear();
            _tbController.clear();
            _hbController.clear();
            _haidController.clear();
            _loadHistory();
            _tabController.animateTo(1);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Skrining Kesehatan"),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: "Input Baru"),
            Tab(text: "Riwayat"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // --- Tab 1: Form Input ---
          SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTextField(_bbController, "Berat Badan (kg)", "Contoh: 45.5", TextInputType.number),
                _buildTextField(_tbController, "Tinggi Badan (cm)", "Contoh: 155.0", TextInputType.number),
                _buildTextField(_hbController, "Kadar Hb (g/dL)", "Contoh: 12.5", TextInputType.number),
                _buildTextField(_haidController, "Riwayat Haid", "Contoh: Lancar setiap bulan"),
                SizedBox(height: 20),
                ElevatedButton(onPressed: _submitScreening, child: Text("Simpan Hasil Skrining")),
              ],
            ),
          ),
          // --- Tab 2: Riwayat ---
          FutureBuilder<List<dynamic>>(
            future: _historyFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(child: Text("Belum ada riwayat skrining."));
              }
              final history = snapshot.data!;
              return ListView.builder(
                itemCount: history.length,
                itemBuilder: (context, index) {
                  final record = history[index];
                  return Card(
                    margin: EdgeInsets.all(8),
                    child: ListTile(
                      title: Text("Skrining ${record['tanggal_skrining']}", style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        "BB: ${record['berat_badan'] ?? '-'} kg | TB: ${record['tinggi_badan'] ?? '-'} cm\n"
                        "IMT: ${record['imt'] ?? '-'} | Z-score: ${record['bmi_zscore'] ?? '-'}\n" // <-- TAMBAHKAN Z-SCORE
                        "Hb: ${record['kadar_hb'] ?? '-'} g/dL"
                      ),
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

  Widget _buildTextField(TextEditingController controller, String label, String hint, [TextInputType type = TextInputType.text]) {
  // --- PERUBAHAN DI SINI ---
  // Jika tipe input adalah angka, gunakan konfigurasi khusus
  if (type == TextInputType.number) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            border: OutlineInputBorder(),
        ),
        // Menampilkan keyboard desimal (titik atau koma tergantung regional HP)
        keyboardType: TextInputType.numberWithOptions(decimal: true),
        // Mengizinkan angka dan satu pemisah desimal (titik atau koma)
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d+([,.]?\d{0,2})')),
        ],
      ),
    );
  }
  // -------------------------

  // Untuk input teks biasa, tetap sama
  return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
          controller: controller,
          decoration: InputDecoration(
              labelText: label,
              hintText: hint,
              border: OutlineInputBorder(),
          ),
      ),
  );
}
}
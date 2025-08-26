import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com'; // Sesuaikan

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final List<String> _days = ["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"];
  Future<List<bool>>? _scheduleFuture;
  bool _isSaving = false; // State untuk melacak proses penyimpanan

  @override
  void initState() {
    super.initState();
    _scheduleFuture = _loadSchedule();
  }

  Future<List<bool>> _loadSchedule() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('Token tidak ditemukan');

    final response = await http.get(
      Uri.parse('$API_URL/schedule/ttd'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final scheduleString = data['jadwal_ttd'] as String;
      if (scheduleString.isEmpty) return List.filled(7, false);
      final List<int> scheduleIndexes = scheduleString.split(',').map(int.parse).toList();
      return List.generate(7, (index) => scheduleIndexes.contains(index));
    } else {
      throw Exception('Gagal memuat jadwal dari server.');
    }
  }

  Future<void> _saveSchedule(List<bool> selectedDays) async {
    setState(() => _isSaving = true); // Tampilkan loading

    final List<int> scheduleIndexes = [];
    for (int i = 0; i < selectedDays.length; i++) {
      if (selectedDays[i]) scheduleIndexes.add(i);
    }
    final String scheduleString = scheduleIndexes.join(',');

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    try {
      final response = await http.post(
        Uri.parse('$API_URL/schedule/ttd'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: json.encode({'jadwal_ttd': scheduleString}),
      );

      if (mounted) {
        final data = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['msg'])));
        if (response.statusCode == 200) {
          Navigator.pop(context); // Kembali jika berhasil
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: Gagal terhubung ke server.')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false); // Sembunyikan loading
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Atur Jadwal Minum TTD")),
      body: FutureBuilder<List<bool>>(
        future: _scheduleFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          List<bool> selectedDays = snapshot.data!;

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: _days.length,
                  itemBuilder: (context, index) {
                    return CheckboxListTile(
                      title: Text(_days[index]),
                      value: selectedDays[index],
                      onChanged: (bool? value) {
                        setState(() {
                          selectedDays[index] = value!;
                        });
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  // Tampilkan loading atau tombol simpan
                  child: _isSaving
                      ? Center(child: CircularProgressIndicator())
                      : ElevatedButton.icon(
                          onPressed: () => _saveSchedule(selectedDays),
                          label: Text("Simpan Jadwal"),
                          icon: Icon(Icons.save),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
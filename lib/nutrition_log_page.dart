import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

//const String API_URL = 'http://10.0.2.2:5000'; // <--- PASTIKAN IP INI MASIH SAMA
const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com'; // Sesuaikan

class NutritionLogPage extends StatefulWidget {
  const NutritionLogPage({super.key});

  @override
  State<NutritionLogPage> createState() => _NutritionLogPageState();
}

class _NutritionLogPageState extends State<NutritionLogPage> {
  Map<String, dynamic>? _nutritionData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNutritionLog();
  }

  Future<void> _fetchNutritionLog() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final response = await http.get(
      Uri.parse('$API_URL/nutrition-log/today'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      setState(() {
        _nutritionData = json.decode(response.body);
        _isLoading = false;
      });
    }
  }
  
  Future<void> _updateNutritionLog() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    await http.post(
      Uri.parse('$API_URL/nutrition-log/today'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: json.encode(_nutritionData),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Log Gizi Hari Ini")),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.all(16),
              children: [
                Text("Piring Makanku", style: Theme.of(context).textTheme.headlineSmall),
                SizedBox(height: 8),
                Text("Tandai komponen makanan yang sudah kamu konsumsi hari ini."),
                SizedBox(height: 16),
                _buildCheckItem('karbohidrat', '🍚 Karbohidrat', '(Nasi, Roti, Kentang)'),
                _buildCheckItem('lauk_hewani', '🍗 Lauk Hewani', '(Ayam, Ikan, Daging, Telur)'),
                _buildCheckItem('lauk_nabati', '🌱 Lauk Nabati', '(Tahu, Tempe, Kacang)'),
                _buildCheckItem('sayur', '🥦 Sayur-mayur', ''),
                _buildCheckItem('buah', '🍎 Buah-buahan', ''),
                Divider(height: 40),
                Text("Asupan Tambahan", style: Theme.of(context).textTheme.headlineSmall),
                SizedBox(height: 16),
                _buildCounterItem('camilan_manis', '🍩 Camilan Manis', '(Biskuit, Cokelat, Kue)'),
                _buildCounterItem('minuman_manis', '🥤 Minuman Manis', '(Teh Manis, Sirup, Soda)'),
              ],
            ),
    );
  }

  Widget _buildCheckItem(String key, String title, String subtitle) {
    return Card(
      child: CheckboxListTile(
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: subtitle.isNotEmpty ? Text(subtitle) : null,
        value: _nutritionData![key],
        onChanged: (bool? value) {
          setState(() => _nutritionData![key] = value!);
          _updateNutritionLog();
        },
      ),
    );
  }

  Widget _buildCounterItem(String key, String title, String subtitle) {
    return Card(
      child: ListTile(
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: subtitle.isNotEmpty ? Text(subtitle) : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.remove_circle_outline),
              onPressed: () {
                if (_nutritionData![key] > 0) {
                  setState(() => _nutritionData![key]--);
                  _updateNutritionLog();
                }
              },
            ),
            Text('${_nutritionData![key]}', style: Theme.of(context).textTheme.titleLarge),
            IconButton(
              icon: Icon(Icons.add_circle_outline),
              onPressed: () {
                setState(() => _nutritionData![key]++);
                _updateNutritionLog();
              },
            ),
          ],
        ),
      ),
    );
  }
}
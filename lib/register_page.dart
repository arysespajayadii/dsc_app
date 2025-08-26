import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart'; // <-- Pastikan import ini ada

const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com'; // Sesuaikan

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _tglLahirController = TextEditingController(); // Untuk menampilkan tanggal
  
  DateTime? _selectedDate; // Untuk menyimpan tanggal
  String? _jenisKelamin; // Untuk menyimpan jenis kelamin ('P' atau 'L')
  bool _isLoading = false;

  Future<void> _register() async {
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: Password tidak cocok!')));
      return;
    }
    // Validasi tambahan
    if (_usernameController.text.isEmpty || _passwordController.text.isEmpty || _selectedDate == null || _jenisKelamin == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Harap lengkapi semua data.')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('$API_URL/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': _usernameController.text,
          'password': _passwordController.text,
          'tanggal_lahir': DateFormat('yyyy-MM-dd').format(_selectedDate!), // Kirim data baru
          'jenis_kelamin': _jenisKelamin, // Kirim data baru
        }),
      );

      final data = json.decode(response.body);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['msg'])));
        if (response.statusCode == 201) {
          Navigator.pop(context); // Kembali ke halaman login setelah berhasil
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: Tidak bisa terhubung ke server')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Daftar Akun Baru')),
      body: SingleChildScrollView( // Bungkus dengan SingleChildScrollView
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: _usernameController, decoration: InputDecoration(labelText: 'Username')),
            SizedBox(height: 16),
            TextField(controller: _passwordController, decoration: InputDecoration(labelText: 'Password'), obscureText: true),
            SizedBox(height: 16),
            TextField(controller: _confirmPasswordController, decoration: InputDecoration(labelText: 'Konfirmasi Password'), obscureText: true),
            SizedBox(height: 16),

            // --- INPUT TANGGAL LAHIR ---
            TextField(
              controller: _tglLahirController,
              decoration: InputDecoration(
                labelText: 'Tanggal Lahir',
                hintText: 'Pilih tanggal',
                suffixIcon: Icon(Icons.calendar_today),
              ),
              readOnly: true,
              onTap: () async {
                DateTime? pickedDate = await showDatePicker(
                    context: context,
                    initialDate: DateTime(2005), // Asumsi target remaja
                    firstDate: DateTime(1990),
                    lastDate: DateTime.now());
                if (pickedDate != null) {
                  setState(() {
                    _selectedDate = pickedDate;
                    _tglLahirController.text = DateFormat('dd MMMM yyyy').format(pickedDate);
                  });
                }
              },
            ),
            SizedBox(height: 16),

            // --- INPUT JENIS KELAMIN ---
            Text("Jenis Kelamin", style: Theme.of(context).textTheme.bodyLarge),
            Row(
              children: [
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('Perempuan'),
                    value: 'P',
                    groupValue: _jenisKelamin,
                    onChanged: (value) => setState(() => _jenisKelamin = value),
                  ),
                ),
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('Laki-laki'),
                    value: 'L',
                    groupValue: _jenisKelamin,
                    onChanged: (value) => setState(() => _jenisKelamin = value),
                  ),
                ),
              ],
            ),
            SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: _isLoading
                  ? Center(child: CircularProgressIndicator())
                  : ElevatedButton(onPressed: _register, child: Text('Daftar')),
            ),
          ],
        ),
      ),
    );
  }
}
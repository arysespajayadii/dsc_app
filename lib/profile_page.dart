import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart'; // <-- Impor library baru
import 'dart:io'; // Diperlukan untuk file
import 'schedule_page.dart'; 
import 'package:intl/intl.dart';

//const String API_URL = 'http://10.0.2.2:5000'; // <--- PASTIKAN IP INI MASIH SAMA
const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<Map<String, dynamic>> _profileFuture;
  final ImagePicker _picker = ImagePicker(); 
  final Map<String, IconData> _badgeIcons = {
  'local_florist': Icons.local_florist,
  'lightbulb': Icons.lightbulb,
  'auto_stories': Icons.auto_stories,
  'default': Icons.shield, // Ikon default jika nama tidak ditemukan
  };

  @override
  void initState() {
    super.initState();
    _profileFuture = _fetchProfile();
  }

  // --- FUNGSI INI YANG KITA PERBAIKI ---
  Future<Map<String, dynamic>> _fetchProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      // Langsung gagalkan jika token tidak ada
      throw Exception('Sesi tidak valid. Silakan login kembali.');
    }

    final response = await http.get(
      Uri.parse('$API_URL/profile'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token'
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      // Berikan pesan error yang lebih spesifik
      throw Exception('Gagal memuat profil. Status: ${response.statusCode}');
    }
  }

  // --- FUNGSI BARU UNTUK MENGUNGGAH FOTO ---
  Future<void> _uploadProfilePicture(File imageFile) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return;

    var request = http.MultipartRequest(
    'POST',
    Uri.parse('$API_URL/profile-picture'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      await http.MultipartFile.fromPath(
        'profile_picture', // Nama field ini harus sama dengan di backend
        imageFile.path,
      ),
    );

    var response = await request.send();
    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Foto profil berhasil diperbarui!')));
      // Refresh halaman untuk menampilkan foto baru
      setState(() {
        _profileFuture = _fetchProfile();
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengunggah foto.')));
    }
  }

  // --- FUNGSI BARU UNTUK MEMILIH GAMBAR ---
  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: Icon(Icons.photo_library),
                title: Text('Pilih dari Galeri'),
                onTap: () async {
                  final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
                  if (image != null) {
                    await _uploadProfilePicture(File(image.path));
                  }
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_camera),
                title: Text('Ambil Foto dari Kamera'),
                onTap: () async {
                  final XFile? image = await _picker.pickImage(source: ImageSource.camera);
                   if (image != null) {
                    await _uploadProfilePicture(File(image.path));
                  }
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }
  
 // Di dalam class _ProfilePageState

void _showEditProfileDialog(Map<String, dynamic> currentProfile) async {
  final _tglLahirController = TextEditingController(
      text: currentProfile['tanggal_lahir'] != null
          ? DateFormat('yyyy-MM-dd').format(DateTime.parse(currentProfile['tanggal_lahir']))
          : '');
  String? _jenisKelamin = currentProfile['jenis_kelamin'];

  final result = await showDialog(
    context: context,
    builder: (context) {
      // Gunakan StatefulWidget untuk mengelola state di dalam dialog
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text("Edit Profil"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _tglLahirController,
                  decoration: InputDecoration(
                    labelText: 'Tanggal Lahir',
                    hintText: 'YYYY-MM-DD',
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  readOnly: true,
                  onTap: () async {
                    DateTime? pickedDate = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(1990),
                        lastDate: DateTime.now());
                    if (pickedDate != null) {
                      String formattedDate = DateFormat('yyyy-MM-dd').format(pickedDate);
                      _tglLahirController.text = formattedDate;
                    }
                  },
                ),
                SizedBox(height: 20),
                Text("Jenis Kelamin"),
                Row(
                  children: [
                    Radio<String>(
                      value: 'P',
                      groupValue: _jenisKelamin,
                      onChanged: (value) => setDialogState(() => _jenisKelamin = value),
                    ),
                    Text('Perempuan'),
                    Radio<String>(
                      value: 'L',
                      groupValue: _jenisKelamin,
                      onChanged: (value) => setDialogState(() => _jenisKelamin = value),
                    ),
                    Text('Laki-laki'),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text("Batal")),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context, {
                    'tanggal_lahir': _tglLahirController.text,
                    'jenis_kelamin': _jenisKelamin,
                  });
                },
                child: Text("Simpan"),
              ),
            ],
          );
        },
      );
    },
  );

  if (result != null) {
    // Kirim data baru ke server
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final response = await http.post(
      Uri.parse('$API_URL/profile/details'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: json.encode(result),
    );
    if (mounted) {
       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(json.decode(response.body)['msg'])));
       if(response.statusCode == 200) setState(() => _profileFuture = _fetchProfile());
    }
  }
} 

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (Route<dynamic> route) => false);
  }

  @override
Widget build(BuildContext context) {
  return Scaffold(
    body: RefreshIndicator(
      onRefresh: () async {
        setState(() {
          _profileFuture = _fetchProfile();
        });
      },
      child: FutureBuilder<Map<String, dynamic>>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          final profile = snapshot.data!;
          final String? imageFilename = profile['profile_image_filename'];
          final String? imageUrl = imageFilename != null
              ? '$API_URL/static/uploads/$imageFilename'
              : null;
          final String levelTitle = profile['level_title'] ?? 'Pemula Gizi';
          final int points = profile['points'] ?? 0;

          return ListView(
            padding: const EdgeInsets.all(24.0),
            children: [
              // --- Bagian Profil Utama ---
              Center(
                child: GestureDetector(
                  onTap: _showImagePicker,
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.grey.shade300,
                    backgroundImage: imageUrl != null ? NetworkImage(imageUrl) : null,
                    child: imageUrl == null
                        ? Icon(Icons.camera_alt, color: Colors.grey.shade800, size: 40)
                        : null,
                  ),
                ),
              ),
              SizedBox(height: 16),
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      profile['username'],
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    // --- TAMBAHKAN TOMBOL INI ---
                    IconButton(
                      icon: Icon(Icons.edit_outlined, size: 20, color: Colors.grey),
                      onPressed: () => _showEditProfileDialog(profile),
                    )
                    ],
                  ),
                ),
                Center(
                child: Text(
                  'Bergabung sejak ${profile['join_date']}',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              SizedBox(height: 24),
              
              // --- KARTU LEVEL DAN POIN BARU ---
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Text(
                        "LEVEL SAAT INI",
                        style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold, letterSpacing: 1.5),
                      ),
                      SizedBox(height: 8),
                      Text(
                        levelTitle,
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.pink),
                      ),
                      SizedBox(height: 16),
                      Divider(),
                      SizedBox(height: 16),
                      Text(
                        "$points Poin",
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                      )
                    ],
                  ),
                ),
              ),
              // --- KITA HAPUS BAGIAN LENCANA ---

              SizedBox(height: 30),
              ListTile( // <-- Tambahkan widget ini
                title: Text("Atur Jadwal TTD"),
                leading: Icon(Icons.calendar_today_outlined),
                trailing: Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => SchedulePage()));
                },
              ),
              
              SizedBox(height: 30),
              Center(
                child: ElevatedButton.icon(
                    onPressed: _logout,
                    icon: Icon(Icons.logout),
                    label: Text('Logout'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red[400]),
                ),
              )
            ],
          );
        },
      ),
    ),
  );
}
}
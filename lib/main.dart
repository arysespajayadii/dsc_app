import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'register_page.dart';
import 'home_page.dart'; 
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart'; 
import 'firebase_options.dart';
import 'notification_helper.dart';

//const String API_URL = 'http://10.0.2.2:5000'; // <--- PASTIKAN IP INI MASIH SAMA
const String API_URL = 'https://mdigitalkreatifmks.pythonanywhere.com';

void main() async {
  // Pastikan semua widget sudah siap sebelum inisialisasi Firebase
  WidgetsFlutterBinding.ensureInitialized(); 
  
  // Inisialisasi Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
  // Definisikan tema utama kita
  final textTheme = Theme.of(context).textTheme;
  final customTheme = ThemeData(
    primarySwatch: Colors.pink, // Tetap gunakan pink sebagai dasar
    scaffoldBackgroundColor: Color(0xFFF8F8F8), // Warna latar yang lebih lembut
    textTheme: GoogleFonts.poppinsTextTheme(textTheme).copyWith( // Terapkan Poppins
      // Anda bisa kustomisasi ukuran font di sini jika perlu
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.pinkAccent,
      brightness: Brightness.light,
    ),
    // Tema untuk semua tombol di aplikasi
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: EdgeInsets.symmetric(vertical: 16),
      ),
    ),
    // Tema untuk semua kolom input
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade400),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.pinkAccent, width: 2),
      ),
    ),
  );
    return MaterialApp(
      title: 'Digital Stunting Care',
      theme: customTheme, 
      home: SplashPage(),
      routes: {
        '/login': (context) => LoginPage(),
        '/home': (context) => HomePage(),
      },
    );
  }
}

// --- HALAMAN SPLASH BARU UNTUK MEMERIKSA TOKEN ---
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    // Tunggu sebentar lalu periksa token
    Future.delayed(Duration(seconds: 1), () {
      _checkTokenAndNavigate();
    });
  }

  Future<void> _checkTokenAndNavigate() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    
    // Gunakan 'mounted' untuk memastikan widget masih ada di tree
    if (!mounted) return;

    if (token != null) {
      // Jika ada token, langsung ke HomePage
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      // Jika tidak ada, ke LoginPage
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tampilan sederhana selama pengecekan
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text('Memuat Aplikasi...'),
          ],
        ),
      ),
    );
  }
}


// --- HALAMAN LOGIN YANG DIPERBAIKI ---
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _login() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('$API_URL/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': _usernameController.text,
          'password': _passwordController.text,
        }),
      );

      // --- PERBAIKAN KUNCI #2: Alur setelah login ---
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final prefs = await SharedPreferences.getInstance();
        // PASTIKAN proses penyimpanan SELESAI sebelum lanjut
        await prefs.setString('token', data['access_token']);
        
        // --- LOGIKA NOTIFIKASI DIMULAI DI SINI ---
        final notificationHelper = NotificationHelper();
        await notificationHelper.requestPermission();
        final fcmToken = await notificationHelper.getFcmToken();

        if (fcmToken != null) {
          // Kirim FCM token ke server kita
          final jwtToken = prefs.getString('token');
          await http.post(
            Uri.parse('$API_URL/update-fcm-token'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $jwtToken',
            },
            body: json.encode({'fcm_token': fcmToken}),
          );
        }
        // -----------------------------------------

        if (!mounted) return;
        
        // Pindah ke HomePage dan hapus semua halaman sebelumnya (login, splash)
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (Route<dynamic> route) => false);

      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Login Gagal: Username atau password salah')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: Tidak bisa terhubung ke server')));
    } finally {
      // Pastikan loading berhenti meskipun ada error
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Login DSC')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView( // Tambahkan ini agar tidak overflow
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: 60), // Beri sedikit ruang
              Text('Selamat Datang!', style: Theme.of(context).textTheme.headlineMedium),
              SizedBox(height: 40),
              TextField(
                controller: _usernameController,
                decoration: InputDecoration(labelText: 'Username', border: OutlineInputBorder()),
              ),
              SizedBox(height: 20),
              TextField(
                controller: _passwordController,
                decoration: InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
                obscureText: true,
              ),
              SizedBox(height: 30),
              _isLoading
                  ? CircularProgressIndicator()
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(horizontal: 80, vertical: 15),
                        textStyle: TextStyle(fontSize: 16)
                      ),
                      onPressed: _login, 
                      child: Text('Login')
                    ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => RegisterPage()),
                  );
                },
                child: Text('Belum punya akun? Daftar di sini'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
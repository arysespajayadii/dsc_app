import 'package:flutter/material.dart';
import 'ask_expert_page.dart'; // Halaman Tanya Ahli
import 'forum_topics_page.dart';

class CommunityHubPage extends StatelessWidget {
  const CommunityHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCard(
                context: context,
                icon: Icons.forum_outlined,
                title: "Forum Diskusi",
                subtitle: "Berbagi dan diskusi dengan sesama",
                onTap: () {
                   Navigator.push(context, MaterialPageRoute(builder: (context) => ForumTopicsPage()));
                   ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Fitur Forum Diskusi.')));
                },
              ),
              SizedBox(height: 20),
              _buildCard(
                context: context,
                icon: Icons.people_alt_outlined,
                title: "Tanya Ahli",
                subtitle: "Konsultasi langsung dengan ahli gizi",
                onTap: () {
                   Navigator.push(context, MaterialPageRoute(builder: (context) => AskExpertPage()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({
  required BuildContext context,
  required IconData icon,
  required String title,
  required String subtitle,
  required VoidCallback onTap,
}) {
  return Card(
    elevation: 4,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), // Tambahkan sudut melengkung
    child: InkWell(
      borderRadius: BorderRadius.circular(12), // Sesuaikan dengan bentuk Card
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(20.0), // Sesuaikan padding
        child: Row(
          children: [
            Icon(icon, size: 40, color: Colors.pink),
            SizedBox(width: 20),
            // --- INI DIA PERBAIKANNYA ---
            // Bungkus Column dengan Expanded agar teks bisa menyesuaikan diri
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 4), // Tambahkan sedikit jarak
                  Text(subtitle, style: TextStyle(color: Colors.grey[600])),
                ],
              ),
            ),
            // ---------------------------
            SizedBox(width: 10), // Beri jarak sebelum panah
            Icon(Icons.arrow_forward_ios, color: Colors.grey[400]),
          ],
        ),
      ),
    ),
  );
}
}
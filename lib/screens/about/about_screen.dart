// Anggota 1 - AboutPage: deskripsi aplikasi dan teknologi yang digunakan.
import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang GlowShelf')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          const Icon(Icons.spa, size: 72, color: Colors.pink),
          const SizedBox(height: 12),
          const Text(
            'GlowShelf',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Aplikasi pelacak produk skincare dan masa kedaluwarsa. '
            'GlowShelf membantu Anda memantau kondisi produk, status '
            'kedaluwarsa, serta catatan penggunaan per akun.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          const _InfoRow(label: 'Versi', value: '1.0.0'),
          const _InfoRow(
            label: 'Frontend',
            value: 'Flutter • Provider • Dio • Shared Preferences',
          ),
          const _InfoRow(
            label: 'Backend',
            value: 'Node.js • Express.js • MySQL • JWT',
          ),
          const _InfoRow(
            label: 'Tugas',
            value: 'Tugas Besar Pemrograman IV - D4 TI ULBI 2026',
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(label),
        subtitle: Text(value),
      ),
    );
  }
}

// Anggota 1 - ProfilePage: user login, anggota kelompok, tema, logout konfirmasi.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';

class _Member {
  const _Member({required this.name, required this.npm, required this.photo});

  final String name;
  final String npm;
  final String photo;
}

// TODO Anggota 1: isi nama/NPM/foto sesuai data resmi kelompok.
const List<_Member> _members = <_Member>[
  _Member(
    name: 'Anggota 1',
    npm: '-',
    photo: 'assets/images/members/anggota-1.jpg',
  ),
  _Member(
    name: 'Anggota 2',
    npm: '-',
    photo: 'assets/images/members/anggota-2.jpg',
  ),
  _Member(
    name: 'Anggota 3',
    npm: '-',
    photo: 'assets/images/members/anggota-3.jpg',
  ),
];

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar aplikasi?'),
        content: const Text(
          'Sesi Anda akan dihapus dan Anda perlu login kembali.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    Navigator.of(context).pushReplacementNamed('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthProvider, ThemeProvider>(
      builder: (context, auth, theme, _) {
        final user = auth.user;

        return Scaffold(
          appBar: AppBar(title: const Text('Profil')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(user?.name ?? 'Pengguna'),
                  subtitle: Text('${user?.npm ?? '-'} • ${user?.email ?? '-'}'),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Anggota Kelompok',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ..._members.map(
                (member) => Card(
                  child: ListTile(
                    leading: ClipOval(
                      child: Image.asset(
                        member.photo,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: Colors.grey.shade300,
                          alignment: Alignment.center,
                          child: const Icon(Icons.person),
                        ),
                      ),
                    ),
                    title: Text(member.name),
                    subtitle: Text('NPM: ${member.npm}'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Mode Gelap'),
                secondary: const Icon(Icons.dark_mode_outlined),
                value: theme.themeMode == ThemeMode.dark,
                onChanged: (_) => theme.toggleDarkMode(),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

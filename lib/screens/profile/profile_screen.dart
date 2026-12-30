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
const List<_Member> _members = <_Member>[
  _Member(
    name: 'Zahra Ramanayshilla',
    npm: '714240003',
    photo: 'assets/images/members/anggota-1.jpg',
  ),
  _Member(
    name: 'Alifya Azzahra',
    npm: '714240011',
    photo: 'assets/images/members/anggota-2.jpg',
  ),
];

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loggingOut = false;

  Future<void> _logout() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.logout),
        title: const Text('Keluar aplikasi?'),
        content: const Text(
          'Sesi Anda akan dihapus dan Anda perlu login kembali.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() {
      _loggingOut = true;
    });

    try {
      await context.read<AuthProvider>().logout();

      if (!mounted) return;

      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    } catch (_) {
      if (!mounted) return;

      // Tetap hapus session lokal jika proses logout bermasalah.
      await context.read<AuthProvider>().clearSession();

      if (!mounted) return;

      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthProvider, ThemeProvider>(
      builder: (context, auth, theme, _) {
        final user = auth.user;
        final colorScheme = Theme.of(context).colorScheme;

        final body = ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              // Informasi pengguna.
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: <Widget>[
                      CircleAvatar(
                        radius: 38,
                        backgroundColor: colorScheme.primaryContainer,
                        child: Icon(
                          Icons.person,
                          size: 42,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user?.name ?? 'Pengguna',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '-',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.badge_outlined),
                        title: const Text('NPM'),
                        subtitle: Text(user?.npm ?? '-'),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.person_outline),
                        title: const Text('ID Pengguna'),
                        subtitle: Text(user?.id.toString() ?? '-'),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Anggota kelompok.
              Text(
                'Anggota Kelompok',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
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
                        errorBuilder: (context, error, stackTrace) {
                          return CircleAvatar(
                            backgroundColor: colorScheme.primaryContainer,
                            child: Icon(
                              Icons.person,
                              color: colorScheme.primary,
                            ),
                          );
                        },
                      ),
                    ),
                    title: Text(member.name),
                    subtitle: Text('NPM: ${member.npm}'),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Pengaturan aplikasi.
              Text(
                'Pengaturan',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Mode Gelap'),
                      subtitle: const Text(
                        'Ubah tampilan aplikasi menjadi tema gelap',
                      ),
                      secondary: const Icon(Icons.dark_mode_outlined),
                      value: theme.themeMode == ThemeMode.dark,
                      onChanged: (_) {
                        theme.toggleDarkMode();
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: const Text('Tentang Aplikasi'),
                      subtitle: const Text('Info GlowShelf dan teknologi'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).pushNamed('/about'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Logout.
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: _loggingOut ? null : _logout,
                  icon: _loggingOut
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.logout),
                  label: Text(_loggingOut ? 'Keluar...' : 'Logout'),
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.error,
                    foregroundColor: colorScheme.onError,
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          );

        if (widget.embedded) return body;

        return Scaffold(
          appBar: AppBar(title: const Text('Profil'), centerTitle: true),
          body: body,
        );
      },
    );
  }
}

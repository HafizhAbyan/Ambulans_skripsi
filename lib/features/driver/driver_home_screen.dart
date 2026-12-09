import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';

class DriverHomeScreen extends StatelessWidget {
  const DriverHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Supir Ambulans'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: ListTile(
            leading: const Icon(Icons.emergency_outlined),
            title: Text(auth.currentUser?.fullName ?? '-'),
            subtitle: const Text(
              'Siap dikembangkan: Tugas Aktif, Update Status Operasional, Refer Link Navigasi Maps, & Chat Perawat.',
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';
import 'kos_form_screen.dart';

/// Halaman pengelolaan kos milik Pemilik Kos yang sudah login.
class OwnerKosListScreen extends StatefulWidget {
  const OwnerKosListScreen({super.key});

  @override
  State<OwnerKosListScreen> createState() => _OwnerKosListScreenState();
}

class _OwnerKosListScreenState extends State<OwnerKosListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ownerId = context.read<AuthProvider>().currentUser?.id ?? '';
      if (ownerId.isNotEmpty) {
        context.read<KosProvider>().loadOwnerKosList(ownerId);
      }
    });
  }

  Future<void> _logout() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.signOut();
    if (!mounted) return;
    if (authProvider.errorMessage == null) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.errorMessage!)),
      );
    }
  }

  Future<void> _openAddForm() async {
    final ownerId = context.read<AuthProvider>().currentUser?.id ?? '';
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const KosFormScreen(),
        settings: RouteSettings(arguments: ownerId),
      ),
    );
    if (added == true && mounted) {
      context.read<KosProvider>().loadOwnerKosList(ownerId);
    }
  }

  Future<void> _openEditForm(Kos kos) async {
    final ownerId = context.read<AuthProvider>().currentUser?.id ?? '';
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => KosFormScreen(existingKos: kos),
        settings: RouteSettings(arguments: ownerId),
      ),
    );
    if (updated == true && mounted) {
      context.read<KosProvider>().loadOwnerKosList(ownerId);
    }
  }

  Future<void> _confirmDelete(BuildContext context, Kos kos) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Hapus Kos'),
          content:
              Text('Yakin ingin menghapus kos "${kos.name}"? Aksi ini tidak dapat dibatalkan.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final ok = await context.read<KosProvider>().deleteKos(kos.id);
    if (!mounted) return;
    final errMsg = context.read<KosProvider>().crudErrorMessage;
    if (!ok && errMsg != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errMsg)));
    }
  }

  Future<void> _toggleAvailability(Kos kos) async {
    final ok = await context.read<KosProvider>().toggleKosAvailability(kos);
    if (!mounted) return;
    final errMsg = context.read<KosProvider>().crudErrorMessage;
    if (!ok && errMsg != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errMsg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final email = authProvider.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kos Saya'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: authProvider.isLoading ? null : _logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddForm,
        tooltip: 'Tambah Kos',
        child: const Icon(Icons.add),
      ),
      body: Consumer<KosProvider>(
        builder: (context, kosProvider, _) {
          if (kosProvider.isOwnerLoading && kosProvider.ownerKosList.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (kosProvider.ownerErrorMessage != null &&
              kosProvider.ownerKosList.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off, size: 48),
                    const SizedBox(height: 12),
                    Text(kosProvider.ownerErrorMessage!,
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        final ownerId =
                            context.read<AuthProvider>().currentUser?.id ?? '';
                        kosProvider.loadOwnerKosList(ownerId);
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (kosProvider.ownerKosList.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (email.isNotEmpty) ...[
                    Text('Masuk sebagai: $email',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                  ],
                  const Text('Belum ada kos yang ditambahkan.'),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _openAddForm,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Kos'),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
            itemCount: kosProvider.ownerKosList.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final kos = kosProvider.ownerKosList[index];
              return _OwnerKosCard(
                kos: kos,
                isUpdating: kosProvider.isCrudLoading,
                onEdit: () => _openEditForm(kos),
                onDelete: () => _confirmDelete(context, kos),
                onToggleAvailability: () => _toggleAvailability(kos),
              );
            },
          );
        },
      ),
    );
  }
}

class _OwnerKosCard extends StatelessWidget {
  final Kos kos;
  final bool isUpdating;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleAvailability;

  const _OwnerKosCard({
    required this.kos,
    required this.isUpdating,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleAvailability,
  });

  @override
  Widget build(BuildContext context) {
    final statusLabel = kos.isAvailable ? 'Tersedia' : 'Penuh';
    final statusColor =
        kos.isAvailable ? Colors.green.shade700 : Colors.red.shade700;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kos.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(kos.area,
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Rp ${_formatPrice(kos.monthlyPrice)} / bulan',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        'Status: $statusLabel',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(width: 8),
                      Switch(
                        value: kos.isAvailable,
                        onChanged:
                            isUpdating ? null : (_) => onToggleAvailability(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Ubah',
                  onPressed: onEdit,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Hapus',
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrice(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}

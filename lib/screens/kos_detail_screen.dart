import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/kos_provider.dart';

/// Memformat angka nominal rupiah dengan pemisah ribuan titik.
String formatRupiah(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return 'Rp $buffer';
}

/// Halaman rincian informasi kos untuk Pencari Kos.
class KosDetailScreen extends StatefulWidget {
  final String kosId;

  const KosDetailScreen({super.key, required this.kosId});

  @override
  State<KosDetailScreen> createState() => _KosDetailScreenState();
}

class _KosDetailScreenState extends State<KosDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<KosProvider>().loadKosDetail(widget.kosId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kos'),
      ),
      body: Consumer<KosProvider>(
        builder: (context, provider, _) {
          if (provider.isDetailLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.detailErrorMessage != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.wifi_off,
                      size: 48,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      provider.detailErrorMessage!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => provider.loadKosDetail(widget.kosId),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final kos = provider.selectedKos;
          if (kos == null) {
            return const Center(child: Text('Data kos tidak ditemukan.'));
          }

          return _DetailBody(kos: kos);
        },
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  final Kos kos;

  const _DetailBody({required this.kos});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusLabel = kos.isAvailable ? 'Tersedia' : 'Penuh';
    final statusColor =
        kos.isAvailable ? Colors.green.shade700 : Colors.red.shade700;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  kos.name,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Chip(
                label: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                backgroundColor: statusColor.withValues(alpha: 0.12),
                side: BorderSide(color: statusColor.withValues(alpha: 0.4)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(kos.area, style: theme.textTheme.bodyLarge),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${formatRupiah(kos.monthlyPrice)} / bulan',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Fasilitas Utama',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (kos.facilities.isEmpty)
            const Text('Tidak ada informasi fasilitas.')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kos.facilities
                  .map((facility) => Chip(label: Text(facility)))
                  .toList(),
            ),
          if (kos.description.trim().isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'Keterangan',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(kos.description, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

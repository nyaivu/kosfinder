import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';
import 'about_screen.dart';
import 'auth_screen.dart';
import 'kos_detail_screen.dart';
import 'owner_kos_list_screen.dart';

/// Beranda publik yang menampilkan daftar, pencarian, dan filter kos.
class KosListScreen extends StatefulWidget {
  const KosListScreen({super.key});

  @override
  State<KosListScreen> createState() => _KosListScreenState();
}

class _KosListScreenState extends State<KosListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();
  Set<String> _draftFacilities = {};
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<KosProvider>().loadKosList();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  Future<void> _applySearchAndFilters() async {
    final rawPrice = _maxPriceController.text.trim();
    final parsedPrice = rawPrice.isEmpty ? null : int.tryParse(rawPrice);
    await context.read<KosProvider>().applyFilters(
          query: _searchController.text,
          maxPrice: parsedPrice,
          clearMaxPrice: parsedPrice == null,
          facilities: _draftFacilities,
        );
  }

  Future<void> _resetSearchAndFilters() async {
    _searchController.clear();
    _maxPriceController.clear();
    setState(() {
      _draftFacilities = {};
    });
    await context.read<KosProvider>().resetFilters();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Pemilik Kos',
            onPressed: () {
              final isLoggedIn = context.read<AuthProvider>().isLoggedIn;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => isLoggedIn
                      ? const OwnerKosListScreen()
                      : const AuthScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Tentang Aplikasi',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AboutScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<KosProvider>(
        builder: (context, provider, _) {
          return Column(
            children: [
              _SearchFilterHeader(
                searchController: _searchController,
                maxPriceController: _maxPriceController,
                showFilters: _showFilters,
                selectedFacilities: _draftFacilities,
                hasActiveFilters: provider.hasActiveFilters,
                onToggleFilters: () {
                  setState(() {
                    _showFilters = !_showFilters;
                  });
                },
                onToggleFacility: (facility) {
                  setState(() {
                    final next = Set<String>.from(_draftFacilities);
                    if (next.contains(facility)) {
                      next.remove(facility);
                    } else {
                      next.add(facility);
                    }
                    _draftFacilities = next;
                  });
                },
                onApply: _applySearchAndFilters,
                onReset: _resetSearchAndFilters,
              ),
              Expanded(
                child: _buildListBody(provider),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildListBody(KosProvider provider) {
    if (provider.isLoading && provider.kosList.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null && provider.kosList.isEmpty) {
      return _StatusView(
        icon: Icons.wifi_off,
        message: provider.errorMessage!,
        actionLabel: 'Coba Lagi',
        onAction: provider.loadKosList,
      );
    }

    if (provider.kosList.isEmpty && provider.hasActiveFilters) {
      return _StatusView(
        icon: Icons.search_off,
        message: 'Tidak ada kos yang sesuai kriteria',
        actionLabel: 'Reset Filter',
        onAction: _resetSearchAndFilters,
      );
    }

    if (provider.kosList.isEmpty) {
      return _StatusView(
        icon: Icons.home_work_outlined,
        message: 'Belum ada kos tersedia',
        actionLabel: 'Muat Ulang',
        onAction: provider.loadKosList,
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadKosList,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        itemCount: provider.kosList.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          return _KosCard(kos: provider.kosList[index]);
        },
      ),
    );
  }
}

class _SearchFilterHeader extends StatelessWidget {
  final TextEditingController searchController;
  final TextEditingController maxPriceController;
  final bool showFilters;
  final Set<String> selectedFacilities;
  final bool hasActiveFilters;
  final VoidCallback onToggleFilters;
  final ValueChanged<String> onToggleFacility;
  final Future<void> Function() onApply;
  final Future<void> Function() onReset;

  const _SearchFilterHeader({
    required this.searchController,
    required this.maxPriceController,
    required this.showFilters,
    required this.selectedFacilities,
    required this.hasActiveFilters,
    required this.onToggleFilters,
    required this.onToggleFacility,
    required this.onApply,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => onApply(),
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau area kos...',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      tooltip: 'Cari',
                      onPressed: onApply,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onToggleFilters,
                icon: Icon(
                  showFilters ? Icons.expand_less : Icons.tune,
                ),
                label: const Text('Filter'),
              ),
            ],
          ),
          if (showFilters) ...[
            const SizedBox(height: 12),
            TextField(
              controller: maxPriceController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Harga maksimal per bulan (Rp)',
                hintText: 'Contoh: 1500000',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: KosProvider.defaultFacilities.map((facility) {
                return FilterChip(
                  label: Text(facility),
                  selected: selectedFacilities.contains(facility),
                  onSelected: (_) => onToggleFacility(facility),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (hasActiveFilters ||
                    maxPriceController.text.isNotEmpty ||
                    selectedFacilities.isNotEmpty)
                  TextButton(
                    onPressed: onReset,
                    child: const Text('Reset'),
                  ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: onApply,
                  child: const Text('Terapkan'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _KosCard extends StatelessWidget {
  final Kos kos;

  const _KosCard({required this.kos});

  @override
  Widget build(BuildContext context) {
    final facilitiesText = kos.facilities.isEmpty
        ? 'Tidak ada info fasilitas'
        : kos.facilities.join(', ');
    final statusLabel = kos.isAvailable ? 'Tersedia' : 'Penuh';
    final statusColor =
        kos.isAvailable ? Colors.green.shade700 : Colors.red.shade700;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => KosDetailScreen(kosId: kos.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      kos.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      statusLabel,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                kos.area,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                '${formatRupiah(kos.monthlyPrice)} / bulan',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                facilitiesText,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusView extends StatelessWidget {
  final IconData icon;
  final String message;
  final String actionLabel;
  final Future<void> Function() onAction;

  const _StatusView({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';

/// Form tambah/ubah data kos milik Pemilik Kos.
///
/// Jika [existingKos] diisi, beroperasi dalam mode ubah.
class KosFormScreen extends StatefulWidget {
  final Kos? existingKos;

  const KosFormScreen({super.key, this.existingKos});

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  Set<String> _selectedFacilities = {};

  bool get _isEditMode => widget.existingKos != null;

  @override
  void initState() {
    super.initState();
    final kos = widget.existingKos;
    if (kos != null) {
      _nameController.text = kos.name;
      _areaController.text = kos.area;
      _priceController.text = kos.monthlyPrice.toString();
      _descController.text = kos.description;
      _selectedFacilities = Set<String>.from(kos.facilities);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _priceController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _toggleFacility(String facility) {
    setState(() {
      final next = Set<String>.from(_selectedFacilities);
      if (next.contains(facility)) {
        next.remove(facility);
      } else {
        next.add(facility);
      }
      _selectedFacilities = next;
    });
  }

  Future<void> _submit(String ownerId) async {
    if (!_formKey.currentState!.validate()) return;

    final kosProvider = context.read<KosProvider>();
    final data = {
      'owner_id': ownerId,
      'name': _nameController.text.trim(),
      'area': _areaController.text.trim(),
      'monthly_price': int.parse(_priceController.text.trim()),
      'facilities': _selectedFacilities.toList(),
      'is_available': widget.existingKos?.isAvailable ?? true,
      'description': _descController.text.trim(),
    };

    final ok = _isEditMode
        ? await kosProvider.updateKos(widget.existingKos!.id, data)
        : await kosProvider.createKos(data);

    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop(true);
    } else if (kosProvider.crudErrorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(kosProvider.crudErrorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEditMode ? 'Ubah Data Kos' : 'Tambah Kos Baru';

    return Consumer<KosProvider>(
      builder: (context, kosProvider, _) {
        // Ambil ownerId dari luar: diasumsikan tersedia via AuthProvider.
        // Argumen ini diteruskan saat navigasi dari OwnerKosListScreen.
        return _KosFormBody(
          formKey: _formKey,
          nameController: _nameController,
          areaController: _areaController,
          priceController: _priceController,
          descController: _descController,
          selectedFacilities: _selectedFacilities,
          onToggleFacility: _toggleFacility,
          onSubmit: _submit,
          isLoading: kosProvider.isCrudLoading,
          title: title,
        );
      },
    );
  }
}

class _KosFormBody extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController areaController;
  final TextEditingController priceController;
  final TextEditingController descController;
  final Set<String> selectedFacilities;
  final ValueChanged<String> onToggleFacility;
  final Future<void> Function(String ownerId) onSubmit;
  final bool isLoading;
  final String title;

  const _KosFormBody({
    required this.formKey,
    required this.nameController,
    required this.areaController,
    required this.priceController,
    required this.descController,
    required this.selectedFacilities,
    required this.onToggleFacility,
    required this.onSubmit,
    required this.isLoading,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kos *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Nama kos tidak boleh kosong.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: areaController,
                decoration: const InputDecoration(
                  labelText: 'Area / Wilayah *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Area/wilayah tidak boleh kosong.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: priceController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Harga per Bulan (Rp) *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final parsed = int.tryParse(v?.trim() ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Harga harus berupa angka lebih dari 0.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Fasilitas Utama',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: KosProvider.defaultFacilities.map((f) {
                  return FilterChip(
                    label: Text(f),
                    selected: selectedFacilities.contains(f),
                    onSelected: (_) => onToggleFacility(f),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: descController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Keterangan (opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: isLoading
                    ? null
                    : () {
                        final argOwnerId =
                            ModalRoute.of(context)?.settings.arguments
                                as String?;
                        final ownerId = (argOwnerId != null &&
                                argOwnerId.isNotEmpty)
                            ? argOwnerId
                            : (context.read<AuthProvider>().currentUser?.id ??
                                '');
                        onSubmit(ownerId);
                      },
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

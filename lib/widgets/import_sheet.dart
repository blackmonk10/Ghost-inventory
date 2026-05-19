import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../app_dependencies.dart';
import '../models/item_model.dart';
import '../providers/inventory_provider.dart';
import '../repositories/inventory_repository.dart';
import '../services/integration_exception.dart';
import '../theme.dart';

class ImportSheet extends StatefulWidget {
  const ImportSheet({super.key, this.item});

  final ItemModel? item;

  @override
  State<ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<ImportSheet> {
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _conditionController = TextEditingController(text: 'Used');
  final _purchasePriceController = TextEditingController();
  final _currentValueController = TextEditingController();
  final _notesController = TextEditingController();

  Uint8List? _imageBytes;
  String? _imageFileName;
  DateTime _purchaseDate = DateTime.now();
  bool _isIdentifying = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _nameController.text = item.name;
      _categoryController.text = item.category;
      _conditionController.text = item.condition;
      _purchasePriceController.text = _moneyLabel(item.purchasePrice);
      _currentValueController.text = _moneyLabel(item.currentMarketValue);
      _notesController.text = item.notes ?? '';
      _purchaseDate = item.purchaseDate;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _conditionController.dispose();
    _purchasePriceController.dispose();
    _currentValueController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final photo = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
        maxHeight: 1080,
        requestFullMetadata: false,
      );

      if (photo == null) {
        return;
      }

      final bytes = await photo.readAsBytes();
      if (!mounted) {
        return;
      }

      setState(() {
        _imageBytes = bytes;
        _imageFileName = _fileName(photo.path);
      });
      await _identifyPhoto(bytes, _imageFileName!);
    } catch (error) {
      if (mounted) {
        _showMessage(_friendlyError(error));
      }
    }
  }

  Future<void> _identifyPhoto(Uint8List bytes, String fileName) async {
    setState(() => _isIdentifying = true);
    try {
      final result = await context
          .read<AppDependencies>()
          .photoIdentificationService
          .identifyItemPhoto(imageBytes: bytes, fileName: fileName);
      if (!mounted || !result.configured || !result.hasSuggestion) {
        return;
      }

      setState(() {
        if (_nameController.text.trim().isEmpty && result.name != null) {
          _nameController.text = result.name!;
        }
        if (_categoryController.text.trim().isEmpty &&
            result.category != null) {
          _categoryController.text = result.category!;
        }
        if (_conditionController.text.trim().isEmpty &&
            result.condition != null) {
          _conditionController.text = result.condition!;
        }
      });
    } catch (_) {
      // Photo identification is optional; manual entry remains the source of truth.
    } finally {
      if (mounted) {
        setState(() => _isIdentifying = false);
      }
    }
  }

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _purchaseDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() => _purchaseDate = picked);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final purchasePrice = _money(_purchasePriceController.text);
    final currentValue = _money(_currentValueController.text);
    final input = ItemInput(
      name: _nameController.text,
      category: _categoryController.text,
      condition: _conditionController.text,
      purchasePrice: purchasePrice,
      currentMarketValue: currentValue,
      purchaseDate: _purchaseDate,
      notes: _notesController.text,
      imageBytes: _imageBytes,
      imageFileName: _imageFileName,
    );

    try {
      final provider = context.read<InventoryProvider>();
      final existing = widget.item;
      final item = existing == null
          ? await provider.addItem(input)
          : await provider.updateItemFromInput(existing, input);

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop();
      _showMessage('${item.name} ${_isEditing ? 'updated' : 'added'}');
    } catch (error) {
      if (mounted) {
        _showMessage(_friendlyError(error));
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<InventoryProvider>(
      builder: (context, inventory, _) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEditing ? 'Edit item' : 'Add item',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (inventory.isImporting)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        ),
                      if (!inventory.isImporting && _isIdentifying)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _PhotoPicker(
                    imageBytes: _imageBytes,
                    onCamera: inventory.isImporting
                        ? null
                        : () => _pickPhoto(ImageSource.camera),
                    onGallery: inventory.isImporting
                        ? null
                        : () => _pickPhoto(ImageSource.gallery),
                  ),
                  const SizedBox(height: 14),
                  _TextField(
                    controller: _nameController,
                    label: 'Item name',
                    icon: Icons.inventory_2_outlined,
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _TextField(
                          controller: _categoryController,
                          label: 'Category',
                          icon: Icons.category_outlined,
                          validator: _required,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _TextField(
                          controller: _conditionController,
                          label: 'Condition',
                          icon: Icons.verified_outlined,
                          validator: _required,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _TextField(
                          controller: _purchasePriceController,
                          label: 'Paid',
                          icon: Icons.payments_outlined,
                          keyboardType: TextInputType.number,
                          validator: _moneyValidator,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _TextField(
                          controller: _currentValueController,
                          label: 'Current value',
                          icon: Icons.trending_up_outlined,
                          keyboardType: TextInputType.number,
                          validator: _moneyValidator,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _chooseDate,
                    icon: const Icon(Icons.event_outlined),
                    label: Text('Purchased ${_dateLabel(_purchaseDate)}'),
                  ),
                  const SizedBox(height: 12),
                  _TextField(
                    controller: _notesController,
                    label: 'Notes',
                    icon: Icons.notes_outlined,
                    maxLines: 2,
                  ),
                  if (inventory.lastImportError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      inventory.lastImportError!,
                      style: const TextStyle(
                        color: AppTheme.danger,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: inventory.isImporting ? null : _save,
                      icon: Icon(_isEditing ? Icons.save_outlined : Icons.add),
                      label: Text(_isEditing ? 'Update item' : 'Save item'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.imageBytes,
    required this.onCamera,
    required this.onGallery,
  });

  final Uint8List? imageBytes;
  final VoidCallback? onCamera;
  final VoidCallback? onGallery;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = imageBytes != null;
    
    return Container(
      decoration: AppTheme.cardDecoration(radius: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: hasPhoto 
                ? Colors.transparent 
                : AppTheme.softGreen.withValues(alpha: 0.12),
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: hasPhoto
                    ? Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.memory(
                            imageBytes!,
                            width: 140,
                            height: 140,
                            fit: BoxFit.cover,
                          ),
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryTeal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ],
                      )
                    : Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          color: AppTheme.softGreen.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.softGreen.withValues(alpha: 0.4),
                            width: 2,
                            strokeAlign: BorderSide.strokeAlignOutside,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.image_outlined,
                              color: AppTheme.primaryTeal,
                              size: 40,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add photo',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onCamera,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Camera'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onGallery,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.validator,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }
}

String? _required(String? value) {
  return (value ?? '').trim().isEmpty ? 'Required' : null;
}

String? _moneyValidator(String? value) {
  if (_money(value ?? '') < 0) {
    return 'Enter a value';
  }

  return null;
}

double _money(String value) {
  return double.tryParse(
        value.replaceAll(',', '').replaceAll('\$', '').trim(),
      ) ??
      -1;
}

String _fileName(String path) {
  final slash = path.lastIndexOf(RegExp(r'[\\/]'));
  final name = slash == -1 ? path : path.substring(slash + 1);
  
  // Ensure file has an image extension
  if (!name.toLowerCase().endsWith('.jpg') && 
      !name.toLowerCase().endsWith('.jpeg') &&
      !name.toLowerCase().endsWith('.png') &&
      !name.toLowerCase().endsWith('.gif')) {
    return '$name.jpg';
  }
  return name;
}

String _dateLabel(DateTime value) {
  return '${value.month}/${value.day}/${value.year}';
}

String _moneyLabel(double value) {
  return value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(2);
}

String _friendlyError(Object error) {
  if (error is IntegrationException) {
    return error.message;
  }

  return error.toString();
}

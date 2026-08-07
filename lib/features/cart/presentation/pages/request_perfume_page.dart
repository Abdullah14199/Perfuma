import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../injection_container.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../products/domain/entities/product_entity.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_event.dart';

/// Lets the user request a perfume that is not in the store: a photo of the
/// bottle, its name, and a volume (50ml / 100ml). The request is saved to
/// Firestore and added to the cart as a normal item so the whole checkout
/// flow (promo, delivery, WhatsApp) works unchanged.
class RequestPerfumePage extends StatefulWidget {
  const RequestPerfumePage({super.key});

  @override
  State<RequestPerfumePage> createState() => _RequestPerfumePageState();
}

class _RequestPerfumePageState extends State<RequestPerfumePage> {
  static const _prices = {'50ml': 500.0, '100ml': 850.0};

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _picker = ImagePicker();

  XFile? _photo;
  String _volume = '50ml';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _restoreLostPhoto();
  }

  // Android may kill the app while the camera/gallery is open. On restart,
  // image_picker can recover the photo that was taken — restore it here so
  // the user doesn't lose their capture.
  Future<void> _restoreLostPhoto() async {
    try {
      final response = await _picker.retrieveLostData();
      if (!response.isEmpty && response.file != null && mounted) {
        setState(() => _photo = response.file);
      }
    } catch (_) {
      // No lost data to restore.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined,
                  color: AppColors.primary),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppColors.primary),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null) return;

    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 700,
      imageQuality: 40,
    );
    if (picked != null && mounted) {
      setState(() => _photo = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please add a photo of the perfume bottle 📸')),
      );
      return;
    }

    setState(() => _submitting = true);
    final name = _nameController.text.trim();
    final price = _prices[_volume]!;
    var requestId = const Uuid().v4();

    // Save the request (with the photo) so the shop team can review it.
    // If the write fails (offline / rules) the item still goes to the cart —
    // the team will ask for the photo on WhatsApp instead.
    try {
      final authState = context.read<AuthBloc>().state;
      final bytes = await _photo!.readAsBytes();
      final doc = await sl<FirebaseFirestore>().collection('customRequests').add({
        'name': name,
        'volume': _volume,
        'price': price,
        'photoBase64': base64Encode(bytes),
        'userId':
            authState is AuthAuthenticated ? authState.user.uid : 'guest',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      requestId = doc.id;
    } catch (_) {
      // Non-fatal — continue with the cart flow.
    }

    if (!mounted) return;

    final requestProduct = ProductEntity(
      id: 'custom_$requestId',
      name: 'Requested: $name',
      description:
          'Custom perfume request ($_volume). Availability and final price will be confirmed by our team.',
      price: price,
      // Local file path — CartItemWidget renders non-http paths with Image.file
      imageUrl: _photo!.path,
      category: 'Custom Request',
      brand: 'Special Order',
      volume: _volume,
      inStock: true,
    );

    context.read<CartBloc>().add(AddToCart(product: requestProduct));
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"$name" added to cart as a special request ✅'),
        duration: const Duration(seconds: 2),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Request a Perfume')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Can't find your perfume?", style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Send us a photo of the bottle and we will get it for you.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 20),

              // Photo
              Center(
                child: Semantics(
                  identifier: 'add_photo_btn',
                  button: true,
                  child: GestureDetector(
                  onTap: _pickPhoto,
                  child: Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _photo != null
                            ? AppColors.primary
                            : AppColors.border,
                        width: _photo != null ? 1.5 : 1,
                      ),
                    ),
                    child: _photo != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.file(
                              File(_photo!.path),
                              fit: BoxFit.cover,
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_a_photo_outlined,
                                  size: 36, color: AppColors.primary),
                              const SizedBox(height: 8),
                              Text('Add bottle photo',
                                  style: textTheme.bodySmall),
                            ],
                          ),
                  ),
                ),
                ),
              ),
              if (_photo != null)
                Center(
                  child: TextButton(
                    onPressed: _pickPhoto,
                    child: const Text('Change photo'),
                  ),
                ),
              const SizedBox(height: 16),

              // Name
              Semantics(
                identifier: 'request_name_field',
                textField: true,
                child: TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Perfume name',
                    hintText: 'e.g. Bleu de Chanel',
                    prefixIcon: Icon(Icons.spa_outlined, size: 20),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please write the perfume name'
                      : null,
                ),
              ),
              const SizedBox(height: 20),

              // Volume
              Text('Volume', style: textTheme.titleSmall),
              const SizedBox(height: 10),
              Row(
                children: _prices.entries.map((e) {
                  final selected = _volume == e.key;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _volume = e.key),
                      child: Container(
                        margin:
                            EdgeInsets.only(right: e.key == '50ml' ? 10 : 0),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.surfaceVariant
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.divider,
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              e.key,
                              style: textTheme.titleSmall?.copyWith(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'LE ${e.value.toStringAsFixed(0)}',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Price note
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline,
                        color: AppColors.warning, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'The shown price is our standard price. Our team will confirm availability and the final price with you on WhatsApp.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: Semantics(
                  identifier: 'submit_request_btn',
                  button: true,
                  child: ElevatedButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.white),
                          )
                        : const Icon(Icons.shopping_bag_outlined),
                    label: const Text('ADD REQUEST TO CART'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../models/user.dart';
import '../../../providers/auth_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/image_utils.dart';
import '../../../validations/profile_validators.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';

class EditProfileSheet extends StatefulWidget {
  final User user;

  const EditProfileSheet({super.key, required this.user});

  static Future<void> show(BuildContext context, {required User user}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => EditProfileSheet(user: user),
    );
  }

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final _passwordController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;
  Uint8List? _selectedFotoBytes;
  String? _selectedFotoFilename;
  String? _selectedFotoMimeType;

  static const int _maxPhotoBytes = 2 * 1024 * 1024;
  static const Set<String> _allowedExtensions = {'.jpg', '.jpeg', '.png', '.webp'};

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _emailController = TextEditingController(text: widget.user.email);
    _phoneController = TextEditingController(text: widget.user.phone);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (picked == null) return;

      final filename = picked.name.isNotEmpty ? picked.name : 'profile.jpg';
      final lowerName = filename.toLowerCase();
      final hasValidExt = _allowedExtensions.any(lowerName.endsWith);
      final mime = picked.mimeType?.toLowerCase();
      final hasValidMime = mime == null ||
          mime == 'image/jpeg' ||
          mime == 'image/png' ||
          mime == 'image/webp';

      if (!hasValidExt || !hasValidMime) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Format foto harus JPG, PNG, atau WEBP';
          });
        }
        return;
      }

      final bytes = await picked.readAsBytes();
      if (bytes.length > _maxPhotoBytes) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Ukuran foto maksimal 2MB';
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _selectedFotoBytes = bytes;
          _selectedFotoFilename = filename;
          _selectedFotoMimeType = mime;
          _errorMessage = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal memilih foto profil';
        });
      }
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final authProvider = context.read<AuthProvider>();
    final newPassword = _passwordController.text.trim();

    final success = await authProvider.updateProfile(
      nama: _nameController.text.trim(),
      email: _emailController.text.trim(),
      telepon: _phoneController.text.trim(),
      password: newPassword.isNotEmpty ? newPassword : null,
      fotoBytes: _selectedFotoBytes,
      fotoFilename: _selectedFotoFilename,
      fotoMimeType: _selectedFotoMimeType,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil berhasil diperbarui!'),
            backgroundColor: AppColors.success,
          ),
        );
      } else {
        setState(() {
          _errorMessage = authProvider.errorMessage ?? 'Gagal memperbarui profil';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              const Text(
                'Edit Informasi Profil',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.charcoalDark,
                ),
              ),
              const SizedBox(height: 16),

              Center(
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: ImageUtils.getAvatarColor(widget.user.name).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: ImageUtils.getAvatarColor(widget.user.name).withValues(alpha: 0.4),
                          width: 2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      alignment: Alignment.center,
                      child: _selectedFotoBytes != null
                          ? Image.memory(
                              _selectedFotoBytes!,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                            )
                          : (widget.user.foto != null && widget.user.foto!.trim().isNotEmpty)
                              ? Image.network(
                                  widget.user.foto!,
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Text(
                                    ImageUtils.getInitials(widget.user.name),
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: ImageUtils.getAvatarColor(widget.user.name),
                                    ),
                                  ),
                                )
                              : Text(
                                  ImageUtils.getInitials(widget.user.name),
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: ImageUtils.getAvatarColor(widget.user.name),
                                  ),
                                ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _isSubmitting ? null : () => _pickPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 16),
                          label: const Text('Galeri', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.charcoalDark,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _isSubmitting ? null : () => _pickPhoto(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined, size: 16),
                          label: const Text('Kamera', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.charcoalDark,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                        ),
                        if (_selectedFotoBytes != null)
                          TextButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => setState(() {
                                      _selectedFotoBytes = null;
                                      _selectedFotoFilename = null;
                                      _selectedFotoMimeType = null;
                                    }),
                            child: const Text(
                              'Batalkan',
                              style: TextStyle(fontSize: 12, color: AppColors.danger),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Format JPG, PNG, atau WEBP (maks. 2MB)',
                      style: TextStyle(fontSize: 11, color: AppColors.charcoalMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.danger, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(fontSize: 12, color: AppColors.danger),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              AppTextField(
                labelText: 'Nama Lengkap',
                hintText: 'Masukkan nama lengkap',
                controller: _nameController,
                prefixIcon: const Icon(Icons.person_outline, size: 20),
                validator: ProfileValidators.validateNama,
              ),
              const SizedBox(height: 14),

              AppTextField(
                labelText: 'Alamat Email',
                hintText: 'contoh@domain.com',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: const Icon(Icons.email_outlined, size: 20),
                validator: ProfileValidators.validateEmail,
              ),
              const SizedBox(height: 14),

              AppTextField(
                labelText: 'Nomor Telepon / WhatsApp',
                hintText: '08123456789',
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                validator: ProfileValidators.validateTelepon,
              ),
              const SizedBox(height: 14),

              AppTextField(
                labelText: 'Kata Sandi Baru (Opsional)',
                hintText: 'Kosongkan jika tidak ingin mengubah',
                controller: _passwordController,
                obscureText: true,
                prefixIcon: const Icon(Icons.lock_outline, size: 20),
                validator: ProfileValidators.validateNewPassword,
              ),
              const SizedBox(height: 24),

              AppButton(
                text: 'Simpan Perubahan',
                isLoading: _isSubmitting,
                isFullWidth: true,
                icon: const Icon(Icons.save_outlined, size: 18),
                onPressed: _handleSave,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

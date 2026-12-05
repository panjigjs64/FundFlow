import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_icon_box.dart';

/// Avatar profil yang bisa diklik untuk mengganti foto.
class ProfileAvatar extends StatelessWidget {
  final double radius;
  final bool editable;

  const ProfileAvatar({super.key, this.radius = 40, this.editable = true});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final foto = user?.fotoBase64;

    ImageProvider? image;
    if (foto != null && foto.isNotEmpty) {
      try {
        image = MemoryImage(base64Decode(foto));
      } catch (_) {
        image = null;
      }
    }

    final avatar = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primaryGreen.withValues(alpha: 0.2),
      backgroundImage: image,
      child: image == null
          ? Icon(Icons.person_rounded, size: radius * 1.2, color: AppColors.primaryGreen)
          : null,
    );

    if (!editable) return avatar;

    return GestureDetector(
      onTap: () => ProfilePhoto.showOptions(context),
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryGreen, width: 2.5),
            ),
            child: avatar,
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.card(context), width: 2),
              ),
              child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Logika memilih / mengganti / menghapus foto profil.
class ProfilePhoto {
  ProfilePhoto._();

  static final ImagePicker _picker = ImagePicker();

  static Future<void> showOptions(BuildContext context) async {
    final hasPhoto =
        (context.read<AuthProvider>().currentUser?.fotoBase64 ?? '').isNotEmpty;

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: AppColors.border(ctx),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Foto Profil',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text(ctx))),
                ),
              ),
              _option(ctx, Icons.photo_library_rounded, AppIcons.blue, 'Pilih dari galeri', 'gallery'),
              _option(ctx, Icons.photo_camera_rounded, AppColors.primaryGreen, 'Ambil foto', 'camera'),
              if (hasPhoto)
                _option(ctx, Icons.delete_outline_rounded, AppColors.dangerRed, 'Hapus foto', 'remove'),
            ],
          ),
        ),
      ),
    );

    if (choice == null || !context.mounted) return;
    if (choice == 'remove') {
      await context.read<AuthProvider>().updateProfile(hapusFoto: true);
      return;
    }
    await _pick(context, choice == 'camera' ? ImageSource.camera : ImageSource.gallery);
  }

  static Widget _option(BuildContext ctx, IconData icon, Color color, String label, String value) {
    return ListTile(
      leading: AppIconBox(icon: icon, color: color, size: 38, radius: 11),
      title: Text(label, style: TextStyle(color: AppColors.text(ctx), fontWeight: FontWeight.w600)),
      onTap: () => Navigator.pop(ctx, value),
    );
  }

  static Future<void> _pick(BuildContext context, ImageSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    final auth = context.read<AuthProvider>();
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (file == null) return; // dibatalkan user
      final Uint8List bytes = await file.readAsBytes();
      await auth.updateProfile(fotoBase64: base64Encode(bytes));
      messenger.showSnackBar(const SnackBar(
        content: Text('Foto profil diperbarui'),
        backgroundColor: AppColors.primaryGreen,
      ));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Tidak bisa membuka foto. Periksa izin galeri/kamera.'),
      ));
    }
  }
}

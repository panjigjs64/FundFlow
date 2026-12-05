import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/simulation_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/export_service.dart';
import '../../services/pdf_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../widgets/app_icon_box.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/profile_avatar.dart';
import '../login_page.dart';
import '../edit_profile_page.dart';
import '../main_nav_page.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _isExporting = false;

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar Akun'),
        content: const Text('Yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerRed),
            child: const Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      if (!mounted) return;
      context.read<SimulationProvider>().clearMemory();
      await context.read<AuthProvider>().logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (route) => false);
    }
  }

  void _handleExportCSV() async {
    setState(() => _isExporting = true);
    try {
      await ExportService.exportCSV(context.read<SimulationProvider>().state);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal export: $e'), backgroundColor: AppColors.dangerRed),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  // ===== FUNGSI DOWNLOAD PDF =====
  Future<void> _handleExportPDF() async {
    final sim = context.read<SimulationProvider>();
    if (sim.isOff && sim.state.transaksiList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada data simulasi untuk direkap.')),
      );
      return;
    }
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      await PdfService.exportRekap(
          sim.state, context.read<AuthProvider>().currentUser);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF: $e'), backgroundColor: AppColors.dangerRed),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  // ===== FUNGSI RESET SIMULASI =====
  void _handleReset() async {
    if (context.read<SimulationProvider>().isOff &&
        context.read<SimulationProvider>().state.transaksiList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada simulasi yang bisa di-reset.')),
      );
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Simulasi'),
        content: const Text('Yakin ingin menghapus seluruh data simulasi ini? Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false), 
            child: const Text('Batal')
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true), 
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerRed),
            child: const Text('Ya, Reset', style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      if (!mounted) return;
      // Panggil fungsi reset dari provider
      await context.read<SimulationProvider>().reset();

      if (mounted) {
        NavController.goTo(NavController.beranda);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Simulasi berhasil di-reset! Silakan mulai dari awal.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: AppLogo(size: 32, showName: true),
              ),
              const SizedBox(height: 16),
              // KARTU PROFIL ATAS
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  children: [
                    const ProfileAvatar(radius: 40),
                    const SizedBox(height: 12),
                    Text(
                      user?.nama ?? 'Nama User',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.email ?? 'email@upi.edu',
                      style: TextStyle(fontSize: 12, color: AppColors.textSub(context)),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfilePage())),
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Edit Profil'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryGreen,
                        side: const BorderSide(color: AppColors.primaryGreen),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // MENU LIST
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  children: [
                    _menuItem(Icons.person_rounded, AppIcons.blue, 'Informasi Akun'),
                    _menuItem(Icons.palette_rounded, AppIcons.purple, 'Tema Aplikasi', trailing: Switch(
                      value: theme.isDark,
                      onChanged: (v) => theme.toggle(v),
                      activeColor: AppColors.primaryGreen,
                      activeTrackColor: AppColors.primaryGreen.withValues(alpha: 0.5),
                    )),
                    _menuItem(Icons.language_rounded, AppColors.deepTeal, 'Bahasa', trailing: Text('Indonesia', style: TextStyle(color: AppColors.textSub(context), fontSize: 12))),
                    _menuItem(Icons.download_rounded, AppColors.primaryGreen, 'Export Laporan CSV', onTap: _handleExportCSV, 
                      trailing: _isExporting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : null
                    ),
                    _menuItem(Icons.picture_as_pdf_rounded, AppColors.dangerRed, 'Download PDF (Rekap)', onTap: _handleExportPDF,
                      trailing: _isExporting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : null),
                    _menuItem(Icons.restart_alt_rounded, AppColors.orange, 'Reset Simulasi', onTap: _handleReset), // Tombol Reset
                    _menuItem(Icons.help_rounded, AppIcons.slate, 'Pusat Bantuan'),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // TOMBOL KELUAR
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _logout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.dangerRed.withValues(alpha: 0.1),
                    foregroundColor: AppColors.dangerRed,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Keluar Akun', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
              Text('FundFlow v1.0.0', style: TextStyle(fontSize: 10, color: AppColors.textSub(context))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuItem(IconData icon, Color color, String title, {VoidCallback? onTap, Widget? trailing}) {
    return ListTile(
      onTap: onTap,
      leading: AppIconBox(icon: icon, color: color, size: 38, radius: 11),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      trailing: trailing ?? Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textSub(context)),
      shape: Border(bottom: BorderSide(color: AppColors.surface(context), width: 1)),
    );
  }
}
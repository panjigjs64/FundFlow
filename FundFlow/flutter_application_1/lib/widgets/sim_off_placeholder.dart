import 'package:flutter/material.dart';
import '../pages/setup_simulation_page.dart';
import '../theme/app_colors.dart';
import 'app_icon_box.dart';
import 'app_logo.dart';

/// Tampilan tab (Transaksi / Target / Insight) saat simulasi belum dimulai.
/// User tetap diarahkan untuk menekan "Mulai Simulasi".
class SimOffPlaceholder extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const SimOffPlaceholder({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.card(context),
      appBar: AppBar(
        leadingWidth: 56,
        centerTitle: false,
        leading: const AppBarLogo(),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.card(context),
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/images/fany_mascot.png', height: 150, fit: BoxFit.contain),
              const SizedBox(height: 16),
              AppIconBox(icon: icon, color: color, size: 56, radius: 16),
              const SizedBox(height: 14),
              Text('$title belum terbuka',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.text(context))),
              const SizedBox(height: 6),
              Text(description,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSub(context))),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const SetupSimulationPage())),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Mulai Simulasi', style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

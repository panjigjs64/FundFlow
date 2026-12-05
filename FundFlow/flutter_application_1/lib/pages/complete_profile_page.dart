import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_textfield.dart';
import '../widgets/gradient_background.dart';
import 'register_success_page.dart';

class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({super.key});

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  final _institusi = TextEditingController();
  final _tingkat = TextEditingController();
  final _tahun = TextEditingController();
  final _telepon = TextEditingController();

  Future<void> _selesai() async {
    await context.read<AuthProvider>().updateProfile(
          institusi: _institusi.text,
          tingkat: _tingkat.text,
          tahunLulus: _tahun.text,
          nomorTelepon: _telepon.text,
        );
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegisterSuccessPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primaryGreen,
                            AppColors.primaryBlue,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Lengkapi Profil',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Isi detail akademik dan kontakmu di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSub(context)),
                    ),
                    const SizedBox(height: 20),
                    CustomTextField(
                      label: 'Nama Institusi',
                      hint: 'Contoh: Universitas',
                      controller: _institusi,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      label: 'Tingkat',
                      hint: 'Contoh: S1/A1/D3/D4',
                      controller: _tingkat,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      label: 'Tahun Lulus',
                      hint: 'Contoh: 2026',
                      controller: _tahun,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      label: 'Nomor Telepon',
                      hint: 'Contoh: +62 812-xxxx-xxxx',
                      controller: _telepon,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 20),
                    CustomButton(label: 'Selesai', onPressed: _selesai),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
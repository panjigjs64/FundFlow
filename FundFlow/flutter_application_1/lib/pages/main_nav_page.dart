import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/simulation_provider.dart';
import '../theme/app_colors.dart';
import 'tabs/dashboard_tab.dart';
import 'tabs/transaksi_tab.dart';
import 'tabs/goals_tab.dart';
import 'tabs/insight_tab.dart';
import 'tabs/profile_tab.dart';

/// Kontrol tab aktif, agar halaman lain (mis. tombol aksi cepat di dashboard)
/// bisa berpindah tab.
class NavController {
  NavController._();
  static const int beranda = 0, transaksi = 1, target = 2, insight = 3, profil = 4;
  static final ValueNotifier<int> index = ValueNotifier<int>(0);
  static void goTo(int i) => index.value = i;
}

class MainNavPage extends StatefulWidget {
  const MainNavPage({super.key});

  @override
  State<MainNavPage> createState() => _MainNavPageState();
}

class _MainNavPageState extends State<MainNavPage> {
  final List<Widget> _pages = const [
    DashboardTab(),
    TransaksiTab(),
    GoalsTab(),
    InsightTab(),
    ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    NavController.index.value = 0;
    // Pastikan data simulasi milik user yang sedang login sudah dimuat.
    // (Alur "daftar akun baru" sebelumnya tidak memuatnya, sehingga reset &
    // penyimpanan simulasi tidak berjalan.)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final sim = context.read<SimulationProvider>();
      final user = context.read<AuthProvider>().currentUser;
      if (user != null && sim.userId != user.id) {
        sim.clearMemory();
        await sim.loadForUser(user.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: NavController.index,
      builder: (context, current, _) => Scaffold(
        body: _pages[current],
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.card(context),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, -2))],
          ),
          child: SafeArea(
            child: SizedBox(
              height: 64,
              child: Row(
                children: [
                  _navItem(current, Icons.home_rounded, 'Beranda', 0),
                  _navItem(current, Icons.receipt_long_rounded, 'Transaksi', 1),
                  _navItem(current, Icons.flag_rounded, 'Target', 2),
                  _navItem(current, Icons.pie_chart_rounded, 'Insight', 3),
                  _navItem(current, Icons.person_rounded, 'Profil', 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int current, IconData icon, String label, int index) {
    final isActive = current == index;
    final color = isActive ? AppColors.primaryGreen : AppColors.textSub(context);
    return Expanded(
      child: InkWell(
        onTap: () => NavController.goTo(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primaryGreen.withValues(alpha: 0.14) : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    color: color)),
          ],
        ),
      ),
    );
  }
}

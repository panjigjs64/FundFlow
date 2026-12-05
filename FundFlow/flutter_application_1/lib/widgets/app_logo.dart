import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Logo FundFlow untuk pojok kiri atas tiap tab.
/// [showName] = true menampilkan tulisan "FundFlow" di samping logo.
class AppLogo extends StatelessWidget {
  final double size;
  final bool showName;

  const AppLogo({super.key, this.size = 30, this.showName = false});

  @override
  Widget build(BuildContext context) {
    final logo = Image.asset(
      'assets/images/logo_fundflow.png',
      height: size,
      width: size,
      fit: BoxFit.contain,
    );
    if (!showName) return logo;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        logo,
        const SizedBox(width: 8),
        Text('FundFlow',
            style: TextStyle(
              fontSize: size * 0.58,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
              color: AppColors.isDark(context)
                  ? AppColors.primaryGreen
                  : AppColors.deepTeal,
            )),
      ],
    );
  }
}

/// Leading standar AppBar: logo di pojok kiri.
class AppBarLogo extends StatelessWidget {
  const AppBarLogo({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(left: 16),
        child: Center(child: AppLogo(size: 30)),
      );
}

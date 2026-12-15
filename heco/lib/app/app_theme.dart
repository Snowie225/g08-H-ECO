import 'package:flutter/material.dart';

import 'app_colors.dart';

ThemeData criarTema() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'IBM Plex Sans',
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.title,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: AppColors.title,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.softGreen,
      labelTextStyle: WidgetStateProperty.resolveWith((estados) {
        final ativo = estados.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: ativo ? FontWeight.w700 : FontWeight.w500,
          color: ativo ? AppColors.primary : AppColors.textSecondary,
        );
      }),
    ),
  );
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app_theme.dart';
import 'app/chaves.dart';
import 'screens/auth_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'services/api_service.dart';
import 'services/fila_offline.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [],
    );
  }
  final sessaoIniciada = await Api.restaurarSessao();
  runApp(Heco(sessaoIniciada: sessaoIniciada));
  FilaOffline.enviar();
}

class Heco extends StatelessWidget {
  final bool sessaoIniciada;
  const Heco({super.key, required this.sessaoIniciada});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'H-eco',
      theme: criarTema(),
      scaffoldMessengerKey: mensageiroGlobal,
      navigatorKey: navegadorGlobal,
      home: sessaoIniciada ? const MainNavigationScreen() : const AuthScreen(),
    );
  }
}

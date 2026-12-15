import 'dart:async';

import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/fila_offline.dart';
import 'history_view.dart';
import 'mapa_screen.dart';
import 'profile_view.dart';
import 'recolha_view.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with WidgetsBindingObserver {
  int _indice = 0;
  Timer? _temporizador;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _temporizador = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _enviarFila(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _enviarFila());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _temporizador?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) _enviarFila();
  }

  Future<void> _enviarFila() async {
    final enviados = await FilaOffline.enviar();
    final avisos = await FilaOffline.lerAvisos();
    if (!mounted) return;
    final mensageiro = ScaffoldMessenger.of(context);
    if (enviados > 0) {
      mensageiro.showSnackBar(
        SnackBar(
          content: Text(
            enviados == 1
                ? 'O reporte guardado sem rede foi enviado.'
                : '$enviados reportes guardados sem rede foram enviados.',
          ),
        ),
      );
    }
    for (final aviso in avisos) {
      mensageiro.showSnackBar(SnackBar(content: Text(aviso)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fazRecolha = Api.utilizador?.fazRecolha ?? false;

    final paginas = [
      const MapaScreen(),
      fazRecolha ? const RecolhaView() : const HistoryView(),
      const ProfileView(),
    ];

    return Scaffold(
      body: paginas[_indice],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (indice) => setState(() => _indice = indice),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.map_outlined),
            label: 'Mapa',
          ),
          NavigationDestination(
            icon: ValueListenableBuilder<int>(
              valueListenable: FilaOffline.quantidade,
              builder: (context, pendentes, _) => Badge(
                isLabelVisible: !fazRecolha && pendentes > 0,
                label: Text('$pendentes'),
                child: Icon(
                  fazRecolha ? Icons.local_shipping_outlined : Icons.history,
                ),
              ),
            ),
            label: fazRecolha ? 'Recolha' : 'Histórico',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

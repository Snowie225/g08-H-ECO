import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app_colors.dart';
import '../app/chaves.dart';
import '../services/api_service.dart';
import '../services/fila_offline.dart';
import 'auth_screen.dart';

class PrivacidadeScreen extends StatefulWidget {
  const PrivacidadeScreen({super.key});

  @override
  State<PrivacidadeScreen> createState() => _PrivacidadeScreenState();
}

class _PrivacidadeScreenState extends State<PrivacidadeScreen> {
  bool _mostrarLocalizacao = true;
  bool _guardarSessao = true;
  bool _aCarregar = true;

  @override
  void initState() {
    super.initState();
    _carregarDefinicoes();
  }

  Future<void> _carregarDefinicoes() async {
    final preferencias = await SharedPreferences.getInstance();
    final mostrar = preferencias.getBool('mostrar_localizacao_mapa') ?? true;
    final guardar = await Api.guardarSessaoAtiva();
    if (!mounted) return;
    setState(() {
      _mostrarLocalizacao = mostrar;
      _guardarSessao = guardar;
      _aCarregar = false;
    });
  }

  Future<void> _alterarLocalizacao(bool valor) async {
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.setBool('mostrar_localizacao_mapa', valor);
    if (!mounted) return;
    setState(() => _mostrarLocalizacao = valor);
  }

  Future<void> _alterarSessao(bool valor) async {
    await Api.definirGuardarSessao(valor);
    if (!mounted) return;
    setState(() => _guardarSessao = valor);
  }

  Future<void> _limparDados() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Limpar dados locais?'),
        content: const Text(
          'A sessão, as preferências e os reportes guardados para enviar serão apagados deste dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: const Text('Limpar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    await Api.limparDadosLocais();
    await FilaOffline.limpar();
    if (!mounted) return;
    navegadorGlobal.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (rota) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacidade')),
      body: _aCarregar
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Escolha o que fica guardado neste dispositivo.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: _mostrarLocalizacao,
                        onChanged: _alterarLocalizacao,
                        title: const Text('Mostrar a minha localização no mapa'),
                        subtitle: const Text(
                          'Desligue para não mostrar a sua posição no mapa.',
                        ),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        value: _guardarSessao,
                        onChanged: _alterarSessao,
                        title: const Text('Guardar sessão neste dispositivo'),
                        subtitle: const Text(
                          'Desligue para ter de iniciar sessão sempre que abrir a aplicação.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: _limparDados,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Limpar dados locais'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD6554F),
                    side: const BorderSide(color: Color(0xFFD6554F)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ],
            ),
    );
  }
}

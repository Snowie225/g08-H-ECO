import 'package:flutter/material.dart';

import '../app/app_colors.dart';
import '../services/api_service.dart';
import '../services/fila_offline.dart';
import '../widgets/botao_principal.dart';
import 'main_navigation_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLogin = true;
  bool _aCarregar = false;
  String? _erro;
  final _nomeController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _abrirAplicacao() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
    );
  }

  Future<void> _submeter() async {
    final nome = _nomeController.text.trim();
    final email = _emailController.text.trim();
    final palavraPasse = _passwordController.text;

    if (email.isEmpty || palavraPasse.isEmpty || (!isLogin && nome.isEmpty)) {
      setState(() => _erro = 'Preencha todos os campos.');
      return;
    }
    if (!isLogin && palavraPasse.length < 8) {
      setState(
        () => _erro = 'A palavra-passe deve ter pelo menos 8 caracteres.',
      );
      return;
    }

    setState(() {
      _aCarregar = true;
      _erro = null;
    });

    try {
      if (isLogin) {
        await Api.entrar(email, palavraPasse);
      } else {
        await Api.registar(nome, email, palavraPasse);
      }
      FilaOffline.enviar();
      if (mounted) _abrirAplicacao();
    } on ApiException catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  Future<void> _continuarSemConta() async {
    await Api.terminarSessao();
    if (mounted) _abrirAplicacao();
  }

  Widget _separador(String texto, bool ativo) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          isLogin = texto == 'Entrar';
          _erro = null;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: ativo ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            texto,
            style: TextStyle(
              color: ativo ? AppColors.primary : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _campo(
    String titulo,
    TextEditingController controller,
    IconData icone,
    String dica, {
    bool escondido = false,
    TextInputType? teclado,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            color: AppColors.label,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: escondido,
          keyboardType: teclado,
          decoration: InputDecoration(
            prefixIcon: Icon(icone, color: AppColors.textSecondary),
            hintText: dica,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.eco, color: Colors.white, size: 36),
              ),
              const SizedBox(height: 16),
              const Text(
                'H-eco',
                style: TextStyle(
                  color: AppColors.title,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Reporte o estado dos contentores da sua zona',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
              ),
              const SizedBox(height: 32),
              Container(
                height: 48,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.softGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _separador('Entrar', isLogin),
                    _separador('Criar conta', !isLogin),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (!isLogin)
                _campo(
                  'Nome',
                  _nomeController,
                  Icons.person_outline,
                  'O seu nome',
                ),
              _campo(
                'Email',
                _emailController,
                Icons.email_outlined,
                'O seu email',
                teclado: TextInputType.emailAddress,
              ),
              _campo(
                'Palavra-passe',
                _passwordController,
                Icons.lock_outline,
                'A sua palavra-passe',
                escondido: true,
              ),
              if (_erro != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _erro!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFD6554F)),
                  ),
                ),
              BotaoPrincipal(
                texto: isLogin ? 'Entrar' : 'Criar conta',
                onPressed: _submeter,
                aCarregar: _aCarregar,
              ),
              const SizedBox(height: 20),
              const Row(
                children: [
                  Expanded(child: Divider(color: AppColors.border)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'ou',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  Expanded(child: Divider(color: AppColors.border)),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: _continuarSemConta,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Continuar sem conta',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

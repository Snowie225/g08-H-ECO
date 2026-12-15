import 'package:flutter/material.dart';

import '../app/app_colors.dart';
import '../app/tempo.dart';
import '../models/notificacao.dart';
import '../services/api_service.dart';
import '../widgets/mensagem_com_botao.dart';

class NotificacoesScreen extends StatefulWidget {
  const NotificacoesScreen({super.key});

  @override
  State<NotificacoesScreen> createState() => _NotificacoesScreenState();
}

class _NotificacoesScreenState extends State<NotificacoesScreen> {
  late Future<List<Notificacao>> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = Api.listarNotificacoes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notificações')),
      body: FutureBuilder<List<Notificacao>>(
        future: _futuro,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return MensagemComBotao(
              icone: Icons.cloud_off,
              mensagem: snapshot.error is ApiException
                  ? (snapshot.error as ApiException).mensagem
                  : 'Não foi possível carregar as notificações.',
              textoBotao: 'Tentar de novo',
              onPressed: () {
                final futuro = Api.listarNotificacoes();
                setState(() {
                  _futuro = futuro;
                });
              },
            );
          }

          final notificacoes = snapshot.data!;

          if (notificacoes.isEmpty) {
            return const MensagemComBotao(
              icone: Icons.notifications_none,
              mensagem: 'Não há notificações.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notificacoes.length,
            itemBuilder: (context, indice) {
              final notificacao = notificacoes[indice];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notificacao.mensagem,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${notificacao.tipoContentor} · contentor n.º '
                      '${notificacao.contentorId} · '
                      '${tempoDecorrido(notificacao.criadaEm)}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../app/app_colors.dart';
import '../app/tempo.dart';
import '../models/ocorrencia.dart';
import '../services/api_service.dart';
import '../services/fila_offline.dart';
import '../widgets/estado_pill.dart';
import '../widgets/mensagem_com_botao.dart';
import 'auth_screen.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  Future<List<Ocorrencia>>? _futuro;

  @override
  void initState() {
    super.initState();
    if (Api.autenticado) {
      _futuro = Api.minhasOcorrencias();
    }
  }

  void _tentarDeNovo() {
    if (!Api.autenticado) return;
    final futuro = Api.minhasOcorrencias();
    setState(() {
      _futuro = futuro;
    });
  }

  Widget _corpo() {
    if (_futuro == null) {
      return MensagemComBotao(
        icone: Icons.lock_outline,
        mensagem: 'Inicie sessão para ver as suas ocorrências.',
        textoBotao: 'Entrar',
        onPressed: () {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const AuthScreen()),
            (rota) => false,
          );
        },
      );
    }

    return FutureBuilder<List<Ocorrencia>>(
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
                : 'Não foi possível carregar as ocorrências.',
            textoBotao: 'Tentar de novo',
            onPressed: _tentarDeNovo,
          );
        }

        final ocorrencias = snapshot.data!;
        if (ocorrencias.isEmpty) {
          return const MensagemComBotao(
            icone: Icons.history,
            mensagem: 'Ainda não submeteu nenhuma ocorrência.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: ocorrencias.length,
          itemBuilder: (context, indice) =>
              _CartaoOcorrencia(ocorrencia: ocorrencias[indice]),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('As minhas ocorrências'),
        centerTitle: false,
      ),
      body: Column(
        children: [
          ValueListenableBuilder<int>(
            valueListenable: FilaOffline.quantidade,
            builder: (context, pendentes, _) {
              if (pendentes == 0) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBEFD9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_upload_outlined,
                        color: Color(0xFF7A4E00)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        pendentes == 1
                            ? '1 reporte guardado sem rede, à espera de envio.'
                            : '$pendentes reportes guardados sem rede, à espera de envio.',
                        style: const TextStyle(color: Color(0xFF7A4E00)),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await FilaOffline.enviar();
                        if (mounted) _tentarDeNovo();
                      },
                      child: const Text('Enviar'),
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(child: _corpo()),
        ],
      ),
    );
  }
}

class _CartaoOcorrencia extends StatelessWidget {
  final Ocorrencia ocorrencia;
  const _CartaoOcorrencia({required this.ocorrencia});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: ocorrencia.estado.corSuave,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.description_outlined,
              color: ocorrencia.estado.cor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ocorrencia.tipoContentor,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Contentor n.º ${ocorrencia.contentorId}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '${tempoDecorrido(ocorrencia.criadaEm)} · ${ocorrencia.validacaoTexto}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          EstadoPill(estado: ocorrencia.estado),
        ],
      ),
    );
  }
}

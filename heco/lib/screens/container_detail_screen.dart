import 'dart:async';

import 'package:flutter/material.dart';

import '../app/app_colors.dart';
import '../app/chaves.dart';
import '../app/tempo.dart';
import '../models/contentor.dart';
import '../models/previsao.dart';
import '../services/api_service.dart';
import '../widgets/botao_principal.dart';
import '../widgets/estado_pill.dart';
import 'auth_screen.dart';
import 'report_flow_screen.dart';

class ContainerDetailScreen extends StatelessWidget {
  final Contentor contentor;
  const ContainerDetailScreen({super.key, required this.contentor});

  void _reportar(BuildContext context) {
    if (!Api.autenticado) {
      Timer? temporizador;
      final folhaAberta = showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        showDragHandle: true,
        backgroundColor: Colors.white,
        builder: (folha) {
          temporizador = Timer(const Duration(seconds: 15), () {
            if (folha.mounted) {
              Navigator.of(folha, rootNavigator: true).pop();
            }
          });
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Inicie sessão para reportar uma ocorrência',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Entre na sua conta para enviar uma fotografia e reportar o estado deste contentor.',
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(folha, rootNavigator: true).pop();
                        navegadorGlobal.currentState?.pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const AuthScreen()),
                          (rota) => false,
                        );
                      },
                      child: const Text('Entrar'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => Navigator.of(folha).pop(),
                      child: const Text('Agora não'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
      folhaAberta.whenComplete(() => temporizador?.cancel());
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ReportFlowScreen(contentor: contentor)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contentor')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    contentor.tipo,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.title,
                    ),
                  ),
                ),
                EstadoPill(estado: contentor.estado),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Contentor ${contentor.codigo}',
              style: const TextStyle(color: AppColors.label, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.near_me, size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  '${contentor.latitude.toStringAsFixed(5)}, '
                  '${contentor.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.softGreen,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.delete_outline,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TIPO DE RESÍDUO',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              contentor.tipo,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28, color: AppColors.border),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Última atualização',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      Text(
                        tempoDecorrido(contentor.atualizadoEm),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    contentor.verificado
                        ? 'O estado é indicado pela comunidade e pode ter mudado.'
                        : 'Localização e estado de demonstração: ainda não foram '
                              'verificados no terreno.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _CartaoPrevisao(contentorId: contentor.id),
          ],
        ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: BotaoPrincipal(
            texto: 'Reportar ocorrência',
            icone: Icons.add,
            onPressed: () => _reportar(context),
          ),
        ),
      ),
    );
  }
}

class _CartaoPrevisao extends StatefulWidget {
  final int contentorId;
  const _CartaoPrevisao({required this.contentorId});

  @override
  State<_CartaoPrevisao> createState() => _CartaoPrevisaoState();
}

class _CartaoPrevisaoState extends State<_CartaoPrevisao> {
  late final Future<Previsao> _futuro = Api.previsao(widget.contentorId);

  String _dia(DateTime d) {
    final hoje = DateTime.now();
    final amanha = hoje.add(const Duration(days: 1));
    final hora = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    if (d.year == hoje.year && d.month == hoje.month && d.day == hoje.day) {
      return 'hoje às $hora';
    }
    if (d.year == amanha.year && d.month == amanha.month && d.day == amanha.day) {
      return 'amanhã às $hora';
    }
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} às $hora';
  }

  String _texto(Previsao p) {
    switch (p.estado) {
      case 'previsto':
        final janela = p.janelaFim == null
            ? ''
            : ' (provavelmente entre ${_dia(p.janelaInicio!)} e ${_dia(p.janelaFim!)})';
        return 'Deve encher ${_dia(p.previstoEm!)}$janela. Baseado em ${p.ciclos} ciclos.';
      case 'cheio':
        return 'Está cheio neste momento.';
      case 'pode estar cheio':
        return 'Pelo ritmo habitual, já pode estar cheio.';
      case 'sem dados':
        return p.mensagem ?? 'Ainda não há ciclos suficientes para prever.';
      default:
        return 'Sem previsão nas próximas duas semanas.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.softGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.schedule, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: FutureBuilder<Previsao>(
              future: _futuro,
              builder: (context, snapshot) {
                final texto = snapshot.connectionState != ConnectionState.done
                    ? 'A calcular a previsão…'
                    : snapshot.hasError
                        ? 'Previsão indisponível de momento.'
                        : _texto(snapshot.data!);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PREVISÃO DE ENCHIMENTO',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(texto, style: const TextStyle(color: AppColors.label)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

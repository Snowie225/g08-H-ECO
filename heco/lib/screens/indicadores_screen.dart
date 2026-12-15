import 'package:flutter/material.dart';

import '../app/app_colors.dart';
import '../models/estado_contentor.dart';
import '../models/indicadores.dart';
import '../services/api_service.dart';
import '../widgets/mensagem_com_botao.dart';

class IndicadoresScreen extends StatefulWidget {
  const IndicadoresScreen({super.key});

  @override
  State<IndicadoresScreen> createState() => _IndicadoresScreenState();
}

class _IndicadoresScreenState extends State<IndicadoresScreen> {
  late Future<Indicadores> _futuro = _carregar();

  Future<Indicadores> _carregar() => Api.indicadores();

  Widget _cartao(String valor, String legenda, {Color cor = AppColors.title}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            valor,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: cor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            legenda,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Indicadores')),
      body: FutureBuilder<Indicadores>(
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
                  : 'Não foi possível carregar os indicadores.',
              textoBotao: 'Tentar de novo',
              onPressed: () {
                final futuro = _carregar();
                setState(() {
                  _futuro = futuro;
                });
              },
            );
          }
          final i = snapshot.data!;
          final estados = i.contentoresPorEstado;
          final v = i.ocorrenciasPorValidacao;
          String horas(double? h) =>
              h == null ? '–' : '${h.toStringAsFixed(1).replaceAll('.', ',')} h';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Últimos ${i.periodoDias} dias',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final e in EstadoContentor.values) ...[
                    Expanded(
                      child: _cartao(
                        '${estados[e.valorApi] ?? 0}',
                        e.rotulo,
                        cor: e.cor,
                      ),
                    ),
                    if (e != EstadoContentor.values.last)
                      const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _cartao(
                      horas(i.horasMedianaRecolha),
                      'mediana entre «cheio» e a recolha (${i.recolhas} recolhas)',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _cartao(
                      i.taxaAprovacao == null ? '–' : '${i.taxaAprovacao} %',
                      'reportes aprovados',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _cartao(
                      '${v['pendente'] ?? 0}',
                      'reportes por validar',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _cartao(
                      i.minutosAteValidar == null
                          ? '–'
                          : '${i.minutosAteValidar} min',
                      'tempo médio até validar',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Contentores que mais vezes encheram',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.title,
                ),
              ),
              const SizedBox(height: 8),
              for (final c in i.maisVezesCheios)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${c['tipo'] ?? 'Contentor'} · ${c['codigo'] ?? c['contentor_id']}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text('${c['vezes']} vezes'),
                    ],
                  ),
                ),
              if (i.maisVezesCheios.isEmpty)
                const Text('Nenhum contentor encheu neste período.'),
            ],
          );
        },
      ),
    );
  }
}

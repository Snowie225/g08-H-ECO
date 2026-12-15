import 'package:flutter/material.dart';

import '../app/app_colors.dart';
import '../app/tempo.dart';
import '../models/contentor.dart';
import '../models/estado_contentor.dart';
import '../models/ocorrencia.dart';
import '../services/api_service.dart';
import '../widgets/estado_pill.dart';
import '../widgets/mensagem_com_botao.dart';
import 'indicadores_screen.dart';
import 'rota_recolha_screen.dart';

class RecolhaView extends StatefulWidget {
  const RecolhaView({super.key});

  @override
  State<RecolhaView> createState() => _RecolhaViewState();
}

class _RecolhaViewState extends State<RecolhaView> {
  bool _aCarregar = true;
  List<Contentor> _contentores = [];
  List<Ocorrencia> _pendentes = [];
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    if (mounted && !_aCarregar) {
      setState(() {
        _aCarregar = true;
        _erro = null;
      });
    }
    try {
      final utilizador = Api.utilizador;
      if (utilizador == null) {
        throw const ApiException('Inicie sessão para consultar a recolha.');
      }
      final todos = await Api.listarContentores(utilizador.municipioId);
      final pendentes = await Api.ocorrenciasPendentes();

      final porRecolher =
          todos.where((c) => c.estado != EstadoContentor.vazio).toList()
            ..sort((a, b) => b.estado.index.compareTo(a.estado.index));

      if (mounted) {
        setState(() {
          _contentores = porRecolher;
          _pendentes = pendentes;
          _aCarregar = false;
          _erro = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _erro = e.mensagem;
          _aCarregar = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = 'Não foi possível carregar os dados.';
          _aCarregar = false;
        });
      }
    }
  }

  Future<void> _executar(Future<void> Function() accao) async {
    try {
      await accao();
      await _carregar();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.mensagem)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recolha'),
        centerTitle: false,
        actions: [
          if (_contentores.any((contentor) =>
              contentor.verificado && contentor.estado != EstadoContentor.vazio))
            IconButton(
              tooltip: 'Calcular percurso optimizado pelas ruas',
              icon: const Icon(Icons.route_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const RotaRecolhaScreen(),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Indicadores',
            icon: const Icon(Icons.insights_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const IndicadoresScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _aCarregar ? null : _carregar,
          ),
        ],
      ),
      body: _construirCorpo(),
    );
  }

  Widget _construirCorpo() {
    if (_aCarregar) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_erro != null) {
      return MensagemComBotao(
        icone: Icons.cloud_off,
        mensagem: _erro!,
        textoBotao: 'Tentar de novo',
        onPressed: _carregar,
      );
    }

    if (_contentores.isEmpty && _pendentes.isEmpty) {
      return const MensagemComBotao(
        icone: Icons.check_circle_outline,
        mensagem: 'Não há contentores para recolher nem ocorrências pendentes.',
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_pendentes.isNotEmpty) ...[
          const _Titulo('Ocorrências pendentes'),
          for (final ocorrencia in _pendentes)
            _CartaoPendente(
              ocorrencia: ocorrencia,
              onAprovar: () => _executar(
                () => Api.validarOcorrencia(ocorrencia.id, 'aprovada'),
              ),
              onRejeitar: () => _executar(
                () => Api.validarOcorrencia(ocorrencia.id, 'rejeitada'),
              ),
            ),
        ],
        if (_contentores.isNotEmpty) ...[
          const _Titulo('Contentores por recolher'),
          for (final contentor in _contentores)
            _CartaoRecolha(
              contentor: contentor,
              onRecolhido: () =>
                  _executar(() => Api.marcarRecolhido(contentor.id)),
            ),
        ],
      ],
    );
  }
}

class _Titulo extends StatelessWidget {
  final String texto;
  const _Titulo(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.title,
        ),
      ),
    );
  }
}

class _CartaoPendente extends StatelessWidget {
  final Ocorrencia ocorrencia;
  final VoidCallback onAprovar;
  final VoidCallback onRejeitar;

  const _CartaoPendente({
    required this.ocorrencia,
    required this.onAprovar,
    required this.onRejeitar,
  });

  @override
  Widget build(BuildContext context) {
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
          Row(
            children: [
              Expanded(
                child: Text(
                  '${ocorrencia.tipoContentor} · n.º ${ocorrencia.contentorId}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              EstadoPill(estado: ocorrencia.estado),
            ],
          ),
          if (ocorrencia.temFoto) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                Api.urlFoto(ocorrencia.id),
                headers: Api.cabecalhoSessao,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, erro, pilha) => const SizedBox(
                  height: 40,
                  child: Center(child: Text('Fotografia indisponível')),
                ),
              ),
            ),
          ],
          if (ocorrencia.descricao != null) ...[
            const SizedBox(height: 6),
            Text(ocorrencia.descricao!),
          ],
          const SizedBox(height: 4),
          Text(
            [
              tempoDecorrido(ocorrencia.criadaEm),
              if (ocorrencia.fiabilidadeAutor != null)
                'autor com ${ocorrencia.fiabilidadeAutor} % de reportes aprovados',
            ].join(' · '),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: onRejeitar, child: const Text('Rejeitar')),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: onAprovar,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('Aprovar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CartaoRecolha extends StatelessWidget {
  final Contentor contentor;
  final VoidCallback onRecolhido;

  const _CartaoRecolha({required this.contentor, required this.onRecolhido});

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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contentor.tipo,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Contentor ${contentor.codigo} · '
                  '${tempoDecorrido(contentor.atualizadoEm)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                EstadoPill(estado: contentor.estado),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: contentor.verificado ? onRecolhido : null,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
            ),
            child: Text(
              contentor.verificado ? 'Recolhido' : 'A aguardar validação',
            ),
          ),
        ],
      ),
    );
  }
}

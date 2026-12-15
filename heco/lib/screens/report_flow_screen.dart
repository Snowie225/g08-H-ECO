import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app/app_colors.dart';
import '../models/contentor.dart';
import '../models/estado_contentor.dart';
import '../services/api_service.dart';
import '../services/fila_offline.dart';
import '../services/localizacao.dart';
import '../widgets/botao_principal.dart';
import '../widgets/estado_pill.dart';

const double distanciaMaximaM = 9999999; // trocar quando meter no repo

class ReportFlowScreen extends StatefulWidget {
  final Contentor contentor;
  const ReportFlowScreen({super.key, required this.contentor});

  @override
  State<ReportFlowScreen> createState() => _ReportFlowScreenState();
}

class _ReportFlowScreenState extends State<ReportFlowScreen> {
  int _passo = 1;
  EstadoContentor? _estado;
  bool _aEnviar = false;
  String? _erro;
  final _descricaoController = TextEditingController();

  Uint8List? _foto;
  DateTime? _capturadaEm;
  double? _latitude;
  double? _longitude;
  double? _distancia;
  bool _aLocalizar = false;
  String? _erroLocalizacao;

  @override
  void dispose() {
    _descricaoController.dispose();
    super.dispose();
  }

  bool get _pertoDoContentor =>
      _distancia != null && _distancia! <= distanciaMaximaM;

  bool get _podeContinuar {
    if (_passo == 1) return _estado != null;
    if (_passo == 2) return _foto != null && _pertoDoContentor;
    return true;
  }

  void _voltar() {
    if (_passo > 1) {
      setState(() => _passo--);
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _tirarFoto() async {
    try {
      final ficheiro = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 70,
      );
      if (ficheiro == null) return;
      final bytes = await ficheiro.readAsBytes();
      setState(() {
        _foto = bytes;
        _capturadaEm = DateTime.now();
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível abrir a câmara.')),
        );
      }
    }
  }

  Future<void> _localizar() async {
    setState(() {
      _aLocalizar = true;
      _erroLocalizacao = null;
    });
    try {
      final p = await Localizacao.atual();
      setState(() {
        _latitude = p.latitude;
        _longitude = p.longitude;
        _distancia = Localizacao.distancia(
          p.latitude,
          p.longitude,
          widget.contentor.latitude,
          widget.contentor.longitude,
        );
      });
    } on LocalizacaoException catch (e) {
      setState(() => _erroLocalizacao = e.mensagem);
    } finally {
      if (mounted) setState(() => _aLocalizar = false);
    }
  }

  Future<void> _continuar() async {
    if (_passo < 3) {
      setState(() => _passo++);
      if (_passo == 2 && _distancia == null) _localizar();
      return;
    }

    setState(() {
      _aEnviar = true;
      _erro = null;
    });

    try {
      final ocorrencia = await Api.criarOcorrencia(
        contentorId: widget.contentor.id,
        estado: _estado!,
        foto: _foto!,
        latitude: _latitude!,
        longitude: _longitude!,
        capturadaEm: _capturadaEm!,
        descricao: _descricaoController.text,
      );
      if (!mounted) return;
      _abrirConfirmacao(ocorrencia.estado, ocorrencia.criadaEm, false);
    } on ApiException catch (e) {
      if (e.semLigacao) {
        final guardado = await FilaOffline.adicionar(
          ReportePendente(
            contentorId: widget.contentor.id,
            codigoContentor: widget.contentor.codigo,
            estado: _estado!.valorApi,
            descricao: _descricaoController.text.trim().isEmpty
                ? null
                : _descricaoController.text.trim(),
            latitude: _latitude!,
            longitude: _longitude!,
            capturadaEm: _capturadaEm!,
            fotoBase64: base64Encode(_foto!),
          ),
        );
        if (!mounted) return;
        if (guardado) {
          _abrirConfirmacao(_estado!, DateTime.now(), true);
        } else {
          setState(
            () => _erro =
                'Sem rede e já há ${FilaOffline.maximo} reportes à espera. Tente mais tarde.',
          );
        }
      } else if (mounted) {
        setState(() => _erro = e.mensagem);
      }
    } finally {
      if (mounted) setState(() => _aEnviar = false);
    }
  }

  void _abrirConfirmacao(EstadoContentor estado, DateTime hora, bool semRede) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => _ConfirmacaoScreen(
          contentor: widget.contentor,
          estado: estado,
          hora: hora,
          semRede: semRede,
        ),
      ),
    );
  }

  Widget _resumoContentor() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.softGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.delete_outline, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.contentor.tipo,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                'Contentor ${widget.contentor.codigo}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _opcao(EstadoContentor estado, String subtitulo) {
    final selecionado = _estado == estado;
    return GestureDetector(
      onTap: () => setState(() => _estado = estado),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selecionado ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: estado.corSuave,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.delete_outline, color: estado.cor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EstadoPill(estado: estado),
                  const SizedBox(height: 4),
                  Text(
                    subtitulo,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selecionado ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selecionado ? AppColors.primary : AppColors.border,
            ),
          ],
        ),
      ),
    );
  }

  Widget _titulo(String titulo, String subtitulo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppColors.title,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitulo, style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _cartaoFoto() {
    return GestureDetector(
      onTap: _tirarFoto,
      child: Container(
        height: 190,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: _foto == null
            ? const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_camera_outlined,
                    size: 36,
                    color: AppColors.primary,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tirar fotografia do contentor',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Obrigatória',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(_foto!, fit: BoxFit.cover),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: FilledButton.tonalIcon(
                      onPressed: _tirarFoto,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Repetir'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _cartaoLocalizacao() {
    Color cor = AppColors.textSecondary;
    IconData icone = Icons.my_location;
    String texto;
    if (_aLocalizar) {
      texto = 'A obter a localização…';
    } else if (_erroLocalizacao != null) {
      texto = _erroLocalizacao!;
      cor = const Color(0xFFD6554F);
      icone = Icons.location_off_outlined;
    } else if (_distancia == null) {
      texto = 'Localização por obter.';
    } else if (_pertoDoContentor) {
      texto = 'Está a ${_distancia!.round()} m do contentor.';
      cor = AppColors.primary;
      icone = Icons.check_circle_outline;
    } else {
      texto =
          'Está a ${_distancia!.round()} m do contentor. '
          'Aproxime-se (máximo ${distanciaMaximaM.round()} m) para reportar.';
      cor = const Color(0xFFD6554F);
      icone = Icons.near_me_disabled_outlined;
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icone, color: cor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto, style: TextStyle(color: cor)),
          ),
          TextButton(
            onPressed: _aLocalizar ? null : _localizar,
            child: const Text('Atualizar'),
          ),
        ],
      ),
    );
  }

  Widget _conteudo() {
    if (_passo == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titulo(
            'Como está o contentor?',
            'Escolha o estado que observa agora.',
          ),
          _resumoContentor(),
          const SizedBox(height: 16),
          _opcao(EstadoContentor.medio, 'Está parcialmente cheio.'),
          _opcao(EstadoContentor.cheio, 'Já não há espaço para resíduos.'),
        ],
      );
    }

    if (_passo == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titulo(
            'Foto e localização',
            'A fotografia e a sua posição confirmam o reporte.',
          ),
          _cartaoFoto(),
          const SizedBox(height: 12),
          _cartaoLocalizacao(),
          const SizedBox(height: 16),
          const Text(
            'Observação · opcional',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _descricaoController,
            maxLines: 3,
            maxLength: 300,
            decoration: InputDecoration(
              hintText: 'Ex.: há sacos junto ao contentor.',
              helperText: 'Não inclua dados pessoais no texto.',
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
        ],
      );
    }

    final descricao = _descricaoController.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titulo(
          'Rever',
          'Confirme os detalhes antes de enviar a sua ocorrência.',
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _foto!,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.contentor.tipo,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              Text(
                'Contentor ${widget.contentor.codigo} · a ${_distancia!.round()} m',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const Divider(height: 24, color: AppColors.border),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Estado observado',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  EstadoPill(estado: _estado!),
                ],
              ),
              if (descricao.isNotEmpty) ...[
                const Divider(height: 24, color: AppColors.border),
                const Text(
                  'Observação',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(descricao),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 16, color: AppColors.textSecondary),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Ao enviar, confirma que esta ocorrência corresponde ao estado '
                'que observou.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
          ],
        ),
        if (_erro != null) ...[
          const SizedBox(height: 12),
          Text(_erro!, style: const TextStyle(color: Color(0xFFD6554F))),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const titulos = ['Reportar estado', 'Foto e localização', 'Rever e enviar'];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _aEnviar ? null : _voltar,
        ),
        title: Text(titulos[_passo - 1]),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PASSO $_passo DE 3',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  widget.contentor.codigo,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var i = 1; i <= 3; i++) ...[
                  Expanded(
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: i <= _passo
                            ? AppColors.primary
                            : AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  if (i < 3) const SizedBox(width: 6),
                ],
              ],
            ),
            const SizedBox(height: 20),
            Expanded(child: SingleChildScrollView(child: _conteudo())),
            BotaoPrincipal(
              texto: _passo == 1
                  ? 'Continuar'
                  : _passo == 2
                  ? 'Rever ocorrência'
                  : 'Enviar ocorrência',
              icone: _passo == 3 ? Icons.send_outlined : null,
              aCarregar: _aEnviar,
              onPressed: _podeContinuar ? _continuar : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmacaoScreen extends StatelessWidget {
  final Contentor contentor;
  final EstadoContentor estado;
  final DateTime hora;
  final bool semRede;

  const _ConfirmacaoScreen({
    required this.contentor,
    required this.estado,
    required this.hora,
    this.semRede = false,
  });

  @override
  Widget build(BuildContext context) {
    final horaTexto =
        '${hora.hour.toString().padLeft(2, '0')}:${hora.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(
                  color: AppColors.softGreen,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  semRede
                      ? Icons.cloud_upload_outlined
                      : Icons.check_circle_outline,
                  size: 40,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                semRede ? 'Reporte guardado' : 'Ocorrência enviada!',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.title,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Obrigado por ajudar a manter a sua cidade limpa.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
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
                    _linha('Contentor', Text(contentor.codigo)),
                    const SizedBox(height: 10),
                    _linha('Estado', EstadoPill(estado: estado)),
                    const SizedBox(height: 10),
                    _linha('Hora', Text(horaTexto)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.softGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  semRede
                      ? 'Está sem rede. O reporte fica guardado no telemóvel e é enviado sozinho quando a ligação voltar.'
                      : 'A ocorrência ficou pendente de validação pelos operadores.',
                  style: TextStyle(color: AppColors.primary, fontSize: 13),
                ),
              ),
              const Spacer(),
              BotaoPrincipal(
                texto: 'Voltar ao mapa',
                onPressed: () =>
                    Navigator.of(context).popUntil((rota) => rota.isFirst),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linha(String titulo, Widget valor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(titulo, style: const TextStyle(color: AppColors.textSecondary)),
        DefaultTextStyle.merge(
          style: const TextStyle(fontWeight: FontWeight.w700),
          child: valor,
        ),
      ],
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app_colors.dart';
import '../models/contentor.dart';
import '../models/estado_contentor.dart';
import '../models/municipio.dart';
import '../services/api_service.dart';
import '../services/localizacao.dart';
import '../widgets/marcador_contentor.dart';
import '../widgets/mensagem_com_botao.dart';
import 'container_detail_screen.dart';
import 'qr_scanner_screen.dart';

class _DadosMapa {
  final Municipio municipio;
  final List<Contentor> contentores;
  final List<String> tipos;
  final Map<EstadoContentor, BitmapDescriptor> marcadores;
  final LatLng? posicao;

  const _DadosMapa(
    this.municipio,
    this.contentores,
    this.tipos,
    this.marcadores,
    this.posicao,
  );
}

class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  late Future<_DadosMapa> _futuro;
  String? _tipo;
  bool _mostrarMapa = true;

  @override
  void initState() {
    super.initState();
    _futuro = _carregar();
  }

  Future<LatLng?> _posicaoSeDisponivel() async {
    final preferencias = await SharedPreferences.getInstance();
    if (!(preferencias.getBool('mostrar_localizacao_mapa') ?? true)) {
      return null;
    }
    try {
      final p = await Localizacao.atual();
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }

  Future<_DadosMapa> _carregar() async {
    final municipios = await Api.listarMunicipios();
    final posicao = await _posicaoSeDisponivel();
    final municipio = posicao == null
        ? municipios.first
        : municipios.firstWhere(
            (m) => m.contem(posicao.latitude, posicao.longitude),
            orElse: () => municipios.first,
          );
    final contentores = await Api.listarContentores(municipio.id);
    final tiposExistentes = await Api.listarTipos(municipio.id);
    const ordemTipos = [
      'Embalagens',
      'Indiferenciado',
      'Papel e Cartão',
      'Vidro',
    ];
    final tipos = [
      for (final tipo in ordemTipos)
        if (tiposExistentes.contains(tipo)) tipo,
      for (final tipo in tiposExistentes)
        if (!ordemTipos.contains(tipo)) tipo,
    ];
    final marcadores = await carregarMarcadores();
    return _DadosMapa(municipio, contentores, tipos, marcadores, posicao);
  }

  void _recarregar() {
    final futuro = _carregar();
    setState(() {
      _futuro = futuro;
    });
  }

  void _filtrar(String? tipo) {
    setState(() => _tipo = tipo);
  }

  Future<void> _abrirDetalhe(Contentor contentor) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ContainerDetailScreen(contentor: contentor),
      ),
    );
    if (mounted) _recarregar();
  }

  Future<void> _lerQr() async {
    setState(() => _mostrarMapa = false);

    await WidgetsBinding.instance.endOfFrame;

    if (!mounted) return;

    try {
      final contentor = await Navigator.of(context).push<Contentor>(
        MaterialPageRoute(builder: (_) => const QrScannerScreen()),
      );

      if (contentor != null && mounted) {
        await _abrirDetalhe(contentor);
      }
    } finally {
      if (mounted) {
        setState(() => _mostrarMapa = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_mostrarMapa) return const SizedBox.shrink();

    return FutureBuilder<_DadosMapa>(
      future: _futuro,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MensagemComBotao(
            icone: Icons.cloud_off,
            mensagem: snapshot.error is ApiException
                ? (snapshot.error as ApiException).mensagem
                : 'Não foi possível carregar o mapa.',
            textoBotao: 'Tentar de novo',
            onPressed: _recarregar,
          );
        }
        if (snapshot.hasData) return _construirMapa(snapshot.data!);
        return const Center(child: CircularProgressIndicator());
      },
    );
  }

  Widget _filtros(List<String> tipos) {
    Widget chip(String texto, String? valor) {
      final ativo = _tipo == valor;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(texto),
          selected: ativo,
          onSelected: (selecionado) {
            if (selecionado) _filtrar(valor);
          },
          backgroundColor: Colors.white,
          selectedColor: AppColors.softGreen,
          labelStyle: TextStyle(
            fontWeight: ativo ? FontWeight.w700 : FontWeight.w500,
            color: ativo ? AppColors.primary : AppColors.label,
          ),
          side: const BorderSide(color: AppColors.border),
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          chip('Todos', null),
          for (final tipo in tipos) chip(tipo, tipo),
        ],
      ),
    );
  }

  Widget _construirMapa(_DadosMapa dados) {
    final area = dados.municipio.area;
    final limiteMapa = LatLngBounds(
      southwest: LatLng(
        area.southwest.latitude - 0.0035,
        area.southwest.longitude - 0.0035,
      ),
      northeast: LatLng(
        area.northeast.latitude + 0.0035,
        area.northeast.longitude + 0.0035,
      ),
    );
    final contentores = _tipo == null
        ? dados.contentores
        : dados.contentores
              .where((contentor) => contentor.tipo == _tipo)
              .toList();
    final dentro =
        dados.posicao != null &&
        dados.municipio.contem(
          dados.posicao!.latitude,
          dados.posicao!.longitude,
        );
    final centro = dentro
        ? dados.posicao!
        : LatLng(
            (area.southwest.latitude + area.northeast.latitude) / 2,
            (area.southwest.longitude + area.northeast.longitude) / 2,
          );

    final marcadores = contentores.map((contentor) {
      final posicao = LatLng(contentor.latitude, contentor.longitude);
      if (kIsWeb) {
        return AdvancedMarker(
          markerId: MarkerId('contentor-${contentor.id}'),
          position: posicao,
          icon: dados.marcadores[contentor.estado]!,
          anchor: const Offset(0.5, 1),
          onTap: () => _abrirDetalhe(contentor),
        );
      }
      return Marker(
        markerId: MarkerId('contentor-${contentor.id}'),
        position: posicao,
        icon: dados.marcadores[contentor.estado]!,
        anchor: const Offset(0.5, 1),
        onTap: () => _abrirDetalhe(contentor),
      );
    }).toSet();

    final poligono = Polygon(
      polygonId: const PolygonId('limite'),
      points: dados.municipio.limite,
      strokeColor: AppColors.primary,
      strokeWidth: 3,
      fillColor: AppColors.primary.withValues(alpha: 0.08),
    );

    final cheios = contentores
        .where((c) => c.estado == EstadoContentor.cheio)
        .length;
    final fazRecolha = Api.utilizador?.fazRecolha ?? false;
    final tipoUtilizador = Api.utilizador?.tipo;

    return Stack(
      children: [
        GoogleMap(
          mapId: kIsWeb ? 'DEMO_MAP_ID' : null,
          markerType: kIsWeb
              ? GoogleMapMarkerType.advancedMarker
              : GoogleMapMarkerType.marker,
          initialCameraPosition: CameraPosition(target: centro, zoom: 16),
          cameraTargetBounds: CameraTargetBounds(limiteMapa),
          minMaxZoomPreference: const MinMaxZoomPreference(11, 19),
          polygons: {poligono},
          markers: marcadores,
          zoomControlsEnabled: false,
          webCameraControlEnabled: false,
          mapToolbarEnabled: false,
          compassEnabled: false,
          myLocationEnabled: dados.posicao != null,
          myLocationButtonEnabled: false,
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(color: Color(0x22000000), blurRadius: 8),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                dados.municipio.nome,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.label,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (tipoUtilizador != null && tipoUtilizador.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(color: Color(0x22000000), blurRadius: 8),
                          ],
                        ),
                        child: Text(
                          _capitalizarCadaPalavra(tipoUtilizador),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.label,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                _filtros(dados.tipos),
                if (fazRecolha && cheios > 0) ...[
                  const SizedBox(height: 8),
                  _Aviso(
                    icone: Icons.error_outline,
                    cor: EstadoContentor.cheio.cor,
                    fundo: EstadoContentor.cheio.corSuave,
                    texto: cheios == 1
                        ? '1 contentor cheio na sua zona'
                        : '$cheios contentores cheios na sua zona',
                  ),
                ],
                if (contentores.isEmpty) ...[
                  const SizedBox(height: 8),
                  _Aviso(
                    icone: Icons.info_outline,
                    cor: AppColors.textSecondary,
                    fundo: Colors.white,
                    texto: _tipo == null
                        ? 'Não há contentores registados nesta zona.'
                        : 'Não há contentores de $_tipo nesta zona.',
                  ),
                ],
              ],
            ),
          ),
        ),
        const Positioned(left: 16, bottom: 16, child: _Legenda()),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            heroTag: 'ler-qr',
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            onPressed: _lerQr,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Ler QR'),
          ),
        ),
      ],
    );
  }

  String _capitalizarCadaPalavra(String texto) {
    if (texto.isEmpty) return '';
    return texto
        .split(' ')
        .map((palavra) {
          if (palavra.isEmpty) return '';
          return palavra[0].toUpperCase() + palavra.substring(1).toLowerCase();
        })
        .join(' ');
  }
}

class _Aviso extends StatelessWidget {
  final IconData icone;
  final Color cor;
  final Color fundo;
  final String texto;

  const _Aviso({
    required this.icone,
    required this.cor,
    required this.fundo,
    required this.texto,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 16, color: cor),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: cor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final estado in EstadoContentor.values) ...[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: estado.cor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(estado.rotulo, style: const TextStyle(fontSize: 12)),
              ],
            ),
            if (estado != EstadoContentor.values.last)
              const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

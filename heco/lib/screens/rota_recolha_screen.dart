import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app_colors.dart';
import '../models/rota_recolha.dart';
import '../services/api_service.dart';
import '../services/localizacao.dart';
import '../widgets/mensagem_com_botao.dart';

class RotaRecolhaScreen extends StatefulWidget {
  const RotaRecolhaScreen({super.key});

  @override
  State<RotaRecolhaScreen> createState() => _RotaRecolhaScreenState();
}

class _RotaRecolhaScreenState extends State<RotaRecolhaScreen> {
  bool _aCalcular = true;
  RotaRecolha? _rota;
  String? _erro;
  GoogleMapController? _mapa;
  bool _mostrarLocalizacao = true;

  @override
  void initState() {
    super.initState();
    _calcular();
  }

  Future<void> _calcular() async {
    setState(() {
      _aCalcular = true;
      _erro = null;
    });

    try {
      final preferencias = await SharedPreferences.getInstance();
      final mostrarLocalizacao =
          preferencias.getBool('mostrar_localizacao_mapa') ?? true;
      if (!mounted) return;
      setState(() => _mostrarLocalizacao = mostrarLocalizacao);
      final posicao = await Localizacao.atual();
      final rota = await Api.calcularRotaRecolha(
        latitude: posicao.latitude,
        longitude: posicao.longitude,
      );
      if (!mounted) return;
      setState(() {
        _rota = rota;
        _aCalcular = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ajustarMapa();
      });
    } on LocalizacaoException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erro = erro.mensagem;
        _aCalcular = false;
      });
    } on ApiException catch (erro) {
      if (!mounted) return;
      final mensagem =
          erro.mensagem.toLowerCase().contains('google routes api') ||
              erro.mensagem.toLowerCase().contains('google_maps_routes_api_key')
          ? 'Não foi possível obter o percurso. Verifique a ligação e tente novamente.'
          : erro.mensagem;
      setState(() {
        _erro = mensagem;
        _aCalcular = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível calcular a rota de recolha.';
        _aCalcular = false;
      });
    }
  }

  void _ajustarMapa() {
    final rota = _rota;
    final mapa = _mapa;
    if (!mounted || rota == null || mapa == null || rota.geometria.length < 2) {
      return;
    }

    final latitudes = rota.geometria.map((ponto) => ponto.latitude);
    final longitudes = rota.geometria.map((ponto) => ponto.longitude);
    final limites = LatLngBounds(
      southwest: LatLng(
        latitudes.reduce((a, b) => a < b ? a : b),
        longitudes.reduce((a, b) => a < b ? a : b),
      ),
      northeast: LatLng(
        latitudes.reduce((a, b) => a > b ? a : b),
        longitudes.reduce((a, b) => a > b ? a : b),
      ),
    );

    mapa.animateCamera(CameraUpdate.newLatLngBounds(limites, 56));
  }

  Set<Marker> _marcadores(RotaRecolha rota) {
    return {
      if (kIsWeb)
        AdvancedMarker(
          markerId: const MarkerId('partida'),
          position: rota.inicio,
          infoWindow: const InfoWindow(title: 'Ponto de partida'),
          icon: BitmapDescriptor.defaultMarker,
        )
      else
        Marker(
          markerId: const MarkerId('partida'),
          position: rota.inicio,
          infoWindow: const InfoWindow(title: 'Ponto de partida'),
          icon: BitmapDescriptor.defaultMarker,
        ),
      for (final paragem in rota.paragens)
        if (kIsWeb)
          AdvancedMarker(
            markerId: MarkerId('paragem-${paragem.contentorId}'),
            position: paragem.posicao,
            infoWindow: InfoWindow(
              title: 'Paragem ${paragem.ordem} · ${paragem.codigo}',
              snippet: '${paragem.tipo} · ${paragem.estado}',
            ),
            icon: BitmapDescriptor.defaultMarker,
          )
        else
          Marker(
            markerId: MarkerId('paragem-${paragem.contentorId}'),
            position: paragem.posicao,
            infoWindow: InfoWindow(
              title: 'Paragem ${paragem.ordem} · ${paragem.codigo}',
              snippet: '${paragem.tipo} · ${paragem.estado}',
            ),
            icon: BitmapDescriptor.defaultMarker,
          ),
    };
  }

  IconData _iconeInstrucao(InstrucaoRota instrucao) {
    if (instrucao.tipo == 'paragem') return Icons.delete_outline;
    if (instrucao.texto.contains('direita')) return Icons.turn_right;
    if (instrucao.texto.contains('esquerda')) return Icons.turn_left;
    if (instrucao.texto.contains('Inverta')) return Icons.u_turn_left;
    return Icons.straight;
  }

  Widget _resumo(RotaRecolha rota) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.route, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                '${rota.paragens.length} paragens',
                style: const TextStyle(
                  color: AppColors.title,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                rota.distanciaTexto,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 12),
              Text(
                rota.duracaoTexto,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mapaRota(RotaRecolha rota) {
    return GoogleMap(
      mapId: kIsWeb ? 'DEMO_MAP_ID' : null,
      markerType: kIsWeb
          ? GoogleMapMarkerType.advancedMarker
          : GoogleMapMarkerType.marker,
      initialCameraPosition: CameraPosition(target: rota.inicio, zoom: 15),
      onMapCreated: (mapa) {
        if (!mounted) return;
        _mapa = mapa;
        _ajustarMapa();
      },
      polylines: {
        Polyline(
          polylineId: const PolylineId('percurso-optimizado'),
          points: rota.geometria,
          color: AppColors.primary,
          width: 6,
          geodesic: false,
        ),
      },
      markers: _marcadores(rota),
      myLocationEnabled: _mostrarLocalizacao,
      myLocationButtonEnabled: false,
      compassEnabled: false,
      mapToolbarEnabled: false,
      zoomControlsEnabled: false,
      webCameraControlEnabled: false,
    );
  }

  Widget _instrucoes(RotaRecolha rota) {
    return Container(
      color: Colors.white,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: rota.instrucoes.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, indice) {
          final instrucao = rota.instrucoes[indice];
          return ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 17,
              backgroundColor: instrucao.tipo == 'paragem'
                  ? AppColors.softGreen
                  : const Color(0xFFF0F2EF),
              child: Icon(
                _iconeInstrucao(instrucao),
                size: 19,
                color: AppColors.primary,
              ),
            ),
            title: Text(instrucao.texto, style: const TextStyle(fontSize: 13)),
            trailing: instrucao.distanciaM > 0
                ? Text(
                    instrucao.distanciaM < 1000
                        ? '${instrucao.distanciaM} m'
                        : '${(instrucao.distanciaM / 1000).toStringAsFixed(1)} km',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  )
                : null,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Percurso optimizado'),
        actions: [
          IconButton(
            tooltip: 'Recalcular percurso',
            onPressed: _aCalcular ? null : _calcular,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _rota == null
          ? _aCalcular
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 14),
                        Text('A calcular o percurso pelas ruas…'),
                      ],
                    ),
                  )
                : _erro != null
                ? MensagemComBotao(
                    icone: Icons.route_outlined,
                    mensagem: _erro!,
                    textoBotao: 'Tentar novamente',
                    onPressed: _calcular,
                  )
                : const Center(
                    child: Text('Não existe um percurso disponível.'),
                  )
          : Column(
              children: [
                if (_aCalcular) const LinearProgressIndicator(),
                if (_erro != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      _erro!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: _resumo(_rota!),
                ),
                Expanded(flex: 7, child: _mapaRota(_rota!)),
                Expanded(flex: 3, child: _instrucoes(_rota!)),
              ],
            ),
    );
  }
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/estado_contentor.dart';
import 'api_service.dart';

class ReportePendente {
  final int contentorId;
  final String codigoContentor;
  final String estado;
  final String? descricao;
  final double latitude;
  final double longitude;
  final DateTime capturadaEm;
  final String fotoBase64;

  const ReportePendente({
    required this.contentorId,
    required this.codigoContentor,
    required this.estado,
    required this.descricao,
    required this.latitude,
    required this.longitude,
    required this.capturadaEm,
    required this.fotoBase64,
  });

  Map<String, dynamic> paraJson() => {
    'contentor_id': contentorId,
    'codigo': codigoContentor,
    'estado': estado,
    'descricao': descricao,
    'latitude': latitude,
    'longitude': longitude,
    'capturada_em': capturadaEm.toIso8601String(),
    'foto': fotoBase64,
  };

  factory ReportePendente.deJson(Map<String, dynamic> json) => ReportePendente(
    contentorId: json['contentor_id'] as int,
    codigoContentor: json['codigo'] as String,
    estado: json['estado'] as String,
    descricao: json['descricao'] as String?,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    capturadaEm: DateTime.parse(json['capturada_em'] as String),
    fotoBase64: json['foto'] as String,
  );
}

class FilaOffline {
  static const maximo = 5;
  static const _chave = 'heco_fila_reportes';
  static const _chaveAvisos = 'heco_fila_avisos';
  static final _preferencias = SharedPreferencesAsync();
  static bool _aEnviar = false;

  static final ValueNotifier<int> quantidade = ValueNotifier<int>(0);

  static Future<List<ReportePendente>> listar() async {
    final lista = await _preferencias.getStringList(_chave) ?? <String>[];
    return lista
        .map(
          (t) => ReportePendente.deJson(jsonDecode(t) as Map<String, dynamic>),
        )
        .toList();
  }

  static Future<void> _guardar(List<ReportePendente> lista) async {
    await _preferencias.setStringList(
      _chave,
      lista.map((r) => jsonEncode(r.paraJson())).toList(),
    );
    quantidade.value = lista.length;
  }

  static Future<bool> adicionar(ReportePendente reporte) async {
    final lista = await listar();
    if (lista.length >= maximo) return false;
    lista.add(reporte);
    await _guardar(lista);
    return true;
  }

  static Future<void> limpar() async {
    await _preferencias.remove(_chave);
    await _preferencias.remove(_chaveAvisos);
    quantidade.value = 0;
  }

  static Future<List<String>> lerAvisos() async {
    final avisos =
        await _preferencias.getStringList(_chaveAvisos) ?? <String>[];
    await _preferencias.remove(_chaveAvisos);
    return avisos;
  }

  static Future<int> enviar() async {
    if (_aEnviar || !Api.autenticado) return 0;
    _aEnviar = true;
    var enviados = 0;
    try {
      final lista = await listar();
      quantidade.value = lista.length;
      final avisos =
          await _preferencias.getStringList(_chaveAvisos) ?? <String>[];
      while (lista.isNotEmpty) {
        final r = lista.first;
        try {
          await Api.criarOcorrencia(
            contentorId: r.contentorId,
            estado: EstadoContentor.deApi(r.estado),
            foto: Uint8List.fromList(base64Decode(r.fotoBase64)),
            latitude: r.latitude,
            longitude: r.longitude,
            capturadaEm: r.capturadaEm,
            descricao: r.descricao,
          );
          enviados++;
        } on ApiException catch (e) {
          if (e.semLigacao) break;
          avisos.add(
            'Reporte do contentor ${r.codigoContentor} não enviado: ${e.mensagem}',
          );
        }
        lista.removeAt(0);
        await _guardar(lista);
      }
      await _preferencias.setStringList(_chaveAvisos, avisos);
    } finally {
      _aEnviar = false;
    }
    return enviados;
  }
}

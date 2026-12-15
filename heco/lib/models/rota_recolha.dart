import 'package:google_maps_flutter/google_maps_flutter.dart';

class ParagemRota {
  final int ordem;
  final int contentorId;
  final String codigo;
  final String tipo;
  final String estado;
  final LatLng posicao;
  final int distanciaAcumuladaM;

  const ParagemRota({
    required this.ordem,
    required this.contentorId,
    required this.codigo,
    required this.tipo,
    required this.estado,
    required this.posicao,
    required this.distanciaAcumuladaM,
  });

  factory ParagemRota.deJson(Map<String, dynamic> json) {
    return ParagemRota(
      ordem: (json['ordem'] as num).toInt(),
      contentorId: (json['contentor_id'] as num).toInt(),
      codigo: json['codigo'] as String,
      tipo: json['tipo'] as String,
      estado: json['estado'] as String,
      posicao: LatLng(
        (json['latitude'] as num).toDouble(),
        (json['longitude'] as num).toDouble(),
      ),
      distanciaAcumuladaM: (json['distancia_acumulada_m'] as num).toInt(),
    );
  }
}

class InstrucaoRota {
  final String tipo;
  final String texto;
  final String? rua;
  final int distanciaM;
  final int? contentorId;

  const InstrucaoRota({
    required this.tipo,
    required this.texto,
    required this.rua,
    required this.distanciaM,
    required this.contentorId,
  });

  factory InstrucaoRota.deJson(Map<String, dynamic> json) {
    return InstrucaoRota(
      tipo: json['tipo'] as String? ?? 'via',
      texto: json['texto'] as String,
      rua: json['rua'] as String?,
      distanciaM: (json['distancia_m'] as num?)?.toInt() ?? 0,
      contentorId: (json['contentor_id'] as num?)?.toInt(),
    );
  }
}

class RotaRecolha {
  final String algoritmo;
  final String criterio;
  final String fonteRede;
  final int distanciaM;
  final int duracaoSegundos;
  final LatLng inicio;
  final List<LatLng> geometria;
  final List<InstrucaoRota> instrucoes;
  final List<ParagemRota> paragens;

  const RotaRecolha({
    required this.algoritmo,
    required this.criterio,
    required this.fonteRede,
    required this.distanciaM,
    required this.duracaoSegundos,
    required this.inicio,
    required this.geometria,
    required this.instrucoes,
    required this.paragens,
  });

  factory RotaRecolha.deJson(Map<String, dynamic> json) {
    final inicioJson = json['inicio'] as Map<String, dynamic>;
    return RotaRecolha(
      algoritmo: json['algoritmo'] as String,
      criterio: json['criterio'] as String,
      fonteRede: json['fonte_rede'] as String,
      distanciaM: (json['distancia_m'] as num).toInt(),
      duracaoSegundos: (json['duracao_segundos'] as num).toInt(),
      inicio: LatLng(
        (inicioJson['latitude'] as num).toDouble(),
        (inicioJson['longitude'] as num).toDouble(),
      ),
      geometria: (json['geometria'] as List)
          .map(
            (ponto) => LatLng(
              (ponto['latitude'] as num).toDouble(),
              (ponto['longitude'] as num).toDouble(),
            ),
          )
          .toList(),
      instrucoes: (json['instrucoes'] as List)
          .map((item) => InstrucaoRota.deJson(item as Map<String, dynamic>))
          .toList(),
      paragens: (json['paragens'] as List)
          .map((item) => ParagemRota.deJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  String get distanciaTexto => distanciaM < 1000
      ? '$distanciaM m'
      : '${(distanciaM / 1000).toStringAsFixed(2).replaceAll('.', ',')} km';

  String get duracaoTexto {
    final minutos = (duracaoSegundos / 60).ceil();
    if (minutos < 60) return '$minutos min';
    final horas = minutos ~/ 60;
    final resto = minutos % 60;
    return resto == 0 ? '$horas h' : '$horas h $resto min';
  }
}

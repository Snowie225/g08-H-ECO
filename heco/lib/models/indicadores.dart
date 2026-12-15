class Indicadores {
  final int periodoDias;
  final Map<String, int> contentoresPorEstado;
  final Map<String, int> ocorrenciasPorValidacao;
  final int? taxaAprovacao;
  final int? minutosAteValidar;
  final double? horasMediaRecolha;
  final double? horasMedianaRecolha;
  final int recolhas;
  final List<Map<String, dynamic>> maisVezesCheios;

  const Indicadores({
    required this.periodoDias,
    required this.contentoresPorEstado,
    required this.ocorrenciasPorValidacao,
    required this.taxaAprovacao,
    required this.minutosAteValidar,
    required this.horasMediaRecolha,
    required this.horasMedianaRecolha,
    required this.recolhas,
    required this.maisVezesCheios,
  });

  factory Indicadores.deJson(Map<String, dynamic> json) {
    Map<String, int> contagens(dynamic valor) => (valor as Map<String, dynamic>)
        .map((k, v) => MapEntry(k, (v as num).toInt()));
    final recolha = json['horas_cheio_ate_recolha'] as Map<String, dynamic>?;
    return Indicadores(
      periodoDias: (json['periodo_dias'] as num).toInt(),
      contentoresPorEstado: contagens(json['contentores_por_estado']),
      ocorrenciasPorValidacao: contagens(json['ocorrencias_por_validacao']),
      taxaAprovacao: (json['taxa_aprovacao'] as num?)?.toInt(),
      minutosAteValidar: (json['minutos_medios_ate_validar'] as num?)?.toInt(),
      horasMediaRecolha: (recolha?['media'] as num?)?.toDouble(),
      horasMedianaRecolha: (recolha?['mediana'] as num?)?.toDouble(),
      recolhas: (recolha?['recolhas'] as num?)?.toInt() ?? 0,
      maisVezesCheios: (json['mais_vezes_cheios'] as List)
          .map((e) => e as Map<String, dynamic>)
          .toList(),
    );
  }
}

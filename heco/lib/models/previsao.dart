import '../app/tempo.dart';

class Previsao {
  final String estado; 
  final DateTime? previstoEm;
  final DateTime? janelaInicio;
  final DateTime? janelaFim;
  final int ciclos;
  final String? mensagem;

  const Previsao({
    required this.estado,
    this.previstoEm,
    this.janelaInicio,
    this.janelaFim,
    this.ciclos = 0,
    this.mensagem,
  });

  factory Previsao.deJson(Map<String, dynamic> json) {
    DateTime? data(String chave) =>
        json[chave] == null ? null : lerData(json[chave]);
    return Previsao(
      estado: json['estado'] as String,
      previstoEm: data('previsto_em'),
      janelaInicio: data('janela_inicio'),
      janelaFim: data('janela_fim'),
      ciclos: (json['ciclos'] as num?)?.toInt() ?? 0,
      mensagem: json['mensagem'] as String?,
    );
  }
}

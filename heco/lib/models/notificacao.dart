import '../app/tempo.dart';

class Notificacao {
  final int id;
  final int contentorId;
  final String tipoContentor;
  final String mensagem;
  final DateTime criadaEm;

  const Notificacao({
    required this.id,
    required this.contentorId,
    required this.tipoContentor,
    required this.mensagem,
    required this.criadaEm,
  });

  factory Notificacao.deJson(Map<String, dynamic> json) {
    return Notificacao(
      id: json['id'] as int,
      contentorId: json['contentor_id'] as int,
      tipoContentor: (json['contentor'] as String?) ?? 'Tipo não indicado',
      mensagem: json['mensagem'] as String,
      criadaEm: lerData(json['criado_em']),
    );
  }
}

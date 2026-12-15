import '../app/tempo.dart';
import 'estado_contentor.dart';

class Ocorrencia {
  final int id;
  final int contentorId;
  final String tipoContentor;
  final EstadoContentor estado;
  final String? descricao;
  final String estadoValidacao;
  final DateTime criadaEm;
  final bool temFoto;
  final int? fiabilidadeAutor;

  const Ocorrencia({
    required this.id,
    required this.contentorId,
    required this.tipoContentor,
    required this.estado,
    required this.descricao,
    required this.estadoValidacao,
    required this.criadaEm,
    this.temFoto = false,
    this.fiabilidadeAutor,
  });

  factory Ocorrencia.deJson(Map<String, dynamic> json) {
    return Ocorrencia(
      id: json['id'] as int,
      contentorId: json['contentor_id'] as int,
      tipoContentor: (json['contentor'] as String?) ?? 'Tipo não indicado',
      estado: EstadoContentor.deApi(json['estado_reportado'] as String),
      descricao: json['descricao'] as String?,
      estadoValidacao: json['estado_validacao'] as String,
      criadaEm: lerData(json['criado_em']),
      temFoto: json['tem_foto'] == 1 || json['tem_foto'] == true,
      fiabilidadeAutor: (json['fiabilidade_autor'] as num?)?.toInt(),
    );
  }

  String get validacaoTexto {
    switch (estadoValidacao) {
      case 'aprovada':
        return 'Aprovada';
      case 'rejeitada':
        return 'Rejeitada';
      default:
        return 'Pendente de validação';
    }
  }
}

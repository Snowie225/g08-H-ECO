import '../app/tempo.dart';
import 'estado_contentor.dart';

class Contentor {
  final int id;
  final String codigo;
  final int municipioId;
  final String tipo;
  final EstadoContentor estado;
  final double latitude;
  final double longitude;
  final DateTime atualizadoEm;
  final bool verificado;

  const Contentor({
    required this.id,
    required this.codigo,
    required this.municipioId,
    required this.tipo,
    required this.estado,
    required this.latitude,
    required this.longitude,
    required this.atualizadoEm,
    required this.verificado,
  });

  factory Contentor.deJson(Map<String, dynamic> json) {
    return Contentor(
      id: json['id'] as int,
      codigo: (json['codigo'] as String?) ?? 'n.º ${json['id']}',
      municipioId: (json['municipio_id'] as num?)?.toInt() ?? 0,
      tipo: (json['tipo'] as String?) ?? 'Tipo não indicado',
      estado: EstadoContentor.deApi(json['estado_atual'] as String),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      atualizadoEm: lerData(json['atualizado_em']),
      verificado: json['verificado'] == 1 || json['verificado'] == true,
    );
  }
}

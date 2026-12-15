class Utilizador {
  final int id;
  final String nome;
  final String email;
  final String tipo;
  final int municipioId;

  const Utilizador({
    required this.id,
    required this.nome,
    required this.email,
    required this.tipo,
    required this.municipioId,
  });

  factory Utilizador.deJson(Map<String, dynamic> json) {
    return Utilizador(
      id: json['id'] as int,
      nome: json['nome'] as String,
      email: json['email'] as String,
      tipo: json['tipo'] as String,
      municipioId: (json['municipio_id'] as num).toInt(),
    );
  }

  bool get fazRecolha =>
      tipo == 'operador' ||
      tipo == 'gestor municipal' ||
      tipo == 'administrador';

  String get iniciais {
    final partes = nome.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes[0][0].toUpperCase();
    return (partes.first[0] + partes.last[0]).toUpperCase();
  }
}

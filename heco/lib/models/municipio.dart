import 'package:google_maps_flutter/google_maps_flutter.dart';

class Municipio {
  final int id;
  final String nome;
  final List<LatLng> limite;

  const Municipio({required this.id, required this.nome, required this.limite});

  factory Municipio.deJson(Map<String, dynamic> json) {
    final geometria = json['limite'] as Map<String, dynamic>;
    final aneis = geometria['coordinates'] as List;
    final exterior = (aneis[0] as List)[0] as List;

    return Municipio(
      id: json['id'] as int,
      nome: json['nome'] as String,
      limite: exterior
          .map(
            (p) => LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()),
          )
          .toList(),
    );
  }

  bool contem(double latitude, double longitude) {
    var dentro = false;
    for (var i = 0, j = limite.length - 1; i < limite.length; j = i++) {
      final a = limite[i];
      final b = limite[j];
      final cruza = (a.latitude > latitude) != (b.latitude > latitude) &&
          longitude <
              (b.longitude - a.longitude) *
                      (latitude - a.latitude) /
                      (b.latitude - a.latitude) +
                  a.longitude;
      if (cruza) dentro = !dentro;
    }
    return dentro;
  }

  LatLngBounds get area {
    final latitudes = limite.map((p) => p.latitude);
    final longitudes = limite.map((p) => p.longitude);

    return LatLngBounds(
      southwest: LatLng(
        latitudes.reduce((a, b) => a < b ? a : b),
        longitudes.reduce((a, b) => a < b ? a : b),
      ),
      northeast: LatLng(
        latitudes.reduce((a, b) => a > b ? a : b),
        longitudes.reduce((a, b) => a > b ? a : b),
      ),
    );
  }
}

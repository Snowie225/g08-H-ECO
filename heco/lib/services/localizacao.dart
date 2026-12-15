import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class LocalizacaoException implements Exception {
  final String mensagem;
  const LocalizacaoException(this.mensagem);

  @override
  String toString() => mensagem;
}

class Localizacao {
  static Future<Position> atual() async {
    if (!kIsWeb) {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocalizacaoException(
          'A localização do telemóvel está desligada. Ative-a para continuar.',
        );
      }
      var permissao = await Geolocator.checkPermission();
      if (permissao == LocationPermission.denied) {
        permissao = await Geolocator.requestPermission();
      }
      if (permissao == LocationPermission.denied) {
        throw const LocalizacaoException(
          'Sem autorização para usar a localização.',
        );
      }
      if (permissao == LocationPermission.deniedForever) {
        throw const LocalizacaoException(
          'A localização está bloqueada para o H-eco. Ative-a nas definições do telemóvel.',
        );
      }
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } catch (_) {
      throw const LocalizacaoException(
        'Não foi possível obter a localização. Tente num sítio com melhor sinal.',
      );
    }
  }

  static double distancia(double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }
}

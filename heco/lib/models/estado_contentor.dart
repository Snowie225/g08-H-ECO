import 'package:flutter/material.dart';

enum EstadoContentor {
  vazio('vazio', 'Disponível', Color(0xFF2F9E5A), Color(0xFFE4EEE7)),
  medio('médio', 'Médio', Color(0xFFE8A93A), Color(0xFFFBEFD9)),
  cheio('cheio', 'Cheio', Color(0xFFD6554F), Color(0xFFF8E5E2));

  final String valorApi;
  final String rotulo;
  final Color cor;
  final Color corSuave;

  const EstadoContentor(this.valorApi, this.rotulo, this.cor, this.corSuave);

  static EstadoContentor deApi(String valor) {
    return EstadoContentor.values.firstWhere((e) => e.valorApi == valor);
  }
}

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/estado_contentor.dart';

final Map<EstadoContentor, BitmapDescriptor> _marcadores = {};

Future<Map<EstadoContentor, BitmapDescriptor>> carregarMarcadores() async {
  if (_marcadores.isEmpty) {
    for (final estado in EstadoContentor.values) {
      _marcadores[estado] = await _desenharMarcador(estado.cor);
    }
  }
  return _marcadores;
}

Future<BitmapDescriptor> _desenharMarcador(Color cor) async {
  const largura = 108.0;
  const altura = 132.0;
  const centro = Offset(largura / 2, 50);

  final gravador = ui.PictureRecorder();
  final tela = Canvas(gravador);

  final circulo = Path()..addOval(Rect.fromCircle(center: centro, radius: 44));
  final ponta = Path()
    ..moveTo(centro.dx - 30, centro.dy + 32)
    ..lineTo(centro.dx, altura - 4)
    ..lineTo(centro.dx + 30, centro.dy + 32)
    ..close();
  final forma = Path.combine(PathOperation.union, circulo, ponta);

  tela.drawPath(forma, Paint()..color = cor);
  tela.drawPath(
    forma,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5,
  );

  const icone = Icons.delete_outline;
  final texto = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icone.codePoint),
      style: TextStyle(
        fontSize: 52,
        fontFamily: icone.fontFamily,
        package: icone.fontPackage,
        color: Colors.white,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  texto.paint(
    tela,
    Offset(centro.dx - texto.width / 2, centro.dy - texto.height / 2),
  );

  final imagem = await gravador.endRecording().toImage(
    largura.toInt(),
    altura.toInt(),
  );
  final dados = await imagem.toByteData(format: ui.ImageByteFormat.png);

  return BitmapDescriptor.bytes(
    dados!.buffer.asUint8List(),
    width: 36,
    height: 44,
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:heco/models/contentor.dart';
import 'package:heco/models/estado_contentor.dart';
import 'package:heco/models/municipio.dart';
import 'package:heco/models/previsao.dart';

void main() {
  final moscavide = Municipio.deJson({
    'id': 1,
    'nome': 'Moscavide',
    'limite': {
      'type': 'MultiPolygon',
      'coordinates': [
        [
          [
            [-9.105162, 38.775025],
            [-9.099425, 38.775168],
            [-9.0996207855, 38.7830226965],
            [-9.1053577855, 38.7828796965],
            [-9.105162, 38.775025],
          ],
        ],
      ],
    },
  });

  test('ponto no polígono do município', () {
    expect(moscavide.contem(38.778, -9.102), isTrue);
    expect(moscavide.contem(38.75, -9.102), isFalse);
  });

  test('contentor lido da API, com código QR', () {
    final c = Contentor.deJson({
      'id': 1,
      'codigo': 'HECO-0001',
      'municipio_id': 1,
      'tipo': 'Embalagens',
      'estado_atual': 'médio',
      'latitude': 38.778,
      'longitude': -9.102,
      'verificado': 1,
      'atualizado_em': '2026-12-13T10:00:00.000Z',
    });
    expect(c.codigo, 'HECO-0001');
    expect(c.estado, EstadoContentor.medio);
    expect(c.verificado, isTrue);
  });

  test('previsão lida da API', () {
    final p = Previsao.deJson({
      'estado': 'previsto',
      'previsto_em': '2026-12-15T04:57:00.000Z',
      'janela_inicio': '2026-12-15T02:44:00.000Z',
      'janela_fim': '2026-12-15T07:00:00.000Z',
      'ciclos': 6,
    });
    expect(p.estado, 'previsto');
    expect(p.ciclos, 6);
    expect(p.janelaFim!.isAfter(p.previstoEm!), isTrue);
  });
}

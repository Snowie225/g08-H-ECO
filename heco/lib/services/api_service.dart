import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/config.dart';
import '../models/contentor.dart';
import '../models/estado_contentor.dart';
import '../models/indicadores.dart';
import '../models/municipio.dart';
import '../models/notificacao.dart';
import '../models/ocorrencia.dart';
import '../models/previsao.dart';
import '../models/rota_recolha.dart';
import '../models/utilizador.dart';

class ApiException implements Exception {
  final String mensagem;
  final bool semLigacao;
  final int? codigo;
  const ApiException(this.mensagem, {this.semLigacao = false, this.codigo});

  @override
  String toString() => mensagem;
}

class Api {
  static String? token;
  static Utilizador? utilizador;

  static bool get autenticado => token != null && utilizador != null;

  static final _preferencias = SharedPreferencesAsync();
  static const _chaveToken = 'heco_token';
  static const _chaveUtilizador = 'heco_utilizador';
  static const _chaveGuardarSessao = 'guardar_sessao';
  static Map<String, dynamic>? _dadosUtilizador;

  static Map<String, String> get cabecalhoSessao =>
      token == null ? {} : {'Authorization': 'Bearer $token'};

  static Future<dynamic> _tratar(
    Future<http.StreamedResponse> envio, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    http.Response resposta;
    try {
      final enviada = await envio.timeout(timeout);
      resposta = await http.Response.fromStream(enviada).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        'O servidor demorou demasiado a responder.',
        semLigacao: true,
      );
    } on http.ClientException {
      throw const ApiException(
        'Não foi possível ligar ao servidor. Verifique a ligação à internet.',
        semLigacao: true,
      );
    }

    dynamic dados;
    if (resposta.bodyBytes.isNotEmpty) {
      try {
        dados = jsonDecode(utf8.decode(resposta.bodyBytes));
      } on FormatException {
        throw const ApiException('Resposta inesperada do servidor.');
      }
    }

    if (resposta.statusCode >= 400) {
      if (resposta.statusCode == 401 && token != null) {
        await terminarSessao();
      }
      final mensagem = dados is Map
          ? (dados['erro'] ?? dados['mensagem']) as String?
          : null;
      throw ApiException(
        mensagem ?? 'Erro ${resposta.statusCode} no servidor.',
        codigo: resposta.statusCode,
      );
    }

    return dados;
  }

  static Future<dynamic> _pedir(
    String metodo,
    String caminho, {
    Map<String, dynamic>? corpo,
    Duration timeout = const Duration(seconds: 20),
  }) {
    final pedido = http.Request(metodo, Uri.parse('$apiUrl$caminho'));
    pedido.headers['Content-Type'] = 'application/json';
    pedido.headers.addAll(cabecalhoSessao);
    if (corpo != null) {
      pedido.body = jsonEncode(corpo);
    }
    return _tratar(pedido.send(), timeout: timeout);
  }


  static Future<bool> guardarSessaoAtiva() async {
    return await _preferencias.getBool(_chaveGuardarSessao) ?? true;
  }

  static Future<void> definirGuardarSessao(bool guardar) async {
    await _preferencias.setBool(_chaveGuardarSessao, guardar);
    if (!guardar) {
      await _preferencias.remove(_chaveToken);
      await _preferencias.remove(_chaveUtilizador);
    } else if (token != null && _dadosUtilizador != null) {
      await _preferencias.setString(_chaveToken, token!);
      await _preferencias.setString(
        _chaveUtilizador,
        jsonEncode(_dadosUtilizador),
      );
    }
  }

  static Future<void> terminarSessao() async {
    token = null;
    utilizador = null;
    _dadosUtilizador = null;
    await _preferencias.remove(_chaveToken);
    await _preferencias.remove(_chaveUtilizador);
  }

  static Future<void> limparDadosLocais() async {
    await terminarSessao();
    await _preferencias.remove(_chaveGuardarSessao);
    await _preferencias.remove('mostrar_localizacao_mapa');
  }

  static Future<void> _guardarSessao(dynamic dados) async {
    token = dados['token'] as String;
    final json = dados['utilizador'] as Map<String, dynamic>;
    _dadosUtilizador = json;
    utilizador = Utilizador.deJson(json);
    if (await guardarSessaoAtiva()) {
      await _preferencias.setString(_chaveToken, token!);
      await _preferencias.setString(_chaveUtilizador, jsonEncode(json));
    }
  }

  static Future<bool> restaurarSessao() async {
    if (!await guardarSessaoAtiva()) return false;
    final guardado = await _preferencias.getString(_chaveToken);
    final dadosUtilizador = await _preferencias.getString(_chaveUtilizador);
    if (guardado == null || dadosUtilizador == null) return false;
    token = guardado;
    _dadosUtilizador = jsonDecode(dadosUtilizador) as Map<String, dynamic>;
    utilizador = Utilizador.deJson(_dadosUtilizador!);
    try {
      final dados = await _pedir('GET', '/auth/eu');
      _dadosUtilizador = dados as Map<String, dynamic>;
      utilizador = Utilizador.deJson(_dadosUtilizador!);
      return true;
    } on ApiException catch (e) {
      return e.semLigacao && autenticado;
    }
  }

  static Future<void> entrar(String email, String palavraPasse) async {
    final dados = await _pedir(
      'POST',
      '/auth/entrar',
      corpo: {'email': email, 'palavra_passe': palavraPasse},
    );
    await _guardarSessao(dados);
  }

  static Future<void> registar(
    String nome,
    String email,
    String palavraPasse,
  ) async {
    final dados = await _pedir(
      'POST',
      '/auth/registo',
      corpo: {'nome': nome, 'email': email, 'palavra_passe': palavraPasse},
    );
    await _guardarSessao(dados);
  }

  static Future<void> eliminarConta() async {
    await _pedir('DELETE', '/auth/eu');
    await terminarSessao();
  }



  static Future<List<Municipio>> listarMunicipios() async {
    final dados = await _pedir('GET', '/municipios') as List;
    if (dados.isEmpty) {
      throw const ApiException('Não existem municípios na base de dados.');
    }
    return dados
        .map((m) => Municipio.deJson(m as Map<String, dynamic>))
        .toList();
  }

  static Future<Municipio> obterMunicipio() async {
    return (await listarMunicipios()).first;
  }

  static Future<List<Contentor>> listarContentores(
    int municipioId, {
    String? tipo,
  }) async {
    final filtro = tipo == null ? '' : '?tipo=${Uri.encodeQueryComponent(tipo)}';
    final dados = await _pedir(
      'GET',
      '/municipios/$municipioId/contentores$filtro',
    );
    return (dados as List)
        .map((c) => Contentor.deJson(c as Map<String, dynamic>))
        .toList();
  }

  static Future<List<String>> listarTipos(int municipioId) async {
    final dados = await _pedir('GET', '/municipios/$municipioId/tipos');
    return (dados as List).map((t) => t as String).toList();
  }

  static Future<Contentor> contentorPorCodigo(String codigo) async {
    final dados = await _pedir(
      'GET',
      '/contentores/codigo/${Uri.encodeComponent(codigo.trim().toUpperCase())}',
    );
    return Contentor.deJson(dados as Map<String, dynamic>);
  }

  static Future<Contentor> obterContentor(int id) async {
    final dados = await _pedir('GET', '/contentores/$id');
    return Contentor.deJson(dados as Map<String, dynamic>);
  }

  static Future<Previsao> previsao(int contentorId) async {
    final dados = await _pedir('GET', '/contentores/$contentorId/previsao');
    return Previsao.deJson(dados as Map<String, dynamic>);
  }

  static Future<Contentor> criarContentor({
    required int municipioId,
    required String tipo,
    required double latitude,
    required double longitude,
  }) async {
    final dados = await _pedir(
      'POST',
      '/contentores',
      corpo: {
        'municipio_id': municipioId,
        'tipo': tipo,
        'estado_atual': EstadoContentor.vazio.valorApi,
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return Contentor.deJson(dados as Map<String, dynamic>);
  }


  static Future<Ocorrencia> criarOcorrencia({
    required int contentorId,
    required EstadoContentor estado,
    required Uint8List foto,
    required double latitude,
    required double longitude,
    required DateTime capturadaEm,
    String? descricao,
  }) async {
    final pedido = http.MultipartRequest(
      'POST',
      Uri.parse('$apiUrl/ocorrencias'),
    );
    pedido.headers.addAll(cabecalhoSessao);
    pedido.fields['contentor_id'] = '$contentorId';
    pedido.fields['estado_reportado'] = estado.valorApi;
    pedido.fields['latitude'] = '$latitude';
    pedido.fields['longitude'] = '$longitude';
    pedido.fields['foto_capturada_em'] = capturadaEm.toUtc().toIso8601String();
    if (descricao != null && descricao.trim().isNotEmpty) {
      pedido.fields['descricao'] = descricao.trim();
    }
    pedido.files.add(
      http.MultipartFile.fromBytes(
        'foto',
        foto,
        filename: 'foto.jpg',
        contentType: MediaType('image', 'jpeg'),
      ),
    );
    final dados = await _tratar(pedido.send());
    return Ocorrencia.deJson(dados as Map<String, dynamic>);
  }

  static String urlFoto(int ocorrenciaId) =>
      '$apiUrl/ocorrencias/$ocorrenciaId/foto';

  static Future<List<Ocorrencia>> minhasOcorrencias() async {
    final dados = await _pedir(
      'GET',
      '/ocorrencias?utilizador_id=${utilizador!.id}',
    );
    return _listaOcorrencias(dados);
  }

  static Future<List<Ocorrencia>> ocorrenciasPendentes() async {
    final dados = await _pedir('GET', '/ocorrencias?estado_validacao=pendente');
    return _listaOcorrencias(dados);
  }

  static List<Ocorrencia> _listaOcorrencias(dynamic dados) {
    return (dados as List)
        .map((o) => Ocorrencia.deJson(o as Map<String, dynamic>))
        .toList();
  }

  static Future<void> validarOcorrencia(int id, String estadoValidacao) async {
    await _pedir(
      'PATCH',
      '/ocorrencias/$id/estado',
      corpo: {'estado_validacao': estadoValidacao},
    );
  }

  static Future<void> marcarRecolhido(int contentorId) async {
    await _pedir(
      'PATCH',
      '/contentores/$contentorId/estado',
      corpo: {'estado': EstadoContentor.vazio.valorApi},
    );
  }

  static Future<RotaRecolha> calcularRotaRecolha({
    required double latitude,
    required double longitude,
  }) async {
    final dados = await _pedir(
      'POST',
      '/recolha/rota',
      corpo: {'latitude': latitude, 'longitude': longitude},
      timeout: const Duration(seconds: 100),
    );
    return RotaRecolha.deJson(dados as Map<String, dynamic>);
  }


  static Future<List<Notificacao>> listarNotificacoes() async {
    final dados = await _pedir('GET', '/notificacoes');
    return (dados as List)
        .map((n) => Notificacao.deJson(n as Map<String, dynamic>))
        .toList();
  }

  static Future<Indicadores> indicadores({int dias = 30}) async {
    final dados = await _pedir('GET', '/indicadores?dias=$dias');
    return Indicadores.deJson(dados as Map<String, dynamic>);
  }
}

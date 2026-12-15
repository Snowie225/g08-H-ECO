import * as contentorModel from "../models/contentorModel.js";
import * as municipioModel from "../models/municipioModel.js";
import { pontoDentro } from "./geografia.js";
import { obterId, responderErro } from "./erros.js";
import { preverContentor } from "../services/previsaoServico.js";

const estados = ["vazio", "médio", "cheio"];

function validarDados(dados) {
  return (
    Number.isInteger(dados.municipio_id) &&
    dados.municipio_id > 0 &&
    typeof dados.tipo === "string" &&
    dados.tipo.trim().length > 0 &&
    estados.includes(dados.estado_atual) &&
    typeof dados.latitude === "number" &&
    dados.latitude >= -90 &&
    dados.latitude <= 90 &&
    typeof dados.longitude === "number" &&
    dados.longitude >= -180 &&
    dados.longitude <= 180
  );
}

function verificarLocalizacao(dados, res, seguir) {
  municipioModel.obter(dados.municipio_id, (erro, municipio) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar município.");
    }
    if (!municipio) {
      return res.status(400).json({ erro: "O município indicado não existe." });
    }
    if (!pontoDentro(municipio.limite, dados.latitude, dados.longitude)) {
      return res.status(400).json({
        erro: "As coordenadas estão fora do limite do município (verifique a latitude e a longitude).",
      });
    }
    seguir();
  });
}

export function listar(req, res) {
  const filtros = {};

  if (req.query.municipio_id !== undefined) {
    filtros.municipio_id = Number(req.query.municipio_id);

    if (!Number.isInteger(filtros.municipio_id) || filtros.municipio_id < 1) {
      return res.status(400).json({ erro: "ID de município inválido." });
    }
  }

  if (req.query.estado !== undefined) {
    if (!estados.includes(req.query.estado)) {
      return res.status(400).json({ erro: "Estado inválido." });
    }

    filtros.estado = req.query.estado;
  }

  if (req.query.tipo !== undefined) {
    filtros.tipo = String(req.query.tipo);
  }

  contentorModel.listar(filtros, (erro, contentores) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar contentores.");
    }

    res.json(contentores);
  });
}

export function obter(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  contentorModel.obter(id, (erro, contentor) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar contentor.");
    }

    if (!contentor) {
      return res.status(404).json({ erro: "Contentor não encontrado." });
    }

    res.json(contentor);
  });
}

export function criar(req, res) {
  const dados = req.body;

  if (!dados || !validarDados(dados)) {
    return res.status(400).json({ erro: "Dados do contentor inválidos." });
  }

  dados.tipo = dados.tipo.trim();

  verificarLocalizacao(dados, res, () => {
    contentorModel.criar(dados, (erro, contentor) => {
      if (erro) {
        return responderErro(res, erro, "Erro ao criar contentor.");
      }

      res.status(201).json(contentor);
    });
  });
}

export function atualizar(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  const dados = req.body;

  if (!dados || !validarDados(dados)) {
    return res.status(400).json({ erro: "Dados do contentor inválidos." });
  }

  dados.tipo = dados.tipo.trim();

  verificarLocalizacao(dados, res, () => {
    contentorModel.atualizar(id, dados, (erro, contentor) => {
      if (erro) {
        return responderErro(res, erro, "Erro ao atualizar contentor.");
      }

      if (!contentor) {
        return res.status(404).json({ erro: "Contentor não encontrado." });
      }

      res.json(contentor);
    });
  });
}

export function atualizarEstado(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  const estado = req.body?.estado;

  if (!estados.includes(estado)) {
    return res.status(400).json({ erro: "Estado inválido." });
  }

  contentorModel.atualizarEstado(id, estado, (erro, contentor) => {
    if (erro) {
      return responderErro(
        res,
        erro,
        "Erro ao actualizar o estado do contentor.",
      );
    }

    if (!contentor) {
      return res.status(404).json({ erro: "Contentor não encontrado." });
    }

    res.json(contentor);
  });
}

export function remover(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  contentorModel.remover(id, (erro, removido) => {
    if (erro) {
      if (erro.code === "ER_ROW_IS_REFERENCED_2") {
        return res.status(409).json({
          erro: "Este contentor tem histórico, ocorrências ou notificações associadas e não pode ser eliminado.",
        });
      }
      return responderErro(res, erro, "Erro ao eliminar contentor.");
    }

    if (!removido) {
      return res.status(404).json({ erro: "Contentor não encontrado." });
    }

    res.status(204).end();
  });
}

export function obterPorCodigo(req, res) {
  const codigo = String(req.params.codigo || "").trim().toUpperCase();

  if (!/^HECO-\d{4,}$/.test(codigo)) {
    return res.status(400).json({ erro: "Código de contentor inválido (ex.: HECO-0001)." });
  }

  contentorModel.obterPorCodigo(codigo, (erro, contentor) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar contentor.");
    }

    if (!contentor) {
      return res.status(404).json({ erro: "Não existe nenhum contentor com este código." });
    }

    res.json(contentor);
  });
}

export function previsao(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  contentorModel.obter(id, (erro, contentor) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar contentor.");
    }

    if (!contentor) {
      return res.status(404).json({ erro: "Contentor não encontrado." });
    }

    preverContentor(contentor, (erro, resultado) => {
      if (erro) {
        return responderErro(res, erro, "Erro ao calcular a previsão.");
      }

      res.json(resultado);
    });
  });
}

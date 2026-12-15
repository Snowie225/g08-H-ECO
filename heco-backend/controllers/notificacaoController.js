import * as notificacaoModel from "../models/notificacaoModel.js";
import { obterId, responderErro } from "./erros.js";

export function listar(req, res) {
  notificacaoModel.listar(req.utilizador, (erro, notificacoes) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar notificações.");
    }

    res.json(notificacoes);
  });
}

export function obter(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  notificacaoModel.obter(id, req.utilizador.municipio_id, (erro, notificacao) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar notificação.");
    }

    if (!notificacao) {
      return res.status(404).json({ erro: "Notificação não encontrada." });
    }

    res.json(notificacao);
  });
}

export function criar(req, res) {
  const dados = req.body;

  if (
    !dados ||
    !Number.isInteger(dados.contentor_id) ||
    dados.contentor_id < 1 ||
    typeof dados.mensagem !== "string" ||
    !dados.mensagem.trim()
  ) {
    return res.status(400).json({ erro: "Dados da notificação inválidos." });
  }

  notificacaoModel.criar(dados, req.utilizador.municipio_id, (erro, notificacao) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao criar notificação.");
    }
    if (!notificacao) {
      return res.status(404).json({ erro: "Contentor não encontrado neste município." });
    }

    res.status(201).json(notificacao);
  });
}

export function marcarEntregue(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  notificacaoModel.marcarEntregue(id, req.utilizador.municipio_id, (erro, notificacao) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao actualizar notificação.");
    }

    if (!notificacao) {
      return res.status(404).json({ erro: "Notificação não encontrada." });
    }

    res.json(notificacao);
  });
}

export function remover(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  notificacaoModel.remover(id, req.utilizador.municipio_id, (erro, removida) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao eliminar notificação.");
    }

    if (!removida) {
      return res.status(404).json({ erro: "Notificação não encontrada." });
    }

    res.status(204).end();
  });
}

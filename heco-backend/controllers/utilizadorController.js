import * as utilizadorModel from "../models/utilizadorModel.js";
import { obterId, responderErro } from "./erros.js";

const tipos = ["administrador", "gestor municipal", "operador", "cidadão"];

function emailValido(email) {
  return typeof email === "string" && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

function municipioValido(id) {
  return Number.isInteger(id) && id > 0;
}

export function listar(req, res) {
  utilizadorModel.listar((erro, utilizadores) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar utilizadores.");
    }

    res.json(utilizadores);
  });
}

export function obter(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  const gestao = ["administrador", "gestor municipal"].includes(req.utilizador.tipo);
  if (!gestao && req.utilizador.id !== id) {
    return res.status(403).json({ erro: "Não tem permissão para esta operação." });
  }

  utilizadorModel.obter(id, (erro, utilizador) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar utilizador.");
    }

    if (!utilizador) {
      return res.status(404).json({ erro: "Utilizador não encontrado." });
    }

    res.json(utilizador);
  });
}

export function criar(req, res) {
  const dados = req.body;

  if (
    !dados ||
    typeof dados.nome !== "string" ||
    !dados.nome.trim() ||
    !emailValido(dados.email) ||
    typeof dados.palavra_passe !== "string" ||
    dados.palavra_passe.length < 8 ||
    !tipos.includes(dados.tipo) ||
    !municipioValido(dados.municipio_id)
  ) {
    return res.status(400).json({ erro: "Dados do utilizador inválidos." });
  }


  utilizadorModel.criar(dados, (erro, utilizador) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao criar utilizador.");
    }

    res.status(201).json(utilizador);
  });
}

export function atualizar(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  const dados = req.body;

  if (
    !dados ||
    typeof dados.nome !== "string" ||
    !dados.nome.trim() ||
    !emailValido(dados.email) ||
    !tipos.includes(dados.tipo) ||
    !municipioValido(dados.municipio_id) ||
    typeof dados.ativo !== "boolean"
  ) {
    return res.status(400).json({ erro: "Dados do utilizador inválidos." });
  }

  utilizadorModel.atualizar(id, dados, (erro, utilizador) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao actualizar utilizador.");
    }

    if (!utilizador) {
      return res.status(404).json({ erro: "Utilizador não encontrado." });
    }

    res.json(utilizador);
  });
}

export function remover(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  utilizadorModel.remover(id, (erro, removido) => {
    if (erro) {
      if (erro.code === "ER_ROW_IS_REFERENCED_2") {
        return res.status(409).json({
          erro: "Este utilizador tem ocorrências associadas. Para preservar o histórico, a conta não pode ser eliminada fisicamente.",
        });
      }
      return responderErro(res, erro, "Erro ao eliminar utilizador.");
    }

    if (!removido) {
      return res.status(404).json({ erro: "Utilizador não encontrado." });
    }

    res.status(204).end();
  });
}

export function alterarPalavraPasse(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  if (req.utilizador.id !== id && req.utilizador.tipo !== "administrador") {
    return res
      .status(403)
      .json({ erro: "Não tem permissão para esta operação." });
  }

  const palavraPasse = req.body?.palavra_passe;

  if (typeof palavraPasse !== "string" || palavraPasse.length < 8) {
    return res
      .status(400)
      .json({ erro: "A palavra-passe deve ter pelo menos 8 caracteres." });
  }

  utilizadorModel.definirPalavraPasse(id, palavraPasse, (erro, alterada) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao alterar a palavra-passe.");
    }

    if (!alterada) {
      return res.status(404).json({ erro: "Utilizador não encontrado." });
    }

    res.status(204).end();
  });
}

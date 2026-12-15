import * as utilizadorModel from "../models/utilizadorModel.js";
import * as municipioModel from "../models/municipioModel.js";
import { criarToken } from "./token.js";
import { responderErro } from "./erros.js";

function emailValido(email) {
  return typeof email === "string" && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

export function registar(req, res) {
  const dados = req.body;

  if (
    !dados ||
    typeof dados.nome !== "string" ||
    !dados.nome.trim() ||
    !emailValido(dados.email) ||
    typeof dados.palavra_passe !== "string" ||
    dados.palavra_passe.length < 8
  ) {
    return res.status(400).json({
      erro: "Indique o nome, um email válido e uma palavra-passe com pelo menos 8 caracteres.",
    });
  }

  const criarConta = (municipioId) => {
    const novo = {
      nome: dados.nome.trim(),
      email: dados.email.trim().toLowerCase(),
      palavra_passe: dados.palavra_passe,
      tipo: "cidadão",
      municipio_id: municipioId,
    };

    utilizadorModel.criar(novo, (erro, utilizador) => {
      if (erro) return responderErro(res, erro, "Erro ao criar conta.");
      res.status(201).json({ token: criarToken(utilizador.id), utilizador });
    });
  };

  if (dados.municipio_id !== undefined) {
    const municipioId = Number(dados.municipio_id);
    if (!Number.isInteger(municipioId) || municipioId < 1) {
      return res.status(400).json({ erro: "Município inválido." });
    }
    municipioModel.obter(municipioId, (erro, municipio) => {
      if (erro) return responderErro(res, erro, "Erro ao consultar município.");
      if (!municipio) return res.status(400).json({ erro: "O município indicado não existe." });
      criarConta(municipio.id);
    });
    return;
  }

  municipioModel.listar((erro, municipios) => {
    if (erro) return responderErro(res, erro, "Erro ao consultar municípios.");
    if (!municipios.length) {
      return res.status(503).json({ erro: "Não existe qualquer município configurado para o registo." });
    }
    criarConta(municipios[0].id);
  });
}

export function entrar(req, res) {
  const dados = req.body;

  if (
    !dados ||
    !emailValido(dados.email) ||
    typeof dados.palavra_passe !== "string" ||
    !dados.palavra_passe
  ) {
    return res.status(400).json({ erro: "Indique o email e a palavra-passe." });
  }

  utilizadorModel.autenticar(
    dados.email.trim().toLowerCase(),
    dados.palavra_passe,
    (erro, utilizador) => {
      if (erro) {
        return responderErro(res, erro, "Erro ao iniciar sessão.");
      }
      if (!utilizador) {
        return res
          .status(401)
          .json({ erro: "Email ou palavra-passe incorretos." });
      }
      res.json({ token: criarToken(utilizador.id), utilizador });
    },
  );
}

export function eu(req, res) {
  res.json(req.utilizador);
}

export function eliminarConta(req, res) {
  if (req.utilizador.tipo !== "cidadão") {
    return res.status(403).json({
      erro: "As contas da equipa municipal são eliminadas pelo administrador.",
    });
  }

  utilizadorModel.anonimizar(req.utilizador.id, (erro) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao eliminar a conta.");
    }
    res.status(204).end();
  });
}

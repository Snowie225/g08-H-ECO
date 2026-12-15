import * as historicoModel from "../models/historicoModel.js";
import { obterId, responderErro } from "./erros.js";

export function listar(req, res) {
  historicoModel.listar((erro, historico) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar histórico.");
    }

    res.json(historico);
  });
}

export function porContentor(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  historicoModel.porContentor(id, (erro, historico) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar histórico.");
    }

    res.json(historico);
  });
}

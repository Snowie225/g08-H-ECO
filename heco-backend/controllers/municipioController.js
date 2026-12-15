import * as municipioModel from "../models/municipioModel.js";
import * as contentorModel from "../models/contentorModel.js";
import { pontoDentro } from "./geografia.js";
import { obterId, responderErro } from "./erros.js";

export function listar(req, res) {
  municipioModel.listar((erro, municipios) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar municípios.");
    }

    res.json(municipios);
  });
}

export function obter(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  municipioModel.obter(id, (erro, municipio) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar município.");
    }

    if (!municipio) {
      return res.status(404).json({ erro: "Município não encontrado." });
    }

    res.json(municipio);
  });
}

export function contentores(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  municipioModel.obter(id, (erro, municipio) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar município.");
    }
    if (!municipio) {
      return res.status(404).json({ erro: "Município não encontrado." });
    }
    const filtros = { municipio_id: id };
    if (req.query.tipo !== undefined) filtros.tipo = String(req.query.tipo);
    contentorModel.listar(filtros, (erro, lista) => {
      if (erro) {
        return responderErro(res, erro, "Erro ao consultar contentores.");
      }
      res.json(
        lista.filter((c) =>
          pontoDentro(municipio.limite, c.latitude, c.longitude),
        ),
      );
    });
  });
}

export function tipos(req, res) {
  const id = obterId(req, res);
  if (id === null) return;

  contentorModel.tipos(id, (erro, lista) => {
    if (erro) {
      return responderErro(res, erro, "Erro ao consultar os tipos de contentor.");
    }
    res.json(lista);
  });
}

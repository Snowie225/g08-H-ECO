import { unlink, existsSync } from "node:fs";
import path from "node:path";
import * as ocorrenciaModel from "../models/ocorrenciaModel.js";
import * as contentorModel from "../models/contentorModel.js";
import { distanciaMetros } from "./geografia.js";
import { pastaFotos } from "../middleware/upload.js";

const estadosReportaveis = ["médio", "cheio"];
const estadosValidacao = ["pendente", "aprovada", "rejeitada"];
const prioridades = ["média", "alta"];
const equipa = ["administrador", "gestor municipal", "operador"];

const distanciaMaxima = Number(process.env.DISTANCIA_MAXIMA_M || 50);
const idadeMaximaFotoMin = Number(process.env.IDADE_MAXIMA_FOTO_MIN || 120);
const intervaloMinimoMin = Number(process.env.INTERVALO_MINIMO_MIN || 30);

function erro(res, estado, mensagem) {
  return res.status(estado).json({ erro: mensagem, mensagem });
}

function apagarFoto(req) {
  if (req.file) unlink(req.file.path, () => {});
}

function eEquipa(utilizador) {
  return equipa.includes(utilizador.tipo);
}

export function listar(req, res) {
  const filtros = {};
  const q = req.query;

  if (q.estado_validacao !== undefined) {
    if (!estadosValidacao.includes(q.estado_validacao)) {
      return erro(res, 400, "Estado de validação inválido.");
    }
    filtros.estado_validacao = q.estado_validacao;
  }
  if (q.prioridade !== undefined) {
    if (!prioridades.includes(q.prioridade)) {
      return erro(res, 400, "Prioridade inválida.");
    }
    filtros.prioridade = q.prioridade;
  }
  if (q.utilizador_id !== undefined) {
    const id = Number(q.utilizador_id);
    if (!Number.isInteger(id) || id < 1) {
      return erro(res, 400, "ID de utilizador inválido.");
    }
    filtros.utilizador_id = id;
  }

  filtros.municipio_id = req.utilizador.municipio_id;
  if (!eEquipa(req.utilizador)) filtros.utilizador_id = req.utilizador.id;

  ocorrenciaModel.listar(filtros, (falha, ocorrencias) => {
    if (falha) {
      console.error(falha);
      return erro(res, 500, "Erro ao consultar ocorrências.");
    }
    res.json(ocorrencias);
  });
}

function obterPermitida(req, res, seguir) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id < 1) {
    return erro(res, 400, "ID inválido.");
  }
  ocorrenciaModel.obter(id, (falha, ocorrencia) => {
    if (falha) {
      console.error(falha);
      return erro(res, 500, "Erro ao consultar ocorrência.");
    }
    if (
      !ocorrencia ||
      ocorrencia.municipio_id !== req.utilizador.municipio_id ||
      (!eEquipa(req.utilizador) && ocorrencia.utilizador_id !== req.utilizador.id)
    ) {
      return erro(res, 404, "Ocorrência não encontrada.");
    }
    seguir(ocorrencia);
  });
}

export function obter(req, res) {
  obterPermitida(req, res, (ocorrencia) => res.json(ocorrencia));
}

export function foto(req, res) {
  obterPermitida(req, res, (ocorrencia) => {
    const ficheiro = path.join(pastaFotos, path.basename(ocorrencia.chave_armazenamento));
    if (!ocorrencia.tem_foto || !existsSync(ficheiro)) {
      return erro(res, 404, "Esta ocorrência não tem fotografia.");
    }
    res.sendFile(ficheiro);
  });
}

export function criar(req, res) {
  const b = req.body || {};
  const contentorId = Number(b.contentor_id);
  const latitude = Number(b.latitude);
  const longitude = Number(b.longitude);
  const capturadaEm = b.foto_capturada_em ? new Date(b.foto_capturada_em) : new Date();

  const falhar = (estado, mensagem) => {
    apagarFoto(req);
    return erro(res, estado, mensagem);
  };

  if (!Number.isInteger(contentorId) || contentorId < 1) {
    return falhar(400, "Contentor inválido.");
  }
  if (!estadosReportaveis.includes(b.estado_reportado)) {
    return falhar(400, "Só é possível reportar «médio» ou «cheio».");
  }
  if (!req.file) {
    return falhar(400, "A fotografia do contentor é obrigatória.");
  }
  if (!Number.isFinite(latitude) || !Number.isFinite(longitude) || Math.abs(latitude) > 90 || Math.abs(longitude) > 180) {
    return falhar(400, "A localização do telemóvel é obrigatória.");
  }
  if (Number.isNaN(capturadaEm.getTime()) || capturadaEm > new Date(Date.now() + 5 * 60000)) {
    return falhar(400, "Data da fotografia inválida.");
  }
  if (Date.now() - capturadaEm.getTime() > idadeMaximaFotoMin * 60000) {
    return falhar(422, `A fotografia tem mais de ${idadeMaximaFotoMin} minutos. Tire uma nova fotografia.`);
  }
  if (typeof b.descricao === "string" && b.descricao.length > 300) {
    return falhar(400, "A observação tem no máximo 300 caracteres.");
  }

  contentorModel.obter(contentorId, (falha, contentor) => {
    if (falha) {
      apagarFoto(req);
      console.error(falha);
      return erro(res, 500, "Erro ao consultar o contentor.");
    }
    if (!contentor || contentor.municipio_id !== req.utilizador.municipio_id) {
      return falhar(404, "Contentor não encontrado neste município.");
    }

    const distancia = distanciaMetros(latitude, longitude, contentor.latitude, contentor.longitude);
    if (distancia > distanciaMaxima) {
      return falhar(
        422,
        `Está a ${Math.round(distancia)} m do contentor. Aproxime-se (máximo ${distanciaMaxima} m) para reportar.`,
      );
    }

    ocorrenciaModel.reporteRecente(req.utilizador.id, contentorId, intervaloMinimoMin, (falha, recente) => {
      if (falha) {
        apagarFoto(req);
        console.error(falha);
        return erro(res, 500, "Erro ao verificar reportes anteriores.");
      }
      if (recente) {
        return falhar(429, `Já reportou este contentor há menos de ${intervaloMinimoMin} minutos.`);
      }

      const dados = {
        utilizador_id: req.utilizador.id,
        contentor_id: contentorId,
        estado_reportado: b.estado_reportado,
        prioridade: b.estado_reportado === "cheio" ? "alta" : "média",
        descricao: typeof b.descricao === "string" && b.descricao.trim() ? b.descricao.trim() : null,
        chave_armazenamento: req.file.filename,
      };

      ocorrenciaModel.criar(dados, (falha, ocorrencia) => {
        if (falha) {
          apagarFoto(req);
          if (falha.status === 409) {
            return erro(res, 409, falha.message);
          }
          console.error(falha);
          return erro(res, 500, "Erro ao criar ocorrência.");
        }
        res.status(201).json(ocorrencia);
      });
    });
  });
}

export function atualizarEstado(req, res) {
  const id = Number(req.params.id);
  const estado = req.body?.estado_validacao;

  if (!Number.isInteger(id) || id < 1) {
    return erro(res, 400, "ID inválido.");
  }
  if (!["aprovada", "rejeitada"].includes(estado)) {
    return erro(res, 400, "O estado de validação tem de ser «aprovada» ou «rejeitada».");
  }

  obterPermitida(req, res, () => {
    ocorrenciaModel.atualizarEstado(id, estado, (falha, ocorrencia) => {
      if (falha) {
        console.error(falha);
        return erro(res, 500, "Erro ao atualizar estado.");
      }
      if (!ocorrencia) return erro(res, 404, "Ocorrência não encontrada.");
      res.json(ocorrencia);
    });
  });
}

export function remover(req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id < 1) {
    return erro(res, 400, "ID inválido.");
  }
  obterPermitida(req, res, (ocorrencia) => {
    ocorrenciaModel.remover(id, (falha, removido) => {
      if (falha) {
        console.error(falha);
        return erro(res, 500, "Erro ao remover ocorrência.");
      }
      if (!removido) return erro(res, 404, "Ocorrência não encontrada.");
      const ficheiro = path.join(pastaFotos, path.basename(ocorrencia.chave_armazenamento));
      if (existsSync(ficheiro)) unlink(ficheiro, () => {});
      res.status(204).send();
    });
  });
}

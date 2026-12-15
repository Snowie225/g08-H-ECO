import * as municipioModel from "../models/municipioModel.js";
import * as contentorModel from "../models/contentorModel.js";
import { calcularRotaRecolha } from "../rotas/servicoRota.js";

function responderErro(res, erro) {
  console.error("Erro no cálculo da rota:", erro.causa || erro.message);
  res.status(erro.status || 500).json({
    erro: erro.status ? erro.message : "Não foi possível calcular o percurso de recolha.",
  });
}

export function calcular(req, res) {
  const latitude = Number(req.body?.latitude);
  const longitude = Number(req.body?.longitude);
  const municipioId = Number(req.utilizador.municipio_id);

  if (
    !Number.isInteger(municipioId) ||
    municipioId < 1 ||
    !Number.isFinite(latitude) ||
    latitude < -90 ||
    latitude > 90 ||
    !Number.isFinite(longitude) ||
    longitude < -180 ||
    longitude > 180
  ) {
    return res.status(400).json({ erro: "Não foi possível validar o município ou a localização de partida." });
  }

  municipioModel.obter(municipioId, (erro, municipio) => {
    if (erro) return responderErro(res, erro);
    if (!municipio) {
      return res.status(404).json({ erro: "O município da conta já não existe." });
    }

    contentorModel.listar({ municipio_id: municipioId }, async (erro, todos) => {
      if (erro) return responderErro(res, erro);

      const porRecolher = todos.filter(
        (contentor) =>
          contentor.estado_atual !== "vazio" &&
          (contentor.verificado === 1 || contentor.verificado === true),
      );

      try {
        const rota = await calcularRotaRecolha({
          municipio,
          inicio: { latitude, longitude },
          contentores: porRecolher,
        });
        res.json(rota);
      } catch (falha) {
        responderErro(res, falha);
      }
    });
  });
}

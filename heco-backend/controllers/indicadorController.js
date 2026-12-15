import pool from "../models/connection.js";
import { responderErro } from "./erros.js";
import { media, mediana } from "../previsao/estatistica.js";

export function obter(req, res) {
  const municipioId = Number(req.utilizador.municipio_id);
  const dias = req.query.dias === undefined ? 30 : Number(req.query.dias);
  if (!Number.isInteger(municipioId) || municipioId < 1) {
    return res.status(400).json({ erro: "A conta não tem um município válido." });
  }
  if (!Number.isInteger(dias) || dias < 1 || dias > 365) {
    return res.status(400).json({ erro: "O período tem de estar entre 1 e 365 dias." });
  }
  const filtro = "c.municipio_id = ?";
  const v = [municipioId];

  const consultas = {
    estados: [`SELECT c.estado_atual AS estado, COUNT(*) AS total FROM contentores c WHERE ${filtro} GROUP BY c.estado_atual`, v],
    validacao: [
      `SELECT o.estado_validacao AS estado, COUNT(*) AS total
         FROM ocorrencias o JOIN contentores c ON c.id = o.contentor_id
        WHERE ${filtro} AND o.criado_em > NOW() - INTERVAL ? DAY GROUP BY o.estado_validacao`,
      [...v, dias],
    ],
    historico: [
      `SELECT h.contentor_id, h.estado, h.criado_em, c.tipo,
              CONCAT('HECO-', LPAD(c.id, 4, '0')) AS codigo
         FROM historico_contentores h JOIN contentores c ON c.id = h.contentor_id
        WHERE ${filtro} AND h.criado_em > NOW() - INTERVAL ? DAY ORDER BY h.contentor_id, h.criado_em, h.id`,
      [...v, dias],
    ],
  };

  const r = {};
  const nomes = Object.keys(consultas);
  let falta = nomes.length;
  let falhou = false;
  for (const nome of nomes) {
    pool.query(consultas[nome][0], consultas[nome][1], (erro, linhas) => {
      if (falhou) return;
      if (erro) {
        falhou = true;
        return responderErro(res, erro, "Erro ao calcular os indicadores.");
      }
      r[nome] = linhas;
      if (--falta === 0) res.json(montar(r, dias));
    });
  }
}

function montar(r, dias) {
  const esperas = [];
  const vezesCheio = {};
  for (let i = 0; i < r.historico.length; i++) {
    const h = r.historico[i];
    if (h.estado !== "cheio") continue;
    const chave = h.contentor_id;
    vezesCheio[chave] = vezesCheio[chave] || { contentor_id: chave, codigo: h.codigo, tipo: h.tipo, vezes: 0 };
    vezesCheio[chave].vezes += 1;
    const recolha = r.historico.slice(i + 1).find((x) => x.contentor_id === chave && x.estado === "vazio");
    if (recolha) esperas.push((new Date(recolha.criado_em) - new Date(h.criado_em)) / 3600000);
  }
  const porValidacao = Object.fromEntries(r.validacao.map((l) => [l.estado, l.total]));
  const decididas = (porValidacao.aprovada || 0) + (porValidacao.rejeitada || 0);
  return {
    periodo_dias: dias,
    contentores_por_estado: Object.fromEntries(r.estados.map((l) => [l.estado, l.total])),
    ocorrencias_por_validacao: porValidacao,
    taxa_aprovacao: decididas ? Math.round((100 * (porValidacao.aprovada || 0)) / decididas) : null,
    minutos_medios_ate_validar: null,
    horas_cheio_ate_recolha: esperas.length
      ? { recolhas: esperas.length, media: Math.round(media(esperas) * 10) / 10, mediana: Math.round(mediana(esperas) * 10) / 10 }
      : null,
    mais_vezes_cheios: Object.values(vezesCheio).sort((a, b) => b.vezes - a.vezes).slice(0, 5),
  };
}

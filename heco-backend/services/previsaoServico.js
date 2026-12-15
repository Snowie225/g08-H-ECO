import pool from "../models/connection.js";
import { perfilHorario, estimarK, prever } from "../previsao/modelo.js";

const horas = (data) =>
  new Date(data).getTime() / 3600000 - new Date(data).getTimezoneOffset() / 60;
const data = (h) => {
  const aprox = new Date(h * 3600000);
  return new Date((h + aprox.getTimezoneOffset() / 60) * 3600000);
};

export function ciclos(eventos) {
  const lista = [];
  let inicio = null;
  for (const e of eventos) {
    if (e.estado === "vazio") inicio = horas(e.criado_em);
    else if (e.estado === "cheio" && inicio !== null) {
      lista.push({ inicio, reporteCheio: horas(e.criado_em) });
      inicio = null;
    }
  }
  return { lista, inicioAtual: inicio };
}

export function preverContentor(contentor, callback) {
  pool.query(
    `SELECT h.contentor_id, h.estado, h.criado_em
       FROM historico_contentores h
       JOIN contentores c ON c.id = h.contentor_id
      WHERE c.municipio_id = ? AND h.criado_em > NOW() - INTERVAL 120 DAY
      ORDER BY h.criado_em, h.id`,
    [contentor.municipio_id],
    (erro, linhas) => {
      if (erro) return callback(erro);

      const base = { contentor_id: contentor.id, metodo: "regra dos trapézios + método da bisseção" };
      if (contentor.estado_atual === "cheio") {
        return callback(null, { ...base, estado: "cheio" });
      }

      const doContentor = linhas.filter((l) => l.contentor_id === contentor.id);
      const { lista, inicioAtual } = ciclos(doContentor);
      if (lista.length < 3 || inicioAtual === null) {
        return callback(null, { ...base, estado: "sem dados", ciclos: lista.length,
          mensagem: "São precisos pelo menos 3 ciclos registados para prever." });
      }

      const perfil = perfilHorario(
        linhas.filter((l) => l.estado === "cheio").map((l) => horas(l.criado_em)),
      );
      const est = estimarK(lista, perfil);
      const agora = horas(new Date());
      const central = prever(perfil, est.k, inicioAtual, agora);
      if (central.estado !== "previsto") {
        return callback(null, { ...base, estado: central.estado, ciclos: lista.length });
      }
      const cedo = prever(perfil, est.q3, inicioAtual, agora);
      const tarde = prever(perfil, est.q1, inicioAtual, agora);
      callback(null, {
        ...base,
        estado: "previsto",
        ciclos: Math.min(lista.length, 8),
        k: est.k,
        previsto_em: data(central.t).toISOString(),
        janela_inicio: cedo.estado === "previsto" ? data(cedo.t).toISOString() : new Date().toISOString(),
        janela_fim: tarde.estado === "previsto" ? data(tarde.t).toISOString() : null,
        iteracoes: central.iteracoes,
      });
    },
  );
}

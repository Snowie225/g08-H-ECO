import { heldKarp } from "./algoritmos.js";
import {
  descodificarPolyline,
  obterMatrizDistanciasGoogle,
  obterRotaGoogle,
} from "./googleRoutes.js";

function segundos(duracao) {
  if (typeof duracao === "number") return Math.ceil(duracao);
  const valor = Number.parseFloat(String(duracao || "0").replace(/s$/, ""));
  return Number.isFinite(valor) ? Math.ceil(valor) : 0;
}

function distanciaDaPerna(perna) {
  const distancia = Number(perna?.distanceMeters);
  return Number.isFinite(distancia) ? distancia : 0;
}

function criarInstrucao(passo) {
  const texto = passo.navigationInstruction?.instructions?.trim();
  const distancia = Number(passo.distanceMeters);
  return {
    tipo: "via",
    rua: null,
    texto: texto || "Continue pela via indicada.",
    distancia_m: Number.isFinite(distancia) ? Math.round(distancia) : 0,
  };
}

export async function calcularRotaRecolha({ inicio, contentores, fetchFn }) {
  if (!Array.isArray(contentores) || contentores.length === 0) {
    const erro = new Error("Não existem contentores médios ou cheios para recolher neste município.");
    erro.status = 422;
    throw erro;
  }

  if (contentores.length > 15) {
    const erro = new Error(
      "Existem mais de 15 paragens. Divida a recolha em dois percursos para garantir a solução óptima exacta.",
    );
    erro.status = 422;
    throw erro;
  }

  const pontos = [
    { latitude: Number(inicio.latitude), longitude: Number(inicio.longitude) },
    ...contentores.map((contentor) => ({
      latitude: Number(contentor.latitude),
      longitude: Number(contentor.longitude),
    })),
  ];

  const matriz = await obterMatrizDistanciasGoogle(
    pontos,
    process.env.GOOGLE_MAPS_ROUTES_API_KEY,
    fetchFn,
  );
  const optimizacao = heldKarp(matriz);
  const contentoresOrdenados = optimizacao.ordem.map((indice) => contentores[indice - 1]);
  const pontosOrdenados = [pontos[0], ...optimizacao.ordem.map((indice) => pontos[indice])];

  const rota = await obterRotaGoogle(
    pontosOrdenados,
    process.env.GOOGLE_MAPS_ROUTES_API_KEY,
    fetchFn,
  );
  const pernas = rota.legs || [];
  if (pernas.length !== contentoresOrdenados.length) {
    const erro = new Error("A Google Routes API devolveu um número inesperado de segmentos.");
    erro.status = 503;
    throw erro;
  }

  const geometria = descodificarPolyline(rota.polyline?.encodedPolyline);
  if (geometria.length < 2) {
    const erro = new Error("A Google Routes API não devolveu a geometria do percurso.");
    erro.status = 503;
    throw erro;
  }

  const instrucoes = [];
  const paragens = [];
  let distanciaAcumulada = 0;

  for (let indice = 0; indice < pernas.length; indice += 1) {
    const perna = pernas[indice];
    const contentor = contentoresOrdenados[indice];
    distanciaAcumulada += distanciaDaPerna(perna);

    for (const passo of perna.steps || []) {
      instrucoes.push(criarInstrucao(passo));
    }

    instrucoes.push({
      tipo: "paragem",
      contentor_id: contentor.id,
      texto: `Paragem ${indice + 1}: recolher o contentor ${contentor.codigo} (${contentor.tipo}, ${contentor.estado_atual}).`,
      distancia_m: 0,
    });

    paragens.push({
      ordem: indice + 1,
      contentor_id: contentor.id,
      codigo: contentor.codigo,
      tipo: contentor.tipo,
      estado: contentor.estado_atual,
      latitude: Number(contentor.latitude),
      longitude: Number(contentor.longitude),
      distancia_acumulada_m: Math.round(distanciaAcumulada),
    });
  }

  const distanciaTotal = Number(rota.distanceMeters);
  return {
    algoritmo: "Held-Karp (programação dinâmica)",
    criterio: "Menor distância total de condução pela rede viária Google. Percurso aberto: começa no GPS e termina na última paragem.",
    fonte_rede: "Google Routes API",
    distancia_m: Number.isFinite(distanciaTotal)
      ? Math.round(distanciaTotal)
      : Math.round(distanciaAcumulada),
    duracao_segundos: segundos(rota.duration),
    total_paragens: paragens.length,
    inicio: {
      latitude: inicio.latitude,
      longitude: inicio.longitude,
    },
    geometria,
    instrucoes,
    paragens,
  };
}

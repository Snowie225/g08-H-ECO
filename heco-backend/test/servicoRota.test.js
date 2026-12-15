import test from "node:test";
import assert from "node:assert/strict";
import { calcularRotaRecolha } from "../rotas/servicoRota.js";

function resposta(texto) {
  return {
    ok: true,
    status: 200,
    text: async () => texto,
  };
}

test("serviço optimiza paragens com Held-Karp e pede ao Google a mesma ordem", async () => {
  const chaveOriginal = process.env.GOOGLE_MAPS_ROUTES_API_KEY;
  process.env.GOOGLE_MAPS_ROUTES_API_KEY = "chave-teste";
  const pedidos = [];

  const matrizGoogle = [
    [0, 1000, 200],
    [1000, 0, 5000],
    [200, 300, 0],
  ];
  const elementos = [];
  for (let origem = 0; origem < matrizGoogle.length; origem += 1) {
    for (let destino = 0; destino < matrizGoogle.length; destino += 1) {
      elementos.push({
        originIndex: origem,
        destinationIndex: destino,
        status: { code: 0 },
        condition: "ROUTE_EXISTS",
        distanceMeters: matrizGoogle[origem][destino],
        duration: "20s",
      });
    }
  }

  const fetchFalso = async (url, opcoes) => {
    pedidos.push({ url, opcoes });
    if (url.includes("computeRouteMatrix")) {
      return resposta(elementos.map((item) => JSON.stringify(item)).join("\n"));
    }
    return resposta(JSON.stringify({
      routes: [{
        distanceMeters: 500,
        duration: "65s",
        polyline: { encodedPolyline: "_p~iF~ps|U_ulLnnqC_mqNvxq`@" },
        legs: [
          {
            distanceMeters: 200,
            duration: "25s",
            steps: [{ distanceMeters: 200, navigationInstruction: { instructions: "Vire à direita." } }],
          },
          {
            distanceMeters: 300,
            duration: "40s",
            steps: [{ distanceMeters: 300, navigationInstruction: { instructions: "Continue em frente." } }],
          },
        ],
      }],
    }));
  };

  try {
    const rota = await calcularRotaRecolha({
      inicio: { latitude: 38.778, longitude: -9.102 },
      contentores: [
        { id: 11, codigo: "HECO-0011", tipo: "Vidro", estado_atual: "cheio", latitude: 38.779, longitude: -9.103 },
        { id: 12, codigo: "HECO-0012", tipo: "Papel e Cartão", estado_atual: "médio", latitude: 38.780, longitude: -9.104 },
      ],
      fetchFn: fetchFalso,
    });

    assert.equal(pedidos.length, 2);
    const pedidoRota = JSON.parse(pedidos[1].opcoes.body);
    assert.equal(pedidoRota.origin.location.latLng.latitude, 38.778);
    assert.equal(pedidoRota.intermediates.length, 1);
    assert.equal(pedidoRota.intermediates[0].location.latLng.latitude, 38.780);
    assert.equal(pedidoRota.destination.location.latLng.latitude, 38.779);
    assert.equal(pedidoRota.optimizeWaypointOrder, false);
    assert.deepEqual(rota.paragens.map((paragem) => paragem.contentor_id), [12, 11]);
    assert.equal(rota.algoritmo, "Held-Karp (programação dinâmica)");
    assert.equal(rota.fonte_rede, "Google Routes API");
    assert.equal(rota.distancia_m, 500);
    assert.equal(rota.duracao_segundos, 65);
    assert.equal(rota.instrucoes.filter((item) => item.tipo === "paragem").length, 2);
  } finally {
    if (chaveOriginal === undefined) delete process.env.GOOGLE_MAPS_ROUTES_API_KEY;
    else process.env.GOOGLE_MAPS_ROUTES_API_KEY = chaveOriginal;
  }
});

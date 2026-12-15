import test from "node:test";
import assert from "node:assert/strict";
import {
  descodificarPolyline,
  obterMatrizDistanciasGoogle,
  obterRotaGoogle,
} from "../rotas/googleRoutes.js";

const pontos = [
  { latitude: 38.778, longitude: -9.102 },
  { latitude: 38.779, longitude: -9.103 },
];

function resposta(texto, estado = 200) {
  return {
    ok: estado >= 200 && estado < 300,
    status: estado,
    text: async () => texto,
  };
}

test("Google Routes Matrix cria uma matriz dirigida com as distâncias da estrada", async () => {
  let pedido;
  const fetchFalso = async (url, opcoes) => {
    pedido = { url, opcoes };
    const elementos = [
      { originIndex: 0, destinationIndex: 0, status: { code: 0 }, condition: "ROUTE_EXISTS", distanceMeters: 0 },
      { originIndex: 0, destinationIndex: 1, status: { code: 0 }, condition: "ROUTE_EXISTS", distanceMeters: 1200 },
      { originIndex: 1, destinationIndex: 0, status: { code: 0 }, condition: "ROUTE_EXISTS", distanceMeters: 1800 },
      { originIndex: 1, destinationIndex: 1, status: { code: 0 }, condition: "ROUTE_EXISTS", distanceMeters: 0 },
    ];
    return resposta(elementos.map((item) => JSON.stringify(item)).join("\n"));
  };

  const matriz = await obterMatrizDistanciasGoogle(pontos, "chave-teste", fetchFalso);
  assert.deepEqual(matriz, [[0, 1200], [1800, 0]]);
  assert.match(pedido.url, /distanceMatrix\/v2:computeRouteMatrix$/);
  assert.equal(pedido.opcoes.headers["X-Goog-Api-Key"], "chave-teste");
  assert.match(pedido.opcoes.headers["X-Goog-FieldMask"], /originIndex,destinationIndex,status,condition,distanceMeters,duration/);
  const corpo = JSON.parse(pedido.opcoes.body);
  assert.equal(corpo.travelMode, "DRIVE");
  assert.equal(corpo.routingPreference, "TRAFFIC_UNAWARE");
});

test("Google Routes Matrix marca um par sem estrada como inalcançável", async () => {
  const fetchFalso = async () => resposta([
    { originIndex: 0, destinationIndex: 1, status: { code: 0 }, condition: "ROUTE_NOT_FOUND" },
    { originIndex: 1, destinationIndex: 0, status: { code: 0 }, condition: "ROUTE_EXISTS", distanceMeters: 900 },
  ].map((item) => JSON.stringify(item)).join("\n"));

  const matriz = await obterMatrizDistanciasGoogle(pontos, "chave-teste", fetchFalso);
  assert.equal(matriz[0][1], Infinity);
  assert.equal(matriz[1][0], 900);
});

test("Google Routes calcula a geometria depois de a ordem ter sido optimizada", async () => {
  let pedido;
  const fetchFalso = async (url, opcoes) => {
    pedido = { url, opcoes };
    return resposta(JSON.stringify({
      routes: [{
        distanceMeters: 1200,
        duration: "180s",
        polyline: { encodedPolyline: "_p~iF~ps|U_ulLnnqC_mqNvxq`@" },
        legs: [],
      }],
    }));
  };

  await obterRotaGoogle([
    pontos[0],
    pontos[1],
    { latitude: 38.780, longitude: -9.104 },
  ], "chave-teste", fetchFalso);

  assert.match(pedido.url, /directions\/v2:computeRoutes$/);
  const corpo = JSON.parse(pedido.opcoes.body);
  assert.equal(corpo.intermediates.length, 1);
  assert.equal(corpo.optimizeWaypointOrder, false);
  assert.equal(corpo.languageCode, "pt-PT");
  assert.equal(corpo.travelMode, "DRIVE");
});

test("descodificador converte uma polyline Google em coordenadas", () => {
  const resultado = descodificarPolyline("_p~iF~ps|U_ulLnnqC_mqNvxq`@");
  assert.equal(resultado.length, 3);
  assert.deepEqual(resultado[0], { latitude: 38.5, longitude: -120.2 });
  assert.deepEqual(resultado[1], { latitude: 40.7, longitude: -120.95 });
  assert.deepEqual(resultado[2], { latitude: 43.252, longitude: -126.453 });
});

test("Google Routes exige a chave de servidor sem mostrar a chave no erro", async () => {
  await assert.rejects(
    obterMatrizDistanciasGoogle(pontos, "", async () => {
      throw new Error("Não devia fazer pedidos sem chave.");
    }),
    /GOOGLE_MAPS_ROUTES_API_KEY/,
  );
});

import https from "node:https";

const URL_MATRIZ = "https://routes.googleapis.com/distanceMatrix/v2:computeRouteMatrix";
const URL_ROTAS = "https://routes.googleapis.com/directions/v2:computeRoutes";
const TEMPO_LIMITE_MS = 35000;

function waypoint(ponto) {
  return {
    location: {
      latLng: {
        latitude: Number(ponto.latitude),
        longitude: Number(ponto.longitude),
      },
    },
  };
}

function criarErroGoogle(mensagem, status = 503) {
  const erro = new Error(mensagem);
  erro.status = status;
  return erro;
}

function pedirPorHttps(url, opcoes) {
  return new Promise((resolve, reject) => {
    const pedido = https.request(url, {
      method: opcoes.method,
      headers: {
        ...opcoes.headers,
        "content-length": Buffer.byteLength(opcoes.body),
      },
    }, (resposta) => {
      let texto = "";
      resposta.setEncoding("utf8");
      resposta.on("data", (parte) => {
        texto += parte;
      });
      resposta.on("end", () => {
        const estado = resposta.statusCode || 500;
        resolve({
          ok: estado >= 200 && estado < 300,
          status: estado,
          text: async () => texto,
        });
      });
    });

    pedido.setTimeout(TEMPO_LIMITE_MS, () => {
      const erro = new Error("Tempo limite excedido.");
      erro.name = "TimeoutError";
      pedido.destroy(erro);
    });
    pedido.on("error", reject);
    pedido.write(opcoes.body);
    pedido.end();
  });
}

function lerRespostaMatriz(texto) {
  try {
    const dados = JSON.parse(texto);
    if (Array.isArray(dados)) return dados;
    if (Array.isArray(dados.elements)) return dados.elements;
    if (Number.isInteger(dados.originIndex)) return [dados];
    if (dados.error?.message) {
      throw criarErroGoogle(`Google Routes API: ${dados.error.message}`);
    }
  } catch (erro) {
    if (erro.status) throw erro;
  }

  const elementos = [];
  for (const linha of texto.split(/\r?\n/)) {
    const limpa = linha.trim();
    if (!limpa) continue;
    try {
      elementos.push(JSON.parse(limpa));
    } catch (_) {
      throw criarErroGoogle("A Google Routes API devolveu uma matriz num formato inesperado.");
    }
  }
  if (elementos.length === 0) {
    throw criarErroGoogle("A Google Routes API não devolveu distâncias entre os pontos.");
  }
  return elementos;
}

async function pedirGoogle(url, corpo, campos, chave, fetchFn) {
  if (!chave || !chave.trim()) {
    throw criarErroGoogle(
      "A chave de servidor da Google Routes API não está configurada. Defina GOOGLE_MAPS_ROUTES_API_KEY no ficheiro .env do backend.",
    );
  }

  let resposta;
  try {
    const opcoes = {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "X-Goog-Api-Key": chave.trim(),
        "X-Goog-FieldMask": campos,
      },
      body: JSON.stringify(corpo),
    };
    resposta = fetchFn
      ? await fetchFn(url, opcoes)
      : await pedirPorHttps(url, opcoes);
  } catch (erro) {
    const mensagem = erro.name === "TimeoutError" || erro.name === "AbortError"
      ? "A Google Routes API demorou demasiado a responder."
      : "Não foi possível contactar a Google Routes API. Verifique a ligação à internet.";
    throw criarErroGoogle(mensagem);
  }

  const texto = await resposta.text();
  let dados = null;
  if (texto.trim()) {
    try {
      dados = JSON.parse(texto);
    } catch (_) {
      dados = null;
    }
  }

  if (!resposta.ok) {
    const detalhe = dados?.error?.message;
    if (resposta.status === 401 || resposta.status === 403) {
      throw criarErroGoogle(
        "A Google Routes API recusou a chave. Confirme se a Routes API está activa e se a chave permite pedidos do servidor.",
      );
    }
    if (resposta.status === 429) {
      throw criarErroGoogle("A quota da Google Routes API foi atingida. Tente novamente mais tarde.");
    }
    throw criarErroGoogle(
      detalhe
        ? `Erro da Google Routes API: ${detalhe}`
        : `A Google Routes API respondeu com HTTP ${resposta.status}.`,
    );
  }

  return { dados, texto };
}

export async function obterMatrizDistanciasGoogle(
  pontos,
  chave = process.env.GOOGLE_MAPS_ROUTES_API_KEY,
  fetchFn,
) {
  const corpo = {
    origins: pontos.map((ponto) => ({ waypoint: waypoint(ponto) })),
    destinations: pontos.map((ponto) => ({ waypoint: waypoint(ponto) })),
    travelMode: "DRIVE",
    routingPreference: "TRAFFIC_UNAWARE",
    languageCode: "pt-PT",
    regionCode: "PT",
    units: "METRIC",
  };

  const { texto } = await pedirGoogle(
    URL_MATRIZ,
    corpo,
    "originIndex,destinationIndex,status,condition,distanceMeters,duration",
    chave,
    fetchFn,
  );
  const elementos = lerRespostaMatriz(texto);
  const matriz = Array.from({ length: pontos.length }, (_, origem) =>
    Array.from({ length: pontos.length }, (_, destino) => origem === destino ? 0 : Infinity),
  );

  for (const elemento of elementos) {
    const codigoEstado = Number(elemento.status?.code ?? 0);
    if (codigoEstado !== 0) {
      const detalhe = elemento.status?.message || "erro num dos pares de pontos";
      throw criarErroGoogle(`A Google Routes API não conseguiu calcular a matriz: ${detalhe}`);
    }

    const origem = Number(elemento.originIndex);
    const destino = Number(elemento.destinationIndex);
    const distancia = Number(elemento.distanceMeters);
    if (
      !Number.isInteger(origem) || origem < 0 || origem >= pontos.length ||
      !Number.isInteger(destino) || destino < 0 || destino >= pontos.length
    ) {
      continue;
    }

    if (elemento.condition === "ROUTE_EXISTS" && Number.isFinite(distancia)) {
      matriz[origem][destino] = distancia;
    }
  }

  return matriz;
}

export async function obterRotaGoogle(
  pontosOrdenados,
  chave = process.env.GOOGLE_MAPS_ROUTES_API_KEY,
  fetchFn,
) {
  if (!Array.isArray(pontosOrdenados) || pontosOrdenados.length < 2) {
    throw criarErroGoogle("É necessário indicar o início e pelo menos uma paragem.", 422);
  }

  const corpo = {
    origin: waypoint(pontosOrdenados[0]),
    destination: waypoint(pontosOrdenados[pontosOrdenados.length - 1]),
    intermediates: pontosOrdenados.slice(1, -1).map(waypoint),
    travelMode: "DRIVE",
    routingPreference: "TRAFFIC_UNAWARE",
    computeAlternativeRoutes: false,
    optimizeWaypointOrder: false,
    languageCode: "pt-PT",
    regionCode: "PT",
    units: "METRIC",
    polylineQuality: "HIGH_QUALITY",
    polylineEncoding: "ENCODED_POLYLINE",
  };

  const { dados } = await pedirGoogle(
    URL_ROTAS,
    corpo,
    [
      "routes.distanceMeters",
      "routes.duration",
      "routes.polyline.encodedPolyline",
      "routes.legs.distanceMeters",
      "routes.legs.duration",
      "routes.legs.steps.distanceMeters",
      "routes.legs.steps.navigationInstruction.instructions",
      "routes.legs.steps.navigationInstruction.maneuver",
    ].join(","),
    chave,
    fetchFn,
  );

  const rota = dados?.routes?.[0];
  if (!rota) {
    throw criarErroGoogle("A Google Routes API não encontrou um percurso pelas ruas entre todas as paragens.", 422);
  }
  return rota;
}

export function descodificarPolyline(codigo) {
  if (typeof codigo !== "string" || codigo.length === 0) return [];

  const pontos = [];
  let indice = 0;
  let latitude = 0;
  let longitude = 0;

  while (indice < codigo.length) {
    let resultado = 0;
    let deslocamento = 0;
    let valor;

    do {
      if (indice >= codigo.length) return pontos;
      valor = codigo.charCodeAt(indice++) - 63;
      resultado |= (valor & 0x1f) << deslocamento;
      deslocamento += 5;
    } while (valor >= 0x20);

    latitude += resultado & 1 ? ~(resultado >> 1) : resultado >> 1;

    resultado = 0;
    deslocamento = 0;
    do {
      if (indice >= codigo.length) return pontos;
      valor = codigo.charCodeAt(indice++) - 63;
      resultado |= (valor & 0x1f) << deslocamento;
      deslocamento += 5;
    } while (valor >= 0x20);

    longitude += resultado & 1 ? ~(resultado >> 1) : resultado >> 1;
    pontos.push({
      latitude: latitude / 1e5,
      longitude: longitude / 1e5,
    });
  }

  return pontos;
}

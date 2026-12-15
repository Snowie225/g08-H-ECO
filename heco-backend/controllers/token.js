import { createHmac, randomBytes, timingSafeEqual } from "node:crypto";

const segredo = process.env.SEGREDO_TOKEN || randomBytes(32).toString("hex");
const duracaoMs = 7 * 24 * 60 * 60 * 1000;

if (!process.env.SEGREDO_TOKEN) {
  console.warn(
    "SEGREDO_TOKEN não definido: as sessões terminam sempre que o servidor reinicia.",
  );
}

function assinar(texto) {
  return createHmac("sha256", segredo).update(texto).digest("base64url");
}

export function criarToken(utilizadorId) {
  const dados = Buffer.from(
    JSON.stringify({
      id: utilizadorId,
      exp: Date.now() + duracaoMs,
    }),
  ).toString("base64url");

  return `${dados}.${assinar(dados)}`;
}

export function lerToken(token) {
  if (typeof token !== "string") {
    return null;
  }

  const partes = token.split(".");
  if (partes.length !== 2) {
    return null;
  }

  const [dados, assinatura] = partes;
  const esperada = Buffer.from(assinar(dados));
  const recebida = Buffer.from(assinatura);

  if (
    esperada.length !== recebida.length ||
    !timingSafeEqual(esperada, recebida)
  ) {
    return null;
  }

  try {
    const conteudo = JSON.parse(Buffer.from(dados, "base64url").toString());
    if (!Number.isInteger(conteudo.id) || conteudo.exp < Date.now()) {
      return null;
    }
    return conteudo.id;
  } catch {
    return null;
  }
}

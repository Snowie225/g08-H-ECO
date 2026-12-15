import test from "node:test";
import assert from "node:assert/strict";
import { criarToken, lerToken } from "../controllers/token.js";

test("token válido devolve o id do utilizador", () => {
  assert.equal(lerToken(criarToken(7)), 7);
});

test("token alterado é rejeitado", () => {
  const token = criarToken(7);
  const [dados, assinatura] = token.split(".");
  const outros = Buffer.from(
    JSON.stringify({ id: 1, exp: Date.now() + 100000 }),
  ).toString("base64url");
  assert.equal(lerToken(`${outros}.${assinatura}`), null);
  assert.equal(lerToken(`${dados}.x${assinatura}`), null);
});

test("valores que não são tokens são rejeitados", () => {
  assert.equal(lerToken(undefined), null);
  assert.equal(lerToken("abc"), null);
  assert.equal(lerToken(null), null);
});

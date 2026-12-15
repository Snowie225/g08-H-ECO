import test from "node:test";
import assert from "node:assert/strict";
import { pontoDentro } from "../controllers/geografia.js";

const limite = {
  type: "MultiPolygon",
  coordinates: [
    [
      [
        [-9.105162, 38.775025],
        [-9.099425, 38.775168],
        [-9.0996207855, 38.7830226965],
        [-9.1053577855, 38.7828796965],
        [-9.105162, 38.775025],
      ],
    ],
  ],
};

test("contentores de demonstração estão dentro do limite", () => {
  assert.equal(pontoDentro(limite, 38.778, -9.102), true);
  assert.equal(pontoDentro(limite, 38.78, -9.103), true);
  assert.equal(pontoDentro(limite, 38.782, -9.101), true);
});

test("latitude e longitude trocadas são rejeitadas", () => {
  assert.equal(pontoDentro(limite, -9.102, 38.778), false);
});

test("pontos fora da zona são rejeitados", () => {
  assert.equal(pontoDentro(limite, 38.75, -9.102), false); 
  assert.equal(pontoDentro(limite, 38.778, -9.09), false); 
});

test("limite inválido é rejeitado", () => {
  assert.equal(pontoDentro(null, 38.778, -9.102), false);
});

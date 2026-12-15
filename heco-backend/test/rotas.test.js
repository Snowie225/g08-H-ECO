import test from "node:test";
import assert from "node:assert/strict";
import { heldKarp } from "../rotas/algoritmos.js";

test("Held-Karp encontra a ordem globalmente mais curta das paragens", () => {
  const matriz = [
    [0, 10, 15, 20],
    [10, 0, 35, 25],
    [15, 35, 0, 30],
    [20, 25, 30, 0],
  ];
  const resultado = heldKarp(matriz);
  assert.deepEqual(resultado.ordem, [1, 3, 2]);
  assert.equal(resultado.distancia_m, 65);
  assert.equal(resultado.algoritmo, "Held-Karp (programação dinâmica)");
});

test("Held-Karp não inventa um percurso quando uma paragem é inalcançável", () => {
  const matriz = [
    [0, 10, Infinity],
    [10, 0, Infinity],
    [Infinity, Infinity, 0],
  ];
  assert.throws(() => heldKarp(matriz), /Não existe um percurso/);
});

test("Held-Karp recusa mais de 15 paragens sem prometer um óptimo falso", () => {
  const n = 16;
  const matriz = Array.from({ length: n + 1 }, (_, i) =>
    Array.from({ length: n + 1 }, (_, j) => (i === j ? 0 : 1)),
  );
  assert.throws(() => heldKarp(matriz), { status: 422 });
});

test("Held-Karp optimiza uma matriz dirigida sem assumir distâncias simétricas", () => {
  const matriz = [
    [0, 2, 1],
    [20, 0, 20],
    [1, 1, 0],
  ];
  const resultado = heldKarp(matriz);
  assert.deepEqual(resultado.ordem, [2, 1]);
  assert.equal(resultado.distancia_m, 2);
});

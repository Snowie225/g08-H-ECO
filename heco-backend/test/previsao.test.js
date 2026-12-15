import { test } from 'node:test';
import assert from 'node:assert/strict';
import { trapezios, nos, bissecao, iteracoesNecessarias } from '../previsao/numerico.js';
import { media, mediana, desvioPadrao, quantil } from '../previsao/estatistica.js';
import { perfilHorario, w, integralW, estimarK, prever, PERFIL_CONSTANTE } from '../previsao/modelo.js';

test('trapézios é exato para funções lineares', () => {
    assert.ok(Math.abs(trapezios((t) => 2 * t + 1, nos(0, 3, 0.25)) - 12) < 1e-12);
});

test('trapézios tem ordem 2: o erro cai cerca de 4 vezes quando o passo cai para metade', () => {
    const f = (t) => 1 + 0.5 * Math.sin(2 * Math.PI * t / 24);
    const exato = 10 + 0.5 * (24 / (2 * Math.PI)) * (1 - Math.cos(2 * Math.PI * 10 / 24));
    const e1 = Math.abs(trapezios(f, nos(0, 10, 0.5)) - exato);
    const e2 = Math.abs(trapezios(f, nos(0, 10, 0.25)) - exato);
    assert.ok(e1 / e2 > 3.9 && e1 / e2 < 4.1);
});

test('teste de referência: w = 1, k = 1/36 → bisseção devolve 36 h com erro < 5 min em 12 iterações', () => {
    const r = bissecao((t) => t / 36 - 1, 0, 336, 5 / 60);
    assert.ok(Math.abs(r.raiz - 36) * 60 < 5);
    assert.equal(r.iteracoes, 12);
    assert.equal(iteracoesNecessarias(20160, 5), 12);
});

test('bisseção recusa intervalos sem mudança de sinal', () => {
    assert.throws(() => bissecao((t) => t + 1, 0, 10, 0.1));
});

test('estatística: média, mediana, desvio padrão e quartis', () => {
    const x = [2, 4, 4, 4, 5, 5, 7, 9];
    assert.equal(media(x), 5);
    assert.equal(mediana(x), 4.5);
    assert.ok(Math.abs(desvioPadrao(x) - 2.138) < 1e-3);
    assert.equal(quantil(x, 0.25), 4);
    assert.equal(quantil(x, 0.75), 5.5);
});

test('perfil horário tem média 1, é positivo e é periódico', () => {
    const p = perfilHorario([8.5, 8.7, 20.1, 44.2]);
    assert.ok(Math.abs(p.reduce((s, v) => s + v, 0) / 24 - 1) < 1e-12);
    assert.ok(p.every((v) => v > 0));
    assert.equal(w(p, 3.5), w(p, 27.5));
});

test('com perfil constante, a previsão é s + 1/k', () => {
    const ciclos = [0, 1, 2].map((i) => ({ inicio: 100 * i, reporteCheio: 100 * i + 48 }));
    const { k } = estimarK(ciclos, PERFIL_CONSTANTE);
    assert.ok(Math.abs(integralW(PERFIL_CONSTANTE, 0, 48) - 48) < 1e-9);
    const p = prever(PERFIL_CONSTANTE, k, 500, 500);
    assert.ok(Math.abs(p.t - 548) * 60 < 5);
});

test('sem 3 ciclos não há previsão; contentor atrasado mostra «pode estar cheio»', () => {
    assert.equal(estimarK([{ inicio: 0, reporteCheio: 10 }], PERFIL_CONSTANTE), null);
    assert.equal(prever(PERFIL_CONSTANTE, 1 / 10, 0, 20).estado, 'pode estar cheio');
});

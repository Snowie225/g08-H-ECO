import { writeFileSync } from 'node:fs';
import { trapezios, nos, bissecao, iteracoesNecessarias } from './numerico.js';
import { media, mediana, desvioPadrao, quantil } from './estatistica.js';
import { simular, PERFIL_REAL, PERFIL_PLANO } from './simulador.js';
import { avaliar } from './avaliacao.js';
import { perfilHorario, estimarK, prever } from './modelo.js';

const R = {};

const f = (t) => 1 + 0.5 * Math.sin(2 * Math.PI * t / 24);
const exato = 10 + 0.5 * (24 / (2 * Math.PI)) * (1 - Math.cos(2 * Math.PI * 10 / 24));
R.trapezios = [1, 0.5, 0.25].map((passo) => {
    const aprox = trapezios(f, nos(0, 10, passo));
    return { passoMin: passo * 60, aprox, erro: Math.abs(aprox - exato) };
});
R.trapezios.forEach((l, i) => { if (i) l.razao = R.trapezios[i - 1].erro / l.erro; });
R.trapeziosExato = exato;

const F = (t) => t / 36 - 1;
const b = bissecao(F, 0, 14 * 24, 5 / 60);
R.bissecao = { raiz: b.raiz, erroMin: Math.abs(b.raiz - 36) * 60, iteracoes: b.iteracoes,
    teoricas: iteracoesNecessarias(14 * 24 * 60, 5), historico: b.historico };

const dados = simular({ contentores: 30, ciclos: 12, semente: 7 });
const ciclos = dados.flatMap((d) => d.ciclos);
const duracao = ciclos.map((c) => c.reporteCheio - c.inicio);
const espera = ciclos.map((c) => c.recolha - c.reporteCheio);
const resumo = (x) => ({ n: x.length, media: media(x), mediana: mediana(x), dp: desvioPadrao(x), q1: quantil(x, 0.25), q3: quantil(x, 0.75), min: Math.min(...x), max: Math.max(...x) });
R.estatistica = { duracaoCiclo: resumo(duracao), cheioAteRecolha: resumo(espera) };
R.duracoes = duracao; R.esperas = espera;
const av = avaliar(dados);
R.avaliacao = { maeModelo: av.maeModelo, maeBaseline: av.maeBaseline, n: av.linhas.length, linhas: av.linhas };
R.perfilEstimado = av.perfil; R.perfilReal = PERFIL_REAL;

{
    const d = dados[2], treino = d.ciclos.slice(0, -1), teste = d.ciclos.at(-1);
    const est = estimarK(treino, av.perfil);
    const central = prever(av.perfil, est.k, teste.inicio, teste.inicio);
    const cedo = prever(av.perfil, est.q3, teste.inicio, teste.inicio);
    const tarde = prever(av.perfil, est.q1, teste.inicio, teste.inicio);
    R.exemplo = { id: d.id, inicio: teste.inicio, k: est.k, q1: est.q1, q3: est.q3, central: central.t, cedo: cedo.t, tarde: tarde.t,
        observado: teste.reporteCheio, cheioReal: teste.cheioReal, historico: central.historico };
}

const mc = (perfil) => {
    const dif = [];
    for (let s = 1; s <= 200; s++) {
        const a = avaliar(simular({ contentores: 30, ciclos: 12, semente: 1000 + s, perfil }));
        dif.push(a.maeBaseline - a.maeModelo); 
    }
    return { corridas: dif.length, mediaGanho: media(dif), dpGanho: desvioPadrao(dif),
        probModeloMelhor: dif.filter((v) => v > 0).length / dif.length, ganhos: dif };
};
R.monteCarlo = { comPadrao: mc(PERFIL_REAL), semPadrao: mc(PERFIL_PLANO) };

writeFileSync(new URL('./resultados.json', import.meta.url), JSON.stringify(R, null, 1));
const r2 = (v) => Math.round(v * 100) / 100;
console.log('trapézios', R.trapezios.map((l) => [l.passoMin, l.erro.toExponential(3), l.razao && r2(l.razao)]));
console.log('bisseção', r2(R.bissecao.raiz), 'h, erro', r2(R.bissecao.erroMin), 'min,', R.bissecao.iteracoes, 'iterações (teóricas', R.bissecao.teoricas + ')');
console.log('duração ciclo', Object.fromEntries(Object.entries(R.estatistica.duracaoCiclo).map(([k, v]) => [k, r2(v)])));
console.log('cheio→recolha', Object.fromEntries(Object.entries(R.estatistica.cheioAteRecolha).map(([k, v]) => [k, r2(v)])));
console.log('MAE modelo', r2(av.maeModelo), 'h · baseline', r2(av.maeBaseline), 'h · n', av.linhas.length);
console.log('exemplo', Object.fromEntries(Object.entries(R.exemplo).filter(([k]) => k !== 'historico').map(([k, v]) => [k, r2(v)])));
for (const [k, v] of Object.entries(R.monteCarlo)) console.log('MC', k, 'ganho médio', r2(v.mediaGanho), 'h ± ', r2(v.dpGanho), '· P(modelo melhor)', r2(v.probModeloMelhor));

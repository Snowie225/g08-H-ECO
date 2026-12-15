
export function media(x) {
    return x.reduce((s, v) => s + v, 0) / x.length;
}

export function mediana(x) {
    return quantil(x, 0.5);
}

export function desvioPadrao(x) {
    const m = media(x);
    return Math.sqrt(x.reduce((s, v) => s + (v - m) ** 2, 0) / (x.length - 1));
}

export function quantil(x, p) {
    const o = [...x].sort((u, v) => u - v);
    const pos = (o.length - 1) * p;
    const i = Math.floor(pos);
    const f = pos - i;
    return i + 1 < o.length ? o[i] + f * (o[i + 1] - o[i]) : o[i];
}

export function erroMedioAbsoluto(previsto, observado) {
    return media(previsto.map((p, i) => Math.abs(p - observado[i])));
}

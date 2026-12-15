
export function trapezios(f, nos) {
    if (nos.length < 2) return 0;
    let soma = 0;
    let fAnterior = f(nos[0]);
    for (let i = 1; i < nos.length; i++) {
        const fAtual = f(nos[i]);
        soma += (nos[i] - nos[i - 1]) * (fAnterior + fAtual) / 2;
        fAnterior = fAtual;
    }
    return soma;
}

export function nos(a, b, passo = 0.25) {
    const lista = [a];
    let t = Math.floor(a / passo + 1e-9) * passo + passo;
    while (t < b - 1e-9) {
        lista.push(t);
        t += passo;
    }
    lista.push(b);
    return lista;
}

export function bissecao(F, a, b, tolerancia) {
    let Fa = F(a);
    const Fb = F(b);
    if (Fa >= 0 || Fb <= 0) throw new Error('A bisseção exige F(a) < 0 < F(b).');
    const historico = [];
    while (b - a >= tolerancia) {
        const m = (a + b) / 2;
        const Fm = F(m);
        historico.push({ iteracao: historico.length + 1, a, b, m, Fm });
        if (Fm < 0) { a = m; Fa = Fm; } else { b = m; }
    }
    return { raiz: (a + b) / 2, iteracoes: historico.length, historico };
}

export function iteracoesNecessarias(largura, tolerancia) {
    return Math.ceil(Math.log2(largura / tolerancia));
}


export function heldKarp(distancias, limiteParagens = 15) {
  if (!Array.isArray(distancias) || distancias.length < 2) {
    throw new Error("É necessário indicar o ponto de partida e pelo menos uma paragem.");
  }

  const total = distancias.length;
  const n = total - 1;
  if (n > limiteParagens) {
    const erro = new Error(
      `A optimização exacta suporta até ${limiteParagens} paragens por percurso. Existem ${n}.`,
    );
    erro.status = 422;
    throw erro;
  }

  for (const linha of distancias) {
    if (!Array.isArray(linha) || linha.length !== total) {
      throw new Error("A matriz de distâncias não é quadrada.");
    }
  }

  const estados = 1 << n;
  const tamanho = estados * n;
  const custos = new Float64Array(tamanho);
  custos.fill(Infinity);
  const anteriores = new Int16Array(tamanho);
  anteriores.fill(-1);

  const indice = (mascara, ultimo) => mascara * n + ultimo;

  for (let paragem = 0; paragem < n; paragem += 1) {
    const distancia = distancias[0][paragem + 1];
    if (Number.isFinite(distancia)) {
      custos[indice(1 << paragem, paragem)] = distancia;
    }
  }

  for (let mascara = 1; mascara < estados; mascara += 1) {
    for (let ultimo = 0; ultimo < n; ultimo += 1) {
      if ((mascara & (1 << ultimo)) === 0) continue;
      const custoActual = custos[indice(mascara, ultimo)];
      if (!Number.isFinite(custoActual)) continue;

      for (let proximo = 0; proximo < n; proximo += 1) {
        const bit = 1 << proximo;
        if (mascara & bit) continue;

        const distancia = distancias[ultimo + 1][proximo + 1];
        if (!Number.isFinite(distancia)) continue;

        const novaMascara = mascara | bit;
        const novoCusto = custoActual + distancia;
        const posicao = indice(novaMascara, proximo);
        if (novoCusto < custos[posicao]) {
          custos[posicao] = novoCusto;
          anteriores[posicao] = ultimo;
        }
      }
    }
  }

  const completa = estados - 1;
  let ultimo = -1;
  let melhor = Infinity;

  for (let i = 0; i < n; i += 1) {
    const custo = custos[indice(completa, i)];
    if (custo < melhor) {
      melhor = custo;
      ultimo = i;
    }
  }

  if (ultimo === -1 || !Number.isFinite(melhor)) {
    const erro = new Error("Não existe um percurso que ligue todas as paragens pela rede viária.");
    erro.status = 422;
    throw erro;
  }

  const ordem = [];
  let mascara = completa;
  while (ultimo !== -1) {
    ordem.push(ultimo + 1);
    const anterior = anteriores[indice(mascara, ultimo)];
    mascara ^= 1 << ultimo;
    ultimo = anterior;
  }

  ordem.reverse();
  return {
    ordem,
    distancia_m: melhor,
    algoritmo: "Held-Karp (programação dinâmica)",
  };
}

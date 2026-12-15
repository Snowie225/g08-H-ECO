String tempoDecorrido(DateTime momento) {
  final diferenca = DateTime.now().difference(momento);

  if (diferenca.inMinutes < 1) {
    return 'agora';
  } else if (diferenca.inMinutes < 60) {
    return 'há ${diferenca.inMinutes} min';
  } else if (diferenca.inHours < 24) {
    return 'há ${diferenca.inHours} h';
  } else if (diferenca.inDays == 1) {
    return 'ontem';
  } else {
    return 'há ${diferenca.inDays} dias';
  }
}

DateTime lerData(dynamic valor) {
  return DateTime.parse(valor as String).toLocal();
}

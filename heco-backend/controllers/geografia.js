function dentroDoAnel(anel, longitude, latitude) {
  let dentro = false;
  for (let i = 0, j = anel.length - 1; i < anel.length; j = i++) {
    const [xi, yi] = anel[i];
    const [xj, yj] = anel[j];
    const cruza =
      yi > latitude !== yj > latitude &&
      longitude < ((xj - xi) * (latitude - yi)) / (yj - yi) + xi;
    if (cruza) {
      dentro = !dentro;
    }
  }
  return dentro;
}

export function pontoDentro(limite, latitude, longitude) {
  if (!limite || limite.type !== "MultiPolygon") {
    return false;
  }
  return limite.coordinates.some(
    ([exterior, ...buracos]) =>
      dentroDoAnel(exterior, longitude, latitude) &&
      !buracos.some((buraco) => dentroDoAnel(buraco, longitude, latitude)),
  );
}

export function distanciaMetros(lat1, lon1, lat2, lon2) {
  const r = 6371000;
  const rad = (g) => (g * Math.PI) / 180;
  const dLat = rad(lat2 - lat1);
  const dLon = rad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(rad(lat1)) * Math.cos(rad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 2 * r * Math.asin(Math.sqrt(a));
}

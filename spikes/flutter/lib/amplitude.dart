/// Convierte la amplitud de `record` (dBFS, de -160 a 0) en un nivel de 0 a 1.
/// Por debajo de [floor] se considera silencio.
double levelFromDbfs(double dbfs, {double floor = -45}) {
  if (!dbfs.isFinite) return 0;
  return ((dbfs - floor) / -floor).clamp(0.0, 1.0);
}

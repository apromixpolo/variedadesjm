/// Filtros adicionales del inventario: tallas y rangos de precio.
///
/// - [tallas]: si no está vacío, solo se muestran pares de alguna de estas tallas.
/// - [cms]: si no está vacío, solo se muestran pares con alguna de estas medidas en cm.
/// - [ventaMin]/[ventaMax]: rango del precio de venta sugerido del modelo.
class InventarioFiltrosExtra {
  final Set<double> tallas;
  final Set<double> cms;
  final double? ventaMin;
  final double? ventaMax;

  const InventarioFiltrosExtra({
    this.tallas = const {},
    this.cms = const {},
    this.ventaMin,
    this.ventaMax,
  });

  static const vacio = InventarioFiltrosExtra();

  bool get tieneRangoVenta => ventaMin != null || ventaMax != null;

  bool get isEmpty => tallas.isEmpty && cms.isEmpty && !tieneRangoVenta;

  /// Cantidad de criterios activos (para mostrar un indicador en el botón de filtros).
  int get activos =>
      (tallas.isEmpty ? 0 : 1) + (cms.isEmpty ? 0 : 1) + (tieneRangoVenta ? 1 : 0);

  /// Indica si [valor] cae dentro del rango [min]..[max] (los extremos nulos no limitan).
  static bool enRango(double valor, double? min, double? max) =>
      (min == null || valor >= min) && (max == null || valor <= max);
}

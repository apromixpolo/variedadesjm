/// Filtros adicionales del inventario: tallas y rangos de precio.
///
/// - [tallas]: si no está vacío, solo se muestran pares de esas tallas.
/// - [costoMin]/[costoMax]: rango del costo de compra (lo que se pagó por el par).
/// - [ventaMin]/[ventaMax]: rango del precio de venta sugerido del modelo.
class InventarioFiltrosExtra {
  final Set<double> tallas;
  final double? costoMin;
  final double? costoMax;
  final double? ventaMin;
  final double? ventaMax;

  const InventarioFiltrosExtra({
    this.tallas = const {},
    this.costoMin,
    this.costoMax,
    this.ventaMin,
    this.ventaMax,
  });

  static const vacio = InventarioFiltrosExtra();

  bool get tieneRangoVenta => ventaMin != null || ventaMax != null;
  bool get tieneRangoCosto => costoMin != null || costoMax != null;

  bool get isEmpty => tallas.isEmpty && !tieneRangoVenta && !tieneRangoCosto;

  /// Cantidad de criterios activos (para mostrar un indicador en el botón de filtros).
  int get activos =>
      (tallas.isEmpty ? 0 : 1) + (tieneRangoCosto ? 1 : 0) + (tieneRangoVenta ? 1 : 0);

  /// Indica si [valor] cae dentro del rango [min]..[max] (los extremos nulos no limitan).
  static bool enRango(double valor, double? min, double? max) =>
      (min == null || valor >= min) && (max == null || valor <= max);
}

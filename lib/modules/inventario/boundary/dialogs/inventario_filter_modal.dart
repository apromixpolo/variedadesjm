import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:variedadesjm/shared/data/app_data_provider.dart';
import 'package:variedadesjm/modules/inventario/control/inventario_filtros_extra.dart';
import 'package:variedadesjm/shared/themes/colors.dart';
import 'package:variedadesjm/shared/themes/spacing.dart';
// Se asume la ruta correcta de tu AppSearchBar
// import 'package:variedadesjm/shared/widgets/app_search_bar.dart'; 

import '../../controller/inventario_controller.dart';
import 'package:variedadesjm/controllers/database/sembast_stores.dart';
import 'package:variedadesjm/shared/data/catalog_queries.dart';
import 'package:variedadesjm/shared/widgets/forms/paged_picker.dart';

class InventarioFilterModal extends ConsumerStatefulWidget {
  const InventarioFilterModal({super.key});

  /// Muestra el modal de filtros deslizable desde la parte inferior de la pantalla.
  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const InventarioFilterModal(),
    );
  }

  @override
  ConsumerState<InventarioFilterModal> createState() => _InventarioFilterModalState();
}

class _InventarioFilterModalState extends ConsumerState<InventarioFilterModal> {
  final _queryController = TextEditingController();
  final _scrollController = ScrollController();
  final _queryFocusNode = FocusNode();
  String? _idZapato;
  String? _idMarca;
  final Set<double> _tallas = {};
  final _costoMin = TextEditingController();
  final _costoMax = TextEditingController();
  final _ventaMin = TextEditingController();
  final _ventaMax = TextEditingController();
  String? _errorRango;

  @override
  void initState() {
    super.initState();
    // Conserva los filtros ya aplicados al volver a abrir el modal.
    final actual = ref.read(inventarioControllerProvider).valueOrNull;
    _idZapato = actual?.filtroIdZapato;
    _idMarca = actual?.filtroIdMarca;
    _queryController.text = actual?.filtros.query ?? '';
    final extra = actual?.extra ?? InventarioFiltrosExtra.vacio;
    _tallas.addAll(extra.tallas);
    _costoMin.text = _texto(extra.costoMin);
    _costoMax.text = _texto(extra.costoMax);
    _ventaMin.text = _texto(extra.ventaMin);
    _ventaMax.text = _texto(extra.ventaMax);
    _queryFocusNode.addListener(_handleQueryFocus);
  }

  static String _texto(double? v) {
    if (v == null) return '';
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
  }

  static double? _numero(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  static String _tallaTexto(double t) => _texto(t);

  void _handleQueryFocus() {
    if (!_queryFocusNode.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _queryFocusNode.removeListener(_handleQueryFocus);
    _queryController.dispose();
    _scrollController.dispose();
    _costoMin.dispose();
    _costoMax.dispose();
    _ventaMin.dispose();
    _ventaMax.dispose();
    _queryFocusNode.dispose();
    super.dispose();
  }

  /// Limpia los filtros activos y cierra el modal.
  Future<void> _limpiarFiltros(BuildContext context) async {
    await ref.read(inventarioControllerProvider.notifier).aplicarFiltrosEspeciales();
    await ref.read(inventarioControllerProvider.notifier).buscarInventario('');
    if (context.mounted) Navigator.pop(context);
  }

  /// Aplica la búsqueda escrita y cierra el modal cuando termina de recargar la lista.
  Future<void> _aplicarFiltros(BuildContext context) async {
    final costoMin = _numero(_costoMin);
    final costoMax = _numero(_costoMax);
    final ventaMin = _numero(_ventaMin);
    final ventaMax = _numero(_ventaMax);
    if ((costoMin != null && costoMax != null && costoMin > costoMax) ||
        (ventaMin != null && ventaMax != null && ventaMin > ventaMax)) {
      setState(() => _errorRango = 'En cada rango, el mínimo no puede ser mayor que el máximo.');
      return;
    }
    setState(() => _errorRango = null);
    await ref.read(inventarioControllerProvider.notifier).aplicarFiltrosEspeciales(
      idZapato: _idZapato,
      idMarca: _idMarca,
      estado: ref.read(inventarioControllerProvider).valueOrNull?.filtroEstado,
      extra: InventarioFiltrosExtra(
        tallas: Set.of(_tallas),
        costoMin: costoMin,
        costoMax: costoMax,
        ventaMin: ventaMin,
        ventaMax: ventaMax,
      ),
    );
    await ref.read(inventarioControllerProvider.notifier).buscarInventario(_queryController.text);
    if (context.mounted) Navigator.pop(context);
  }

  Widget _campoRango(TextEditingController controller, String label) => Expanded(
        child: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: label,
            prefixText: '\$ ',
            isDense: true,
          ),
        ),
      );

  Widget _filaRango(String titulo, TextEditingController min, TextEditingController max) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              _campoRango(min, 'Mínimo'),
              const SizedBox(width: AppSpacing.md),
              _campoRango(max, 'Máximo'),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    // Tallas que existen en el inventario (más las ya elegidas, por si cambió el stock).
    final existencias = ref.watch(existenciasProvider).valueOrNull ?? const [];
    final tallasDisponibles = ({for (final i in existencias) i.talla, ..._tallas}.toList())..sort();
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final availableHeight =
        MediaQuery.sizeOf(context).height - viewInsets.bottom - AppSpacing.md;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: availableHeight.clamp(0.0, double.infinity),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SingleChildScrollView(
            controller: _scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filtros avanzados',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Búsqueda general', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.xs),
          TextField(
            controller: _queryController,
            focusNode: _queryFocusNode,
            textCapitalization: TextCapitalization.characters,
            scrollPadding: const EdgeInsets.only(bottom: AppSpacing.lg),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Buscar por código, marca, modelo o color',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PagedPickerField(
            label: 'Marca',
            icon: Icons.sell_outlined,
            hint: 'Todas las marcas',
            clearable: true,
            value: _idMarca,
            fetch: catalogFetch(ref, store: SembastStores.marca, field: 'nombreMarca'),
            resolve: catalogResolve(ref, store: SembastStores.marca, field: 'nombreMarca'),
            onChanged: (val) => setState(() => _idMarca = val),
          ),
          const SizedBox(height: AppSpacing.md),
          PagedPickerField(
            label: 'Modelo de zapato',
            icon: Icons.shopping_bag_outlined,
            hint: 'Todos los modelos',
            clearable: true,
            value: _idZapato,
            fetch: catalogFetch(ref, store: SembastStores.zapato, field: 'modelo'),
            resolve: catalogResolve(ref, store: SembastStores.zapato, field: 'modelo'),
            onChanged: (val) => setState(() => _idZapato = val),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Talla', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.xs),
          if (tallasDisponibles.isEmpty)
            Text('Aún no hay pares registrados', style: TextStyle(color: context.muted))
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final talla in tallasDisponibles)
                  FilterChip(
                    label: Text(_tallaTexto(talla)),
                    selected: _tallas.contains(talla),
                    onSelected: (on) => setState(() {
                      on ? _tallas.add(talla) : _tallas.remove(talla);
                    }),
                  ),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          _filaRango('Costo de compra', _costoMin, _costoMax),
          const SizedBox(height: AppSpacing.md),
          _filaRango('Precio de venta', _ventaMin, _ventaMax),
          if (_errorRango != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(_errorRango!, style: const TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _limpiarFiltros(context),
                  child: Text('Limpiar', style: TextStyle(color: context.softInk)),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _aplicarFiltros(context),
                  icon: const Icon(Icons.filter_alt_outlined),
                  label: const Text('Aplicar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.brand,
                    foregroundColor: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
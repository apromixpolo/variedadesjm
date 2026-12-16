import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:variedadesjm/controllers/database/sembast_stores.dart';
import 'package:variedadesjm/modules/inventario/control/inventario_dao.dart';
import 'package:variedadesjm/modules/inventario/control/inventario_filtros_extra.dart';
import 'package:variedadesjm/shared/models/filter_params.dart';

void main() {
  group('InventarioFiltrosExtra', () {
    test('enRango respeta extremos y límites nulos', () {
      expect(InventarioFiltrosExtra.enRango(10, null, null), isTrue);
      expect(InventarioFiltrosExtra.enRango(10, 10, 20), isTrue);
      expect(InventarioFiltrosExtra.enRango(20, 10, 20), isTrue);
      expect(InventarioFiltrosExtra.enRango(9.99, 10, null), isFalse);
      expect(InventarioFiltrosExtra.enRango(21, null, 20), isFalse);
    });

    test('activos cuenta cada criterio una sola vez', () {
      expect(InventarioFiltrosExtra.vacio.activos, 0);
      expect(InventarioFiltrosExtra.vacio.isEmpty, isTrue);
      final f = InventarioFiltrosExtra(tallas: {38, 40}, ventaMax: 50);
      expect(f.activos, 2);
    });
  });

  group('InventarioDAO con filtros extra', () {
    late Database db;
    late InventarioDAO dao;

    setUp(() async {
      db = await newDatabaseFactoryMemory().openDatabase('inv_extra.db');
      final store = stringMapStoreFactory.store(SembastStores.inventario);
      Future<void> put(String id, double talla, double cm) => store.record(id).put(db, {
            'idZapato': 'z1',
            'codigo': id,
            'talla': talla,
            'cm': cm,
            'precioCompra': 10.0,
            'fechaCompra': DateTime(2026, 1, 1).toIso8601String(),
            'estado': 'activo',
          });
      await put('a', 38, 24.5);
      await put('b', 39, 25.5);
      await put('c', 40, 26.5);
      dao = InventarioDAO(db);
    });

    tearDown(() => db.close());

    test('filtra por tallas', () async {
      final extra = InventarioFiltrosExtra(tallas: {38, 40});
      final total = await dao.contarInventarioConFiltros(const FilterParams(), extra: extra);
      expect(total, 2);
    });

    test('filtra por centímetros, separado de la talla', () async {
      final extra = InventarioFiltrosExtra(cms: {25.5});
      final items = await dao.obtenerInventarioConFiltros(const FilterParams(), extra: extra);
      expect(items.map((i) => i.codigo).toSet(), {'b'});
    });

    test('talla y cm se combinan; ids de modelos por precio de venta', () async {
      final extra = InventarioFiltrosExtra(tallas: {39, 40}, cms: {25.5});
      expect(await dao.contarInventarioConFiltros(const FilterParams(), extra: extra), 1);
      final sinCoincidir = InventarioFiltrosExtra(tallas: {38}, cms: {25.5});
      expect(await dao.contarInventarioConFiltros(const FilterParams(), extra: sinCoincidir), 0);
      expect(
        await dao.contarInventarioConFiltros(const FilterParams(), idsZapatoPrecio: const []),
        0,
      );
      expect(
        await dao.contarInventarioConFiltros(const FilterParams(), idsZapatoPrecio: const ['z1']),
        3,
      );
    });
  });
}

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
      const f = InventarioFiltrosExtra(tallas: {38, 40}, costoMin: 5, ventaMax: 50);
      expect(f.activos, 3);
    });
  });

  group('InventarioDAO con filtros extra', () {
    late Database db;
    late InventarioDAO dao;

    setUp(() async {
      db = await newDatabaseFactoryMemory().openDatabase('inv_extra.db');
      final store = stringMapStoreFactory.store(SembastStores.inventario);
      Future<void> put(String id, double talla, double costo) => store.record(id).put(db, {
            'idZapato': 'z1',
            'codigo': id,
            'talla': talla,
            'cm': 25.0,
            'precioCompra': costo,
            'fechaCompra': DateTime(2026, 1, 1).toIso8601String(),
            'estado': 'activo',
          });
      await put('a', 38, 10);
      await put('b', 39, 20);
      await put('c', 40, 30);
      dao = InventarioDAO(db);
    });

    tearDown(() => db.close());

    test('filtra por tallas', () async {
      const extra = InventarioFiltrosExtra(tallas: {38, 40});
      final total = await dao.contarInventarioConFiltros(const FilterParams(), extra: extra);
      expect(total, 2);
    });

    test('filtra por rango de costo', () async {
      const extra = InventarioFiltrosExtra(costoMin: 15, costoMax: 30);
      final items = await dao.obtenerInventarioConFiltros(const FilterParams(), extra: extra);
      expect(items.map((i) => i.codigo).toSet(), {'b', 'c'});
    });

    test('combina talla y costo, y ids de modelos por precio de venta', () async {
      const extra = InventarioFiltrosExtra(tallas: {39, 40}, costoMax: 25);
      expect(await dao.contarInventarioConFiltros(const FilterParams(), extra: extra), 1);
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

import 'package:flutter_test/flutter_test.dart';
import 'package:variedadesjm/modules/finanzas/controller/finanzas_calculator.dart';

void main() {
  test('inicio y fin del mes elegido, incluidos febrero y diciembre', () {
    expect(FinanzasPeriodo.mes.inicio(DateTime(2026, 11, 15)), DateTime(2026, 11, 1));
    expect(FinanzasPeriodo.mes.fin(DateTime(2026, 11, 1)), DateTime(2026, 11, 30));
    expect(FinanzasPeriodo.mes.fin(DateTime(2028, 2, 1)), DateTime(2028, 2, 29));
    expect(FinanzasPeriodo.mes.fin(DateTime(2026, 12, 1)), DateTime(2026, 12, 31));
  });

  test('trimestre y año contienen al mes elegido', () {
    expect(FinanzasPeriodo.trimestre.inicio(DateTime(2026, 11, 1)), DateTime(2026, 10, 1));
    expect(FinanzasPeriodo.trimestre.fin(DateTime(2026, 11, 1)), DateTime(2026, 12, 31));
    expect(FinanzasPeriodo.trimestre.fin(DateTime(2026, 2, 1)), DateTime(2026, 3, 31));
    expect(FinanzasPeriodo.anio.fin(DateTime(2025, 6, 1)), DateTime(2025, 12, 31));
  });

  test('nombre del período: "este mes" solo si incluye hoy', () {
    final hoy = DateTime(2026, 12, 1);
    expect(FinanzasPeriodo.mes.nombreDe(DateTime(2026, 12, 1), hoy), 'este mes');
    expect(FinanzasPeriodo.mes.nombreDe(DateTime(2026, 11, 1), hoy), 'noviembre de 2026');
    expect(FinanzasPeriodo.trimestre.nombreDe(DateTime(2026, 11, 1), hoy), 'Oct - Dic 2026');
    expect(FinanzasPeriodo.anio.nombreDe(DateTime(2025, 3, 1), hoy), '2025');
    expect(FinanzasPeriodo.anio.nombreDe(DateTime(2026, 3, 1), hoy), 'este año');
  });
}

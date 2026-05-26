import 'package:albaran_paquetes/models/enums.dart';
import 'package:albaran_paquetes/services/parser_codigo_paquete.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parsea JSON completo del paquete', () {
    const json = '''
{
  "cliente": "CLI-100",
  "referencia": "REF-2024",
  "bultos": 3,
  "operacion": "entrega",
  "servicio": "express12",
  "paquete": "nacional",
  "codigo": "PKG-XYZ",
  "nombre_destinatario": "Ana López",
  "id_destinatario": "SPEN-99"
}
''';
    final datos = ParserCodigoPaquete.parsear(json);
    expect(datos.numeroCliente, 'CLI-100');
    expect(datos.numeroReferencia, 'REF-2024');
    expect(datos.numeroBultos, 3);
    expect(datos.tipoOperacion, TipoOperacion.entrega);
    expect(datos.tipoServicio, TipoServicio.express12);
    expect(datos.tipoPaquete, TipoPaquete.nacional);
    expect(datos.codigoRaw, 'PKG-XYZ');
    expect(datos.nombreDestinatario, 'Ana López');
    expect(datos.idDestinatario, 'SPEN-99');
  });

  test('parsea formato pipe', () {
    const pipe =
        'CLI-1|REF-2|2|recepcion|normal24|local|COD-1|Juan|SPEN-1';
    final datos = ParserCodigoPaquete.parsear(pipe);
    expect(datos.numeroCliente, 'CLI-1');
    expect(datos.numeroReferencia, 'REF-2');
    expect(datos.numeroBultos, 2);
    expect(datos.tipoOperacion, TipoOperacion.recepcion);
  });

  test('texto simple usa referencia', () {
    final datos = ParserCodigoPaquete.parsear('SIMPLE-REF-001');
    expect(datos.numeroReferencia, 'SIMPLE-REF-001');
    expect(datos.codigoRaw, 'SIMPLE-REF-001');
  });
}

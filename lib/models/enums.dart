/// Recepción en almacén o entrega al destinatario.
enum TipoOperacion {
  recepcion('Recepción'),
  entrega('Entrega');

  const TipoOperacion(this.etiqueta);
  final String etiqueta;
}

/// Plazo de servicio logístico.
enum TipoServicio {
  express12('Express 12 horas'),
  normal24('Normal 24 horas'),
  estandar('Estándar sin tiempo');

  const TipoServicio(this.etiqueta);
  final String etiqueta;
}

/// Alcance geográfico del envío.
enum TipoPaquete {
  local('Local'),
  nacional('Nacional'),
  internacional('Internacional');

  const TipoPaquete(this.etiqueta);
  final String etiqueta;
}

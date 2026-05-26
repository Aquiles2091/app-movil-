enum RolUsuario {
  administrador('Administrador'),
  mensajero('Mensajero');

  const RolUsuario(this.etiqueta);
  final String etiqueta;

  /// Etiqueta con numeral para detalle de albarán: "Mensajero #" / "Administrador #"
  String get prefijoDetalle => '$etiqueta #';
}

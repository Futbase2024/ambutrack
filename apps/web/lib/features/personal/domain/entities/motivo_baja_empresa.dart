/// Motivo por el que una persona deja la empresa (`tpersonal.motivo_baja_empresa`).
///
/// No confundir con las bajas temporales (médica, vacaciones…), que son ausencias.
enum MotivoBajaEmpresa {
  finContrato('fin_contrato', 'Fin de contrato'),
  voluntaria('voluntaria', 'Baja voluntaria'),
  despido('despido', 'Despido'),
  excedencia('excedencia', 'Excedencia'),
  jubilacion('jubilacion', 'Jubilación'),
  incapacidad('incapacidad', 'Incapacidad permanente'),
  otro('otro', 'Otro');

  const MotivoBajaEmpresa(this.value, this.label);

  /// Valor guardado en base de datos
  final String value;

  /// Texto para mostrar
  final String label;

  static MotivoBajaEmpresa? fromString(String? value) {
    if (value == null) {
      return null;
    }
    for (final MotivoBajaEmpresa m in MotivoBajaEmpresa.values) {
      if (m.value == value) {
        return m;
      }
    }
    return MotivoBajaEmpresa.otro;
  }
}

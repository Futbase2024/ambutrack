part of '../turno_form_dialog.dart';

/// Sugerencias de turno (habitual / último) a partir del historial del
/// personal y textos del resumen de asignación.
mixin _TurnoFormSugerencias on State<TurnoFormDialog>, _TurnoFormCatalogos, _TurnoFormHorario, _TurnoFormPuestos {
  SugerenciasTurno _sugerencias = SugerenciasTurno.vacia;
  bool _isLoadingSugerencias = false;

  /// Sugerencia aplicada actualmente (null si el usuario ha cambiado algo a mano)
  SugerenciaTurno? _sugerenciaAplicada;

  /// Selectores de asignación desplegados ("Más opciones")
  bool _masOpciones = false;

  /// Cambia al aplicar una sugerencia para reconstruir los desplegables
  /// (usan `initialValue` y no reflejan cambios externos)
  int _revisionAsignacion = 0;

  Future<void> _loadSugerencias(String idPersonal) async {
    setState(() => _isLoadingSugerencias = true);
    final SugerenciasTurno s = await SugerenciaTurnoLoader().cargar(idPersonal: idPersonal, dia: _fechaInicio);
    if (!mounted) {
      return;
    }
    setState(() {
      _sugerencias = s;
      _isLoadingSugerencias = false;
    });
    if (s.habitual != null) {
      _aplicarSugerencia(s.habitual!);
    } else if (_idContrato == null || _categoriaPersonal == null) {
      // Sin historial: mostrar directamente los campos obligatorios
      setState(() => _masOpciones = true);
    }
  }

  void _aplicarSugerencia(SugerenciaTurno s) {
    setState(() {
      _sugerenciaAplicada = s;
      _tipoTurno = s.tipoTurno;
      _idPlantillaSeleccionada = null;
      _idBase = _siExiste(s.idBase, _isLoadingBases, _basesDisponibles.map((BaseCentroEntity b) => b.id));
      _idVehiculo = _siExiste(
        s.idVehiculoLibre,
        _isLoadingVehiculos,
        _vehiculosDisponibles.map((VehiculoEntity v) => v.id),
      );
      _idDotacion = _siExiste(
        s.idDotacion,
        _isLoadingDotaciones,
        _dotacionesDisponibles.map((DotacionEntity d) => d.id),
      );
      _categoriaPersonal = s.categoriaPersonal ?? _categoriaPersonal;
      _idPuesto = s.idPuesto ?? _idPuesto;
      _incluirCategoria(_categoriaPersonal);
      _idContrato = _siExiste(
            widget.personal?.contratoAsignadoId ?? s.idContrato,
            _isLoadingContratos,
            _contratosDisponibles.map((ContratoEntity c) => c.id),
          ) ??
          _idContrato;
      _revisionAsignacion++;
    });
    _setHoras(s.horaInicio, s.horaFin);
    debugPrint('💡 Sugerencia aplicada: ${s.huella}');
  }

  /// Cambio manual del tipo de turno: deja de estar aplicada la sugerencia
  void _onTipoManual(TipoTurno tipo) {
    _sugerenciaAplicada = null;
    _onTipoTurnoSelected(tipo);
  }

  /// Cambio manual de un catálogo (contrato, base, dotación, función, vehículo)
  void _setCatalogo(VoidCallback cambio) {
    setState(() {
      _sugerenciaAplicada = null;
      cambio();
    });
  }

  /// Solo conductor, técnico y TES llevan vehículo; el resto trabaja en su puesto
  bool get _muestraVehiculo => categoriaLlevaVehiculo(_categoriaPersonal);

  /// Cambio de función: si la nueva no lleva vehículo se quita el asignado
  void _setFuncion(String? funcion) {
    _setCatalogo(() {
      _categoriaPersonal = funcion;
      if (!categoriaLlevaVehiculo(funcion)) {
        _idVehiculo = null;
      }
    });
  }

  /// [id] si el catálogo aún carga (el loader lo incluirá) o si está en la lista
  String? _siExiste(String? id, bool cargando, Iterable<String> ids) {
    if (id == null || cargando) {
      return id;
    }
    return ids.contains(id) ? id : null;
  }

  void _incluirCategoria(String? categoria) {
    if (categoria == null || _isLoadingCategorias) {
      return;
    }
    if (!_categoriasDisponibles.any((CategoriaPersonalEntity c) => c.categoria == categoria)) {
      _categoriasDisponibles = <CategoriaPersonalEntity>[
        CategoriaPersonalEntity(id: '', nombre: '', categoria: categoria),
        ..._categoriasDisponibles,
      ];
    }
  }

  // ─── Textos para el resumen y las tarjetas ───────────────────────────

  String? _nombreBase(String? id) => _basesDisponibles.where((BaseCentroEntity b) => b.id == id).firstOrNull?.nombre;

  String? _matricula(String? id) =>
      _vehiculosDisponibles.where((VehiculoEntity v) => v.id == id).firstOrNull?.matricula;

  String? _nombreDotacion(String? id) =>
      _dotacionesDisponibles.where((DotacionEntity d) => d.id == id).firstOrNull?.nombre;

  String? _codigoContrato(String? id) =>
      _contratosDisponibles.where((ContratoEntity c) => c.id == id).firstOrNull?.codigo;

  /// "Base Centro · 1234-ABC · TES" de una sugerencia
  String _detalleSugerencia(SugerenciaTurno s) {
    final String? lugar = categoriaLlevaVehiculo(s.categoriaPersonal) ? _matricula(s.idVehiculo) : _nombrePuesto(s.idPuesto);
    return <String?>[_nombreBase(s.idBase), lugar, s.categoriaPersonal]
        .whereType<String>()
        .join(' · ');
  }

  /// Datos actuales de la asignación para [TurnoResumenCard]
  List<TurnoResumenDato> get _resumenAsignacion => <TurnoResumenDato>[
        TurnoResumenDato(Icons.place_outlined, 'Base', _nombreBase(_idBase)),
        if (_muestraVehiculo)
          TurnoResumenDato(Icons.local_shipping_outlined, 'Vehículo', _matricula(_idVehiculo))
        else
          TurnoResumenDato(Icons.work_outline, 'Puesto', _nombrePuesto(_idPuesto)),
        TurnoResumenDato(Icons.badge_outlined, 'Función', _categoriaPersonal, required: true),
        TurnoResumenDato(Icons.description_outlined, 'Contrato', _codigoContrato(_idContrato), required: true),
        TurnoResumenDato(Icons.groups_outlined, 'Dotación', _nombreDotacion(_idDotacion)),
      ];
}

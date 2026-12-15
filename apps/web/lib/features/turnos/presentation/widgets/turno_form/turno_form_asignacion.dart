part of '../turno_form_dialog.dart';

/// Selectores de asignación ("Más opciones"): contrato, base, dotación,
/// función, vehículo, plantilla, observaciones y estado (solo al editar).
class _AsignacionSection extends StatelessWidget {
  const _AsignacionSection({required this.s, super.key});

  final _TurnoFormDialogState s;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Contrato',
              required: true,
              child: s._isLoadingContratos
                  ? const TurnoFormLoadingField()
                  : GestionDropdownField<String?>(
                      value: s._idContrato,
                      hint: 'Selecciona un contrato',
                      required: true,
                      options: <GestionOption<String?>>[
                        const GestionOption<String?>(null, 'Sin contrato'),
                        ...s._contratosDisponibles.map(
                          (ContratoEntity c) => GestionOption<String?>(
                            c.id,
                            '${c.codigo} - ${c.descripcion ?? c.tipoContrato ?? 'Sin descripción'}',
                          ),
                        ),
                      ],
                      onChanged: (String? v) => s._setCatalogo(() => s._idContrato = v),
                    ),
            ),
            GestionFormRow(
              label: 'Función',
              required: true,
              child: s._isLoadingCategorias
                  ? const TurnoFormLoadingField()
                  : GestionDropdownField<String?>(
                      value: s._categoriaPersonal,
                      hint: 'Selecciona la función',
                      required: true,
                      options: <GestionOption<String?>>[
                        const GestionOption<String?>(null, 'Sin función'),
                        ...s._categoriasDisponibles.map(
                          (CategoriaPersonalEntity c) => GestionOption<String?>(c.categoria, c.categoria),
                        ),
                      ],
                      onChanged: s._setFuncion,
                    ),
            ),
          ],
        ),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Base',
              child: s._isLoadingBases
                  ? const TurnoFormLoadingField()
                  : GestionDropdownField<String?>(
                      value: s._idBase,
                      hint: 'Selecciona una base',
                      options: <GestionOption<String?>>[
                        const GestionOption<String?>(null, 'Sin base'),
                        ...s._basesDisponibles.map(
                          (BaseCentroEntity b) => GestionOption<String?>(b.id, b.nombre),
                        ),
                      ],
                      onChanged: (String? v) => s._setCatalogo(() => s._idBase = v),
                    ),
            ),
            if (s._muestraVehiculo)
              GestionFormRow(
                label: 'Vehículo',
                child: GestionSearchField<String>(
                  value: s._idVehiculo,
                  loading: s._isLoadingVehiculos,
                  hint: 'Buscar por matrícula, modelo...',
                  options: s._vehiculosDisponibles
                      .map((VehiculoEntity v) => GestionOption<String>(v.id, '${v.matricula} - ${v.modelo}'))
                      .toList(),
                  onChanged: (String? v) => s._setCatalogo(() => s._idVehiculo = v),
                ),
              )
            else
              GestionFormRow(
                label: 'Puesto',
                child: GestionSearchField<String>(
                  value: s._idPuesto,
                  loading: s._isLoadingPuestos,
                  hint: 'Buscar puesto...',
                  options: s._puestosDisponibles
                      .map((PuestoEntity p) => GestionOption<String>(p.id, p.nombre))
                      .toList(),
                  onChanged: (String? v) => s._setCatalogo(() => s._idPuesto = v),
                ),
              ),
          ],
        ),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Dotación',
              child: s._isLoadingDotaciones
                  ? const TurnoFormLoadingField()
                  : GestionDropdownField<String?>(
                      value: s._idDotacion,
                      hint: 'Selecciona una dotación',
                      options: <GestionOption<String?>>[
                        const GestionOption<String?>(null, 'Sin dotación'),
                        ...s._dotacionesDisponibles.map(
                          (DotacionEntity d) => GestionOption<String?>(d.id, d.nombre),
                        ),
                      ],
                      onChanged: (String? v) => s._setCatalogo(() => s._idDotacion = v),
                    ),
            ),
            GestionFormRow(
              label: 'Plantilla',
              child: s._isLoadingPlantillas
                  ? const TurnoFormLoadingField()
                  : GestionDropdownField<String?>(
                      value: s._idPlantillaSeleccionada,
                      hint: 'Selecciona una plantilla (opcional)',
                      options: <GestionOption<String?>>[
                        const GestionOption<String?>(null, 'Sin plantilla'),
                        ...s._plantillasDisponibles.map(
                          (PlantillaTurnoEntity p) => GestionOption<String?>(
                            p.id,
                            p.nombre,
                            color: TurnoFormUtils.parseHexColor(p.color),
                          ),
                        ),
                      ],
                      onChanged: s._onPlantillaChanged,
                    ),
            ),
          ],
        ),
        GestionFormRow(
          label: 'Observaciones',
          multiline: true,
          child: GestionTextField(
            controller: s._observacionesController,
            hint: 'Notas adicionales sobre el turno...',
            maxLines: 2,
          ),
        ),
        if (s._isEditing)
          GestionFormRow(
            label: 'Estado',
            child: GestionSwitchField(value: s._activo, text: 'Turno activo', onChanged: s._setActivo),
          ),
      ],
    );
  }
}

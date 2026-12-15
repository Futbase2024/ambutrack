import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/preparador_importacion_personal.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/cubit/importacion_personal_cubit.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/widgets/fila_listado_form_dialog.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/widgets/importacion_personal_revision.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Fila de la tabla de revisión
class ImportacionPersonalFila extends StatelessWidget {
  const ImportacionPersonalFila({required this.revision, required this.marcada, super.key});

  final FilaRevision revision;
  final bool marcada;

  Future<void> _editar(BuildContext context) async {
    final ImportacionPersonalCubit cubit = context.read<ImportacionPersonalCubit>();
    final FilaListadoPersonal? corregida = await mostrarFilaListadoFormDialog(context, revision.fila);
    if (corregida != null) {
      cubit.editarFila(revision.indice, corregida);
    }
  }

  @override
  Widget build(BuildContext context) {
    final FilaListadoPersonal f = revision.fila;
    final List<String> telefonos =
        <String?>[revision.datos.movil, revision.datos.telefono].whereType<String>().toList();
    const TextStyle celda = TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.tableCellText);
    return InkWell(
      onTap: revision.seleccionable ? () => context.read<ImportacionPersonalCubit>().alternar(revision.indice) : null,
      child: Container(
        color: marcada ? AppColors.tableSelectedRowBg : null,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding, vertical: AppSizes.spacingSmall),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: ColumnasImportacion.casilla,
              child: Checkbox(
                value: marcada,
                onChanged: revision.seleccionable
                    ? (_) => context.read<ImportacionPersonalCubit>().alternar(revision.indice)
                    : null,
              ),
            ),
            SizedBox(width: ColumnasImportacion.estado, child: _EstadoBadge(estado: revision.estado)),
            Expanded(flex: ColumnasImportacion.nombre, child: _Nombre(fila: f)),
            SizedBox(
              width: ColumnasImportacion.dni,
              child: Text(revision.datos.dni ?? '—', style: celda, overflow: TextOverflow.ellipsis),
            ),
            SizedBox(
              width: ColumnasImportacion.telefonos,
              child: Text(telefonos.isEmpty ? '—' : telefonos.join('\n'), style: celda),
            ),
            Expanded(
              flex: ColumnasImportacion.email,
              child: Text(revision.datos.email ?? '—', style: celda, overflow: TextOverflow.ellipsis),
            ),
            Expanded(
              flex: ColumnasImportacion.poblacion,
              child: Text(
                <String>[f.codigoPostal, f.poblacion].where((String s) => s.isNotEmpty).join(' ').ifEmpty('—'),
                style: celda,
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ),
            Expanded(flex: ColumnasImportacion.detalle, child: _Detalle(revision: revision)),
            SizedBox(
              width: ColumnasImportacion.editar,
              child: AppIconButton(
                icon: Icons.edit_outlined,
                tooltip: 'Corregir datos',
                color: AppColors.secondaryLight,
                size: 36,
                onPressed: () => _editar(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String otro) => isEmpty ? otro : this;
}

class _Nombre extends StatelessWidget {
  const _Nombre({required this.fila});

  final FilaListadoPersonal fila;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '${fila.apellidos.ifEmpty('(sin apellidos)')}, ${fila.nombre.ifEmpty('(sin nombre)')}',
          style: const TextStyle(fontSize: AppSizes.fontSmall, fontWeight: FontWeight.w600, color: AppColors.gray900),
          overflow: TextOverflow.ellipsis,
        ),
        if (fila.codigo.isNotEmpty)
          Text(
            'Código ${fila.codigo}${fila.pagina > 0 ? ' · pág. ${fila.pagina}' : ''}',
            style: const TextStyle(fontSize: AppSizes.fontXs, color: AppColors.gray500),
          ),
      ],
    );
  }
}

class _EstadoBadge extends StatelessWidget {
  const _EstadoBadge({required this.estado});

  final EstadoFilaImportacion estado;

  @override
  Widget build(BuildContext context) {
    final (Color fondo, Color texto) = switch (estado) {
      EstadoFilaImportacion.nueva => (AppColors.successSoft, AppColors.success),
      EstadoFilaImportacion.existente => (AppColors.infoSoft, AppColors.info),
      EstadoFilaImportacion.repetida => (AppColors.gray100, AppColors.gray600),
      EstadoFilaImportacion.soloNombre => (AppColors.warningSoft, AppColors.warning),
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(AppSizes.radiusSmall)),
          child: Text(
            estado.etiqueta,
            style: TextStyle(fontSize: AppSizes.fontXs, fontWeight: FontWeight.w700, color: texto),
          ),
        ),
      ),
    );
  }
}

/// Qué se hará con la fila y los avisos
class _Detalle extends StatelessWidget {
  const _Detalle({required this.revision});

  final FilaRevision revision;

  String get _accion {
    final PersonalExistenteEntity? e = revision.existente;
    return switch (revision.estado) {
      EstadoFilaImportacion.nueva => 'Se crea una ficha nueva',
      EstadoFilaImportacion.soloNombre => 'Ficha nueva solo con el nombre',
      EstadoFilaImportacion.repetida => 'No se importa (repetida)',
      EstadoFilaImportacion.existente when revision.camposACompletar.isEmpty =>
        'Ya existe ${e?.nombreCompleto ?? ''}: no hay datos nuevos',
      EstadoFilaImportacion.existente => 'Ficha de ${e?.nombreCompleto ?? ''} '
          '(por ${revision.coincidePorDni ? 'DNI' : 'nombre'}${e?.activo == false ? ', de baja' : ''}). '
          'Completa: ${revision.camposACompletar.join(', ')}',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(_accion, style: const TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray800)),
        for (final String aviso in revision.avisos)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.warning),
                const SizedBox(width: AppSizes.spacingXs),
                Expanded(
                  child: Text(aviso, style: const TextStyle(fontSize: AppSizes.fontXs, color: AppColors.warning)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

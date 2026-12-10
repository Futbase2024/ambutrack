# Plan: rol "Responsable de Farmacia y Material" + módulo ITS

> Estado: **APROBADO E IMPLEMENTADO** (10/12/2026, "dale a todo") · Rama: `rediseno-stitch-movil`
> Supabase: `ycmopmnrhrpnnzkvnihr`

## Estado de la implementación (10/12/2026)

- **Decisiones**: se aceptaron todas las propuestas (D1, D8–D12). En D7 se mantiene la opción (a): la ITS va
  separada de la homologación sanitaria y BD-ITS-9 no se hace.
- **Fases A y C a la vez**: el jefe de mantenimiento activo ya tiene `responsable_farmacia` como rol extra
  (USR-1), así que retirarle el acceso sanitario no le corta nada, ni siquiera con las apps antiguas. Esas apps
  comprueban los permisos con `fn_rol_en`, que tiene en cuenta el multirol.
- **Migraciones aplicadas**, probadas antes con ROLLBACK:
  - `20261211100000_rol_responsable_farmacia.sql`: rol, CHECK, `fn_notificar_por_roles`,
    `crear_notificacion_farmacia`, 5 funciones sanitarias, 3 compartidas y 61 políticas RLS. También pasa las
    políticas que usaban `fn_rol_actual()` a `fn_rol_en()`, y da el rol extra al jefe de mantenimiento.
  - `20261211101000_modulo_its.sql`: `vehiculo_its`, vista, bloqueo, avisos (`vehiculo_its_avisos` +
    `fn_its_enviar_avisos`), alertas `its` en el cron y storage `documentos/its/{empresa}/…`.
  - `20261211102000_alertas_tipo_its.sql`: el CHECK de `talertas_mantenimiento.tipo` admite `its`.
- **Cambios respecto al diseño**:
  - Avisos ITS: en vez de reiniciar `notificada_severidad`, se usa una tabla de hitos ya avisados
    (`vehiculo_its_avisos`). Avisa a 30 días, a 7 días y cada día mientras esté vencida o desfavorable.
  - Severidad en `talertas_mantenimiento` (escala existente):
    - `info`: 30 días o menos, o sin ITS
    - `aviso`: 7 días o menos
    - `critica`: vencida o desfavorable
  - Las alertas `its` no se mandan por el aviso genérico a gestores de flota.
  - La generación nocturna de traslados no asigna vehículo, así que el bloqueo no le afecta.
- **Core**: datasource `vehiculo_its` con modelos manuales (sin build_runner). `flutter analyze`: 0 issues.
- **Edge function**: `admin-users` v6 desplegada, con `responsable_farmacia` en `ROLES_VALIDOS`.
- **Web**:
  - Rol, permisos, menú y ruta `/flota/its`.
  - Feature `features/vehiculos/its/` con flota, formulario, historial y certificado.
  - Pestaña ITS en el panel del vehículo.
  - Tráfico y cuadrante marcan "No asignable (ITS)"; el admin confirma antes de forzar.
  - `flutter analyze` 0 issues y 68 tests.
- **Móvil**:
  - Modo `/farmacia` (Inicio · Solicitudes · Almacén · Flota · Perfil), con el almacén movido desde JM.
  - Widgets comunes en `core/widgets/jefatura/`.
  - `features/its/` compartida por los dos modos.
  - Navegación de los avisos `reposicion_solicitada` e ITS.
  - `flutter analyze` 0 issues y 131 tests.

### Pendientes resueltos (10/12/2026, segunda tanda)

1. ✅ Tráfico web: el estado `loaded` lleva `errorAccion`. El bloc lo rellena cuando falla una asignación (sin
   perder la rejilla) y `TraficoErrorAccionListener` muestra el diálogo (el de ITS si es el trigger).
   build_runner solo sobre `trafico_diario_state.freezed.dart`. Test: `trafico_diario_error_accion_test.dart`.
2. ✅ La UI comprueba la ITS con la fecha del traslado o de la asignación del cuadrante
   (`ItsEstadoVehiculoEntity.bloqueaEn`, misma regla que `fn_vehiculo_its_bloqueado`).
3. ✅ Dashboard web: tarjetas ITS y Solicitudes (`DashboardFlotaCards`, `FlotaMaterialCubit`); admin las ve en
   `FlotaMaterialCard` del panel operativo.
4. ✅ Pestaña ITS en la ficha completa del vehículo (`ficha_tab_its.dart`).
5. ✅ Móvil: certificado ITS como foto o PDF (`file_picker` ^13.6.1).
6. ✅ Métodos de más de 40 líneas divididos en `responsable_farmacia/` e `its/` (`rf_hoja_comunes.dart`).
7. ⏳ USR-2: pendiente de saber quién es la persona definitiva.
8. ✅ `crear_notificacion_gestores_flota` ya no se puede llamar desde la app
   (`20261211103000_revocar_notificacion_gestores_flota.sql`). Queda igual `crear_notificacion_jefes_personal`,
   que la app sí usa.

## 0. Resumen

1. Se crea el rol `responsable_farmacia` (etiqueta "Responsable de Farmacia y Material"). Se queda con todo el
   almacén sanitario: stock, lotes, FEFO, caducidades, medicación, electromedicina, gases, dotación de vehículos
   y solicitudes de reposición.
2. `jefe_mantenimiento` se queda solo con la mecánica: vehículos, ITV, taller, órdenes, repuestos y averías.
3. Se crea el módulo **ITS** (Inspección Técnico-Sanitaria). Lo gestionan los dos roles.
4. El despliegue va en **3 fases** para que nadie se quede sin acceso a mitad de camino:
   - Fase A, aditiva: el rol nuevo entra en todo lo sanitario.
   - Fase B: apps web y móvil.
   - Fase C: el jefe de mantenimiento sale de lo sanitario.

---

## 1. Decisiones

| # | Decisión | Estado |
|---|----------|--------|
| D1 | Código del rol: `responsable_farmacia`. En Dart: `UserRole.responsableFarmacia` y `ModoApp.responsableFarmacia` | Propuesta |
| D2 | Jefe de mantenimiento pierde el almacén sanitario. Durante la transición recibe `responsable_farmacia` como rol extra en `usuario_roles` | Decidido |
| D3 | ITS: periodicidad **configurable por vehículo** (`tvehiculos.its_intervalo_meses`). La próxima fecha se calcula y se puede editar a mano | Decidido |
| D4 | ITS caducada → **aviso + vehículo no asignable**. El admin puede forzar la asignación y queda registrado | Decidido |
| D5 | Avisos de vencimiento: **30 días, 7 días y al caducar** (y cada día que siga vencida) | Decidido |
| D6 | La ITS va en una tabla nueva `vehiculo_its`. No se reutilizan `titv_revisiones.tipo='inspeccion_especial'` ni la alerta `homologacion` | Decidido |
| D7 | ⚠️ **Ver §2.1**: `tvehiculos` ya tiene datos de homologación sanitaria (112/112 con fecha) | **A confirmar** |
| D8 | Un vehículo **sin ningún registro ITS** genera aviso pero **no se bloquea**. Solo se bloquea si su última ITS está vencida o fue desfavorable. Si no, el día 1 quedarían bloqueados los 112 vehículos | **A confirmar** |
| D9 | `its_intervalo_meses` por defecto: **24**, editable por vehículo | **A confirmar** |
| D10 | El rol `tecnico` mantiene el acceso operativo al almacén (está en `fn_sv_exigir_almacen` y en las RLS de almacén) como auxiliar | **A confirmar** |
| D11 | `jefe_trafico` mantiene la **lectura** de almacén, electromedicina y talleres, como ahora | Propuesta |
| D12 | Móvil: **sección propia** `features/responsable_farmacia`. Las pantallas de almacén se **mueven** desde `jefe_mantenimiento`, no se duplican. La ITS va en `features/its`, compartida por los dos modos | Propuesta |

### 2.1 Aviso sobre D6/D7: la homologación sanitaria ya existe

`tvehiculos` tiene las columnas `homologacion_sanitaria` (valores `VIGENTE` y `PENDIENTE`), `fecha_homologacion`,
`fecha_vencimiento_homologacion` y `organismo_homologador`. Las **112** filas tienen fecha.

- Ya las usan `fn_refrescar_alertas_mantenimiento`, `verificar_alertas_vehiculo` (de ahí sale la alerta
  `homologacion`) y `vehiculo_detail_panel.dart` en la web.
- La certificación técnico-sanitaria de una ambulancia (RD 836/2012) suele ser precisamente esa "homologación".

Opciones:

- **(a) Separadas.** Es lo decidido en D6. La ITS es otra cosa y la homologación sigue como está. Riesgo: dos
  avisos de vencimiento parecidos para cada vehículo.
- **(b) Recomendada si son lo mismo.**
  - `vehiculo_its` pasa a ser la fuente de verdad.
  - Se siembra una fila por vehículo a partir de `fecha_homologacion`, `fecha_vencimiento_homologacion` y
    `organismo_homologador`.
  - La alerta `homologacion` se sustituye por `its`.
  - Las columnas de `tvehiculos` se mantienen de solo lectura, sincronizadas por trigger, y se eliminan más
    adelante.

**Hasta que confirmes, el plan sigue la opción (a).** Si eliges la (b), se añade la tarea BD-ITS-9.

---

## 2. Investigación: funciones SQL (12)

| Función | Uso | Clasificación | Acción |
|---------|-----|---------------|--------|
| `fn_sv_exigir_almacen` | La llaman `fn_servir_reposicion`, `fn_rechazar_reposicion`, `fn_reponer_lote`, `fn_devolver_a_almacen`, `fn_baja_lote_vehiculo` y `fn_sv_transferir_interno` | 🟢 Sanitario | `jefe_mantenimiento` → `responsable_farmacia` (con `tecnico` si se confirma D10) |
| `fn_registrar_lote_vehiculo` | Lotes de la dotación del vehículo | 🟢 Sanitario | Igual. Los roles operativos se mantienen |
| `fn_editar_lote_vehiculo` | Ídem | 🟢 Sanitario | Igual |
| `fn_stock_vehiculo_proteger_plantilla` (trigger de `stock_vehiculo`) | Proteger la dotación de la plantilla | 🟢 Sanitario | Igual. Cambiar también el texto del error |
| `rpc_aplicar_plantilla_equipamiento` | Aplicar plantillas de dotación | 🟢 Sanitario | Igual |
| `fn_jm_exigir_rol` | La llaman `fn_jm_agenda`, `fn_jm_programar_cita` y `fn_jm_historial_incidencia` | 🔧 Mecánica | Sin cambios |
| `reenviar_aviso_averia` | Reenviar avisos de avería | 🔧 Mecánica | Sin cambios |
| `crear_notificacion_gestores_flota` | La llaman `fn_notificar_nueva_averia` (mecánica), `fn_solicitar_reposicion` (sanitario) y `fn_refrescar_alertas_mantenimiento` (las dos cosas) | 🟣 Ambos | Ver BD-4: nueva `fn_notificar_por_roles(p_roles, …)` |
| `fn_refrescar_alertas_mantenimiento` | Cron diario `alertas-mantenimiento-diarias` (05:00): ITV, seguro, homologación y mantenimiento | 🟣 Ambos | Añadir el tipo `its` y avisar a los dos roles. Lo demás sigue avisando solo a mecánica |
| `fn_gestionar_alerta_mantenimiento` | Posponer o resolver alertas | 🟣 Ambos | Añadir `responsable_farmacia`, limitado a las alertas de tipo `its` |
| `fn_historial_registro` | Historial de auditoría | 🟣 Ambos | Añadir `responsable_farmacia` |
| `fn_puede_ver_personal` | Ver nombres del personal | 🟣 Ambos | Añadir `responsable_farmacia`, porque necesita ver quién solicita |

`fn_solicitar_reposicion` no menciona el rol directamente, pero avisa a través de
`crear_notificacion_gestores_flota`. Tiene que pasar a avisar a `admin` y `responsable_farmacia`.

## 3. Investigación: RLS (158 políticas en 50 tablas)

### 🟢 Sanitario: entra `responsable_farmacia` (fase A) y sale `jefe_mantenimiento` (fase C)

| Tablas |
|--------|
| `almacenes`, `stock`, `stock_almacen`, `entradas_almacen`, `detalle_entradas_almacen`, `transferencias_stock`, `movimientos_stock`, `alertas_stock` |
| `productos`, `proveedores` (los del almacén; los del taller son `tproveedores_taller`) |
| `mantenimiento_electromedicina` |
| `stock_vehiculo`, `plantillas_equipamiento`, `plantilla_equipamiento_items` |
| `solicitudes_reposicion` (SELECT) |

`stock_vehiculo_lotes` solo tiene `p_empresa`: la escritura va por RPC y no hay que tocarla.

### 🟣 Ambos: se añade `responsable_farmacia` y `jefe_mantenimiento` se queda

| Tabla | Motivo |
|-------|--------|
| `revisiones_mensuales`, `items_revision` | Revisión mensual del vehículo, que incluye material. **Hay que comprobar el contenido**: si es solo material, pasa a 🟢 |
| `tequipamiento_vehiculo` | Equipamiento fijo del vehículo |
| `talertas_mantenimiento` (SELECT) | Para ver las alertas `its` |
| `tvehiculos` (UPDATE) | Para `its_intervalo_meses` |
| `storage.objects`, bucket `documentos` | Certificados ITS. Para el rol nuevo, limitado al prefijo `*/its/*` |

### 🔧 Mecánica: sin cambios

`incidencias_vehiculos`, `taverias`, `tmantenimientos`, `tordenes_reparacion`, `trepuestos_orden`,
`ttalleres`, `tproveedores_taller`, `tconsumo_combustible`, `tdocumentos_vehiculo`,
`ambutrack_documentacion_vehiculos`, `thistorial_ubicaciones`, `tvehiculos` (resto de operaciones).

### 📚 Tablas maestras (16): sin cambios

`jefe_mantenimiento` sigue con escritura. `responsable_farmacia` solo necesita lectura, que ya es abierta.

Son: `tcategorias`, `tcategorias_vehiculo`, `tcentros_hospitalarios`, `tcomunidades`, `tespecialidades`,
`tfacultativos`, `tipos_ausencia`, `tipos_vehiculo`, `tmotivos_cancelacion`, `tmotivos_traslado`, `tpoblaciones`,
`tprotocolos_normativas`, `tprovincias`, `tpuestos`, `tsit_laboral`, `ttipos_traslado`.

### Rarezas que no se tocan en este plan

- `stock_vestuario` (SELECT) incluye a `jefe_mantenimiento`, pero el vestuario es de `jefe_personal`.
- `plantillas_equipamiento_delete` usa `fn_rol_actual() = 'admin'`, que no tiene en cuenta el multirol.
- Las políticas de `titv_revisiones` no usan roles: cualquier usuario de la empresa puede escribir.

Las anoto para la auditoría y no las cambio aquí.

## 4. Investigación: ficheros Dart (23 + 2 tests)

| Fichero | Clasificación | Cambio |
|---------|---------------|--------|
| **Web** | | |
| `core/auth/enums/user_role.dart` | Rol | + `responsableFarmacia('responsable_farmacia', 'Responsable de Farmacia y Material', …)`, que también cuenta como rol de gestión |
| `core/auth/enums/app_module.dart` | Módulos | + `its('its', 'ITS', '/flota/its')` |
| `core/auth/permissions/role_permissions.dart` | 🟢 / 🔧 | Lista nueva para el rol. A `jefeMantenimiento` se le quitan `almacen*`, `stockEquipamiento`, `plantillasEquipamiento` y `proveedores` (almacén); los dos reciben `its` |
| `core/auth/permissions/crud_permissions.dart` | 🟢 / 🔧 | Añadir el rol nuevo a los 4 mapas |
| `features/home/presentation/config/dashboard_role_config.dart` | 🟢 | Tarjetas propias: solicitudes pendientes, caducidades, stock bajo e ITS |
| `features/perfil/presentation/widgets/perfil_header.dart` | Etiqueta | Nuevo `case` |
| `features/usuarios/presentation/widgets/gestion/usuarios_gestion_columns.dart` | Etiqueta | Etiqueta y color (`AppColors`) |
| `features/administracion/permisos/presentation/widgets/permisos_helpers.dart` | Etiqueta | Nuevo `case` |
| `features/vehiculos/equipamiento/presentation/widgets/equipamiento_view_actions.dart` | 🟢 | `jefeMantenimiento` → `responsableFarmacia` |
| `test/unit/core/auth/permissions/role_permissions_test.dart`, `crud_permissions_test.dart` | Tests | Actualizar los casos |
| **Móvil** | | |
| `core/utils/modo_app.dart` | Modo | + `responsableFarmacia` (ruta `/farmacia`). El resumen de `jefeMantenimiento` deja de decir "almacén" |
| `core/utils/rol_label.dart` | Etiqueta | Nuevo rol en las 3 listas |
| `core/config/router_config.dart`, `core/config/routes/jefatura_routes.dart` | Rutas | + `responsableFarmaciaShellRoute` |
| `core/di/injection.dart` | DI | + `registrarResponsableFarmacia(getIt)` |
| `features/jefe_mantenimiento/routes/jefe_mantenimiento_routes.dart` | 🔧 | Se quita la pestaña "Almacén" |
| `features/jefe_mantenimiento/di/jefe_mantenimiento_di.dart` | 🔧 | Se quitan los cubits de almacén |
| `features/jefe_mantenimiento/presentation/widgets/jm_boton_planificar.dart` | 🔧 | Sin cambios |
| `features/notificaciones/domain/repositories/notificaciones_repository.dart` | Comentario | Actualizar el comentario de roles |
| **Core** | | |
| `equipamiento_vehiculo_contract.dart`, `plantillas_equipamiento_contract.dart`, `notificaciones_contract.dart` | Comentarios | Actualizar los roles |
| `jefatura_mantenimiento_contract.dart` | 🔧 | Sin cambios |

Ficheros del móvil que **se mueven** de `jefe_mantenimiento` a `responsable_farmacia` (con prefijo `rf_`):

- Cubits: `jm_almacen_cubit`, `jm_solicitudes_cubit`, `jm_lotes_vehiculo_cubit`.
- Página: `jm_almacen_page`.
- Widgets: `jm_solicitudes_seccion`, `jm_servir_sheet`, `jm_transferir_sheet`, `jm_lotes_vehiculo_sheet`,
  `jm_movimientos_lista`.
- `jm_comunes`, `jm_motivo_dialog` y `jm_tiles` se usan en los dos sitios: pasan a `core/widgets/jefatura/`.
- `jm_inicio_secciones` y `jm_inicio_cubit` pierden el bloque de solicitudes y almacén.

---

## 5. Diseño del módulo ITS

### 5.1 BD

```sql
-- Intervalo por vehículo (D3/D9)
alter table tvehiculos add column its_intervalo_meses smallint not null default 24
  check (its_intervalo_meses between 1 and 120);

create table vehiculo_its (
  id                     uuid primary key default gen_random_uuid(),
  empresa_id             uuid not null references empresas(id),
  vehiculo_id            uuid not null references tvehiculos(id) on delete cascade,
  fecha_inspeccion       date not null,
  resultado              text not null check (resultado in ('favorable','favorable_con_deficiencias','desfavorable')),
  entidad_certificadora  text not null,
  numero_certificado     text,
  documento_path         text,          -- bucket privado 'documentos': {empresa}/its/{vehiculo}/{id}.pdf
  fecha_vencimiento      date,          -- calculada (fecha + intervalo), editable; null si es desfavorable
  deficiencias           jsonb not null default '[]',  -- [{descripcion, gravedad: leve|grave, subsanada, fecha_subsanacion}]
  observaciones          text,
  created_at/updated_at, created_by/updated_by
);
-- Índice (vehiculo_id, fecha_inspeccion desc). Si es desfavorable, fecha_vencimiento debe ser null (CHECK).
```

- RLS:
  - Policy RESTRICTIVE `p_empresa`.
  - SELECT para toda la empresa.
  - INSERT y UPDATE con `fn_rol_en(array['admin','jefe_mantenimiento','responsable_farmacia'])`.
  - DELETE solo para `admin`.
- Triggers:
  - `trg_00_empresa`.
  - `updated_at` y `updated_by`.
  - Calcular `fecha_vencimiento` si viene vacía y el resultado no es desfavorable.
- Vista `v_its_estado_vehiculo` (`security_invoker`): la última ITS de cada vehículo, con `estado` y
  `dias_restantes`. Los estados son:
  - `sin_its`
  - `vigente`
  - `proxima` (30 días o menos)
  - `critica` (7 días o menos)
  - `caducada`
  - `desfavorable`
- `fn_vehiculo_its_bloqueado(p_vehiculo uuid, p_fecha date) returns boolean`: devuelve true si el estado en esa
  fecha es `caducada` o `desfavorable`. `sin_its` no bloquea (D8).
- Bloqueo (D4):
  - Trigger BEFORE INSERT/UPDATE OF vehículo en `traslados.id_vehiculo`, `cuadrante_asignaciones.id_vehiculo` y
    `asignaciones_vehiculos_turnos.vehiculo_id`.
  - Si el vehículo está bloqueado y el usuario no es `admin`, se lanza una excepción (42501) con un mensaje claro.
  - Si es `admin`, se deja pasar y se registra en `fn_historial_registro` / auditoría.
  - ⚠️ El cron `generacion-traslados-nocturna` corre como `postgres`. Para ese caso se deja pasar, se genera una
    alerta y **no** se lanza excepción, para no romper la generación. Hay que comprobar antes si ese cron asigna
    vehículo.
- Alertas (D5): en `fn_refrescar_alertas_mantenimiento` se añade el tipo `its`, con severidad según los días que
  faltan:
  - 30 días o menos: `media`
  - 7 días o menos: `alta`
  - vencida o desfavorable: `critica`

  Se avisa a `admin`, `jefe_mantenimiento` y `responsable_farmacia` con `fn_notificar_por_roles`.

  Para el aviso diario mientras siga vencida, se pone a cero `notificada_severidad` cuando la alerta es `critica`
  y `es_plazo` con `dias < 0`. Así el cron de las 05:00 vuelve a avisar cada día.
- Storage: política en `storage.objects` para el bucket `documentos` con la ruta `*/its/*`. Los tres roles
  pueden escribir y toda la empresa puede leer (URL firmada).

### 5.2 Core datasource `packages/ambutrack_core_datasource/lib/src/datasources/vehiculo_its/`

```
entities/vehiculo_its_entity.dart        # + ItsDeficiencia, enum ItsResultado
entities/its_estado_vehiculo_entity.dart # fila de v_its_estado_vehiculo + enum ItsEstado
models/vehiculo_its_supabase_model.dart  # @JsonSerializable
models/its_estado_vehiculo_supabase_model.dart
implementations/supabase/supabase_vehiculo_its_datasource.dart
vehiculo_its_contract.dart   # getEstadoFlota(), getByVehiculo(id), create, update, delete,
                             # subirDocumento(bytes, nombre), urlDocumento(path), actualizarIntervalo(vehiculoId, meses)
vehiculo_its_factory.dart
```

Se exportan en el barrel solo Entity, Contract y Factory. Para generar el código hace falta `build_runner` en
core, que te pediré autorizar.

---

## 6. Tareas

### Fase A: BD aditiva

Cada migración se prueba primero con `BEGIN … ROLLBACK` vía `execute_sql`, simulando cada rol con
`set local role authenticated` y `request.jwt.claims`.

- [ ] **BD-1** `20261211100000_rol_responsable_farmacia.sql`
  - Insertar el rol en `roles`: `nombre`, `descripcion` y `permisos` (jsonb, siguiendo el formato de los
    existentes).
  - Ampliar el CHECK `usuarios_rol_check`.
- [ ] **BD-2** Funciones 🟢: añadir `responsable_farmacia` a las 5 funciones sanitarias **sin quitar todavía**
  `jefe_mantenimiento`.
- [ ] **BD-3** Funciones 🟣: añadir el rol nuevo a `fn_gestionar_alerta_mantenimiento` (solo tipo `its`),
  `fn_historial_registro` y `fn_puede_ver_personal`.
- [ ] **BD-4** Nueva `fn_notificar_por_roles(p_roles text[], p_tipo, p_titulo, p_mensaje, …)`, SECURITY DEFINER,
  con revoke de `public`/`anon` y grant a `authenticated`.
  - `crear_notificacion_gestores_flota` pasa a ser un envoltorio de `['admin','jefe_mantenimiento']`.
  - `fn_solicitar_reposicion` llama a `['admin','responsable_farmacia']`. En la fase A también incluye
    `jefe_mantenimiento`.
- [ ] **BD-5** RLS 🟢 y 🟣: recrear las políticas añadiendo `responsable_farmacia`. Es una migración por bloque
  (almacén, dotación, electromedicina, ambos).
- [ ] **BD-ITS-1** `its_intervalo_meses` y la tabla `vehiculo_its` con sus CHECK e índices.
- [ ] **BD-ITS-2** RLS, `p_empresa` y `trg_00_empresa`.
- [ ] **BD-ITS-3** Trigger para calcular `fecha_vencimiento`.
- [ ] **BD-ITS-4** Vista `v_its_estado_vehiculo` y `fn_vehiculo_its_bloqueado`.
- [ ] **BD-ITS-5** Triggers de bloqueo en las 3 tablas de asignación, con la excepción para admin y cron.
- [ ] **BD-ITS-6** Alertas `its` en `fn_refrescar_alertas_mantenimiento` y aviso diario cuando está vencida.
- [ ] **BD-ITS-7** Política de storage para `documentos/*/its/*`.
- [ ] **BD-ITS-8** Incluir `vehiculo_its` en `fn_auditar_multiempresa` y ejecutar los advisors de seguridad.
- [ ] (**BD-ITS-9**, solo si eliges la opción (b) de §2.1) Sembrar `vehiculo_its` desde la homologación,
  sustituir la alerta `homologacion` por `its` y añadir el trigger de sincronización.

### Core

- [ ] **CORE-1** Datasource `vehiculo_its` completo (§5.2) y exports.
- [ ] **CORE-2** Actualizar los comentarios de roles en 3 contratos.
- [ ] **CORE-3** `build_runner` y `flutter analyze` → 0 issues (pediré autorización).

### Fase B: web

- [ ] **WEB-1** `UserRole.responsableFarmacia` y las etiquetas (perfil, usuarios y permisos) con `AppColors`.
- [ ] **WEB-2** `role_permissions` y `crud_permissions`: lista del rol nuevo y lo sanitario fuera de
  `jefeMantenimiento`. Actualizar los 2 tests.
- [ ] **WEB-3** Menú: comprobar que se construye desde `role_permissions`; si no, ajustarlo a mano. ITS entra en
  "Flota".
- [ ] **WEB-4** `equipamiento_view_actions` y el dashboard del rol nuevo.
- [ ] **WEB-5** Feature ITS en `features/vehiculos/its/`:
  - `ItsRepository` (contrato) y `ItsRepositoryImpl` (pass-through al datasource), registrados **a mano** en
    `initializeDependencies()` de `core/di/locator.dart`.
  - `ItsBloc`.
  - Página `/flota/its` con `AppDataGridV5`: filtros por estado, badges con `Align` + `IntrinsicWidth`.
  - `ItsFormDialog` (crear/editar, `barrierDismissible: false`): subida del certificado, editor de
    deficiencias, cálculo de la fecha de vencimiento y edición de `its_intervalo_meses`.
  - Historial por vehículo.
  - `CrudOperationHandler`, `showConfirmationDialog`, `SafeArea`.
  - Límites: 400 líneas por fichero, 40 por método, sin `_buildX`.
- [ ] **WEB-6** Sección ITS en la ficha del vehículo, junto a ITV y homologación.
- [ ] **WEB-7** Tráfico: en `evaluador_candidatos` y en los selectores de vehículo, los vehículos con la ITS
  bloqueada aparecen marcados como "No asignable (ITS)". El admin ve la opción de forzar, con diálogo de
  confirmación profesional.
- [ ] **WEB-8** Comprobar que la edge function `admin-users` y la ficha de personal aceptan el rol nuevo en el
  selector de rol.

### Fase B: móvil

- [ ] **MOV-1** `ModoApp.responsableFarmacia` (`/farmacia`, icono `Icons.medication_rounded`), `rol_label` y la
  shell route con las pestañas **Inicio · Solicitudes · Almacén · Flota · Perfil**.
- [ ] **MOV-2** Mover el almacén, las solicitudes, los lotes, servir y transferir a
  `features/responsable_farmacia`, y los widgets comunes a `core/widgets/jefatura/`.
- [ ] **MOV-3** Jefe de mantenimiento: quitar la pestaña Almacén y el bloque de solicitudes del inicio, y
  actualizar el resumen del modo.
- [ ] **MOV-4** `features/its`, compartida por los dos modos:
  - Listado del estado de la flota.
  - Detalle con historial.
  - Alta y edición en bottom sheet (`SafeArea(top:false)`), con foto o PDF del certificado.
  - Entrada desde la ficha del vehículo y desde el inicio.
- [ ] **MOV-5** Inicio del rol nuevo: solicitudes pendientes, caducidades a 30 días, stock bajo e ITS próximas.
- [ ] **MOV-6** Las notificaciones `reposicion_solicitada` y las alertas `its` navegan a la pestaña que les toca.

### Migración de usuarios

- [ ] **USR-1** (en la fase A) Dar a `mantenimiento@ambutrack.com` el rol extra `responsable_farmacia` en
  `usuario_roles`. Es el único jefe de mantenimiento activo. Lo hago **solo si me lo confirmas**.
- [ ] **USR-2** Cuando exista la persona definitiva: asignarle `responsable_farmacia` como rol principal y
  quitar el extra al jefe de mantenimiento.
- [ ] **USR-3** La cuenta demo de Apple Review no se toca.

### Fase C: retirada (cuando la fase B esté publicada en web y móvil)

- [ ] **BD-6** Quitar `jefe_mantenimiento` de las funciones 🟢, de la RLS 🟢 y del aviso de reposición.
  - Se prueba con ROLLBACK y una matriz rol × operación: el jefe de mantenimiento recibe 42501 en servir; el
    responsable de farmacia puede servir.

### Cierre

- [ ] `flutter analyze` → 0 issues en core, móvil y web (pediré autorización).
- [ ] Actualizar `docs/plans/material_caducidades_fase2.md` y `perfiles_jefaturas_y_multirol.md` (referencias
  de rol).
- [ ] **Proponer** commits (no los ejecuto):
  - `feat(roles): rol responsable_farmacia`
  - `feat(its): módulo ITS`
  - `refactor(mobile): almacén al modo farmacia`

## 7. Riesgos

| Riesgo | Mitigación |
|--------|------------|
| Retirar al jefe de mantenimiento antes de publicar las apps le rompe el almacén | Fases A → B → C. La C solo se hace con tu OK |
| El bloqueo por ITS impide la generación nocturna de traslados | Excepción para el contexto `postgres` + alerta (BD-ITS-5) |
| Todos los vehículos sin ITS el día 1 | D8: `sin_its` no bloquea |
| Duplicidad con la homologación sanitaria | §2.1: confirmar si son lo mismo |
| Ficheros del móvil que pasen de 400 líneas al moverlos | Se dividen al mover; ninguno pasa de 400 hoy |

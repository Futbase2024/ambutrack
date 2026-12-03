# Auditoría EmerTrack — diciembre 2026

> Inicio: 02/12/2026 · Rama: `features/taller_vehiculos` · Supabase: `ycmopmnrhrpnnzkvnihr`
>
> Documento vivo: cada punto se marca al cerrarse y se anota en el **Registro de cambios** (al final)
> con fecha, migración/commit y cómo se verificó.

Leyenda: `[x]` hecho · `[ ]` pendiente · `[~]` en curso o parcial · `[?]` pendiente de decisión

---

## Resumen del estado

| Bloque | Progreso |
|---|---|
| 1. Seguridad Supabase | 🟢 11/12 (1.7 en curso: falta prueba real, publicar y fase 2) |
| 2. Rendimiento BD | ✅ 6/6 |
| 3. Web: funcionalidad pendiente | 🟡 4/10 (Taller completo: 3.1–3.4) |
| 4. Móvil y escritorio | ⚪ 0/7 |
| 5. Deuda técnica | ⚪ 0/9 |

---

## 1. Seguridad Supabase (prioridad máxima)

- [x] **1.1** Funciones abiertas a `anon` creadas después de la 033 (11 funciones, entre ellas el trigger
  `fn_notificar_cambio_estado_averia` y `aplicar_fechas_excepcion_servicio`) → cerradas. *(064)*
- [x] **1.2** Causa raíz: `ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ... FROM PUBLIC` (033) no tiene
  efecto, porque a nivel de esquema solo se pueden añadir privilegios. Sustituido por el default global de
  `postgres`. Las funciones nuevas ya no nacen abiertas a `anon`. *(064)*
- [x] **1.3** Funciones de trigger ejecutables por RPC por `authenticated` (9) → cerradas. *(064)*
- [x] **1.4** Funciones que reciben `p_usuario_id` y permitían leer o modificar datos **de otro usuario**:
  `marcar_alerta_vista`, `guardar_umbrales_usuario`, `resetear_umbrales_usuario`, `resetear_vistas_usuario`,
  `obtener_umbrales_usuario`, `alerta_fue_vista_hoy`, `obtener_alertas_activas`, `obtener_alertas_criticas`
  (y `obtener_resumen_alertas`, que delega) → nueva guardia `fn_exigir_mismo_usuario()` (error 42501). *(064)*
- [x] **1.5** Funciones internas o heredadas sin uso desde las apps, retiradas de `authenticated`:
  `crear_notificacion` (permitía enviar notificaciones con texto libre a cualquiera), `notificar_jefes_personal_*`,
  `check_user_permission`, `get_user_modules`, `get_user_permissions_summary`. *(064)*
- [x] **1.6** Test de regresión `apps/web/supabase/tests/rls_por_rol.sql` ampliado: cualquier función (triggers
  incluidos) abierta a `anon`, triggers por RPC, default privileges y 7 casos de funciones por usuario.
- [~] **1.7** Login por DNI en servidor (opción A, elegida por el usuario). `get_email_by_dni` permitía
  averiguar sin sesión el email de un DNI.
  - [x] Tabla `login_intentos` (DNI en SHA-256, solo service_role). *(066)*
  - [x] Edge Function `login-dni` desplegada, sin verificación de JWT. Hace estas cosas:
    - Respuesta única `invalid_credentials` para DNI inexistente y para clave incorrecta.
    - Tiempo mínimo de 900 ms en los fallos.
    - Límite de 5 fallos por DNI y 30 por IP cada 15 minutos.
  - [x] Clientes adaptados:
    - Web y escritorio: `AuthService.signInWithDniAndPassword`.
    - Móvil: `AuthDataSource.signInWithDni` sustituye a `getEmailByDni`.
  - [x] `flutter analyze` (03/12): web y móvil sin ningún aviso. En el paquete compartido, 0 avisos en los archivos
    de login (los 36 que tiene son anteriores, ver 5.10). El escritorio no llega a analizarse porque no resuelve
    dependencias (ver 4.6).
  - [ ] Prueba real de login por DNI en web y móvil.
  - [ ] Publicar web, móvil y escritorio con el nuevo login.
  - [ ] **Fase 2**, cuando todos los móviles estén actualizados: `REVOKE EXECUTE ON get_email_by_dni FROM anon`
    y borrar la función. Hasta entonces las versiones antiguas del móvil la siguen usando.
  - Nota: si muchos usuarios entran a la vez (cambio de turno), el límite de inicios de sesión de Supabase Auth
    por IP afecta a la IP de la función. Si aparecen errores 429 en el login, subirlo en Authentication → Rate Limits.
- [x] **1.8** Leaked Password Protection activada en Auth (la activó el usuario en el panel el 02/12/2026).
- [x] **1.9** Tablas `backup_traslados_20261118` (1062 filas), `backup_traslados_eventos_20261118` (486) y
  `backup_historial_estados_traslado_20261118` (488) borradas, con confirmación del usuario. *(065)*
- [x] **1.10** `crear_notificacion_gestores_flota` / `_jefes_personal`: el `tipo` ya está limitado por el CHECK
  `tnotificaciones_tipo_check` (24 tipos), y los destinatarios los decide la función, no quien llama. Se acepta el
  riesgo residual: un usuario con sesión podría mandar un aviso con texto libre a los gestores, que es justo el uso
  previsto (averías, trámites). La sobrecarga de 6 parámetros de `gestores_flota`, que hacía ambigua cualquier
  llamada con 6 argumentos, se ha borrado. *(073)*
- [x] **1.11** Política INSERT `WITH CHECK (true)` de `tnotificaciones` eliminada. Ninguna app insertaba
  directamente: todos los avisos salen de 4 RPC y 6 triggers `SECURITY DEFINER` (propietario `postgres`, que salta
  RLS) o de `enviar-push` (service_role). Verificado: las RPC siguen creando avisos y el INSERT directo se rechaza.
  El test ya no tiene la excepción para `tnotificaciones`. *(073)*
  - Nota: `NotificacionesDataSource.create()` ya no funciona para usuarios con sesión. No lo llama nadie; se puede
    retirar del contrato en una limpieza.
- [x] **1.12** **Falsa alarma.** `formacion_personal.personal_id` tiene clave foránea a `usuarios`, no a `tpersonal`.
  La formación se registra a propósito contra el id de usuario (formulario y pestaña de la ficha lo hacen así), así que
  comparar con `auth.uid()` es correcto.

**Revisadas y correctas** (siguen en el aviso del linter `authenticated_security_definer_function_executable`
de forma intencionada): comprobaciones de rol que usan las políticas RLS (`is_admin`, `fn_rol_en`, `fn_rol_actual`,
`fn_puede_*`, `tiene_permiso`…), funciones "mi_*" basadas en `auth.uid()`, `registrar_movimiento_stock` (ignora
`p_usuario_id` y usa `auth.uid()`), `eliminar_todas_notificaciones_usuario` (ya validaba `auth.uid()`),
`rpc_aplicar_plantilla_equipamiento` (comprueba rol).

## 2. Rendimiento de base de datos

- [x] **2.1** 63 políticas RLS con `auth.uid()` evaluado por fila → `(select auth.uid())`. Linter: 63 → 0. *(067)*
- [x] **2.2** Políticas permisivas solapadas: 11 tablas fusionadas en una política por acción, y `registros_horarios`.
  Linter: 55 → 0. *(071, 072)*
- [x] **2.3** `servicios_old` borrada: 0 filas, sin actividad ni dependencias. *(070)*
- [x] **2.4** Claves foráneas sin índice: 39 índices creados. Las 20 de auditoría (`created_by`/`updated_by`) se dejan
  sin índice a propósito. Linter: 59 → 20, todas de auditoría. *(069)*
- [x] **2.5** Índices duplicados: 26 borrados. El linter contaba 9 porque no incluye los que duplican una restricción
  UNIQUE. Linter: 9 → 0. *(068)*
- [x] **2.6** Índices sin uso (278): **revisado, no se borra ninguno.** Con el volumen actual (7 usuarios, tablas
  pequeñas) el planificador prefiere leer las tablas enteras, así que no usar un índice no significa que sobre.
  Reevaluar cuando haya varios meses de uso real y tablas con decenas de miles de filas.

## 3. Web: funcionalidad pendiente

- [x] **3.1** Taller: vista **Tablero** (Kanban) en Órdenes de Reparación.
  - Una columna por estado, ordenadas por prioridad y antigüedad.
  - Arrastrar una tarjeta cambia el estado solo si la transición está permitida; cerrar sigue pidiendo confirmación.
  - Las anuladas no tienen columna y las cerradas se limitan a los últimos 30 días.
  - Tests: `test/features/taller/orden_kanban_board_test.dart` (5). *(commit f44d536)*
- [x] **3.2** Taller: alertas de mantenimiento persistentes. El usuario pidió la opción más completa. *(077, commit f408009)*
  - **Datos:** tabla `talertas_mantenimiento` con estado (pendiente, vista, pospuesta, resuelta), nota, quién la
    gestionó e histórico. Solo se lee; se escribe a través de funciones con control de rol.
  - **Cálculo:** lo hace la BD, con las mismas reglas que la antigua calculadora de la web, a diario por cron
    (05:00 UTC) y al abrir la pantalla.
  - **Reapertura:** una alerta vuelve a pendiente si reaparece, si vence la posposición o si empeora.
  - **Resolución automática:** cuando desaparece la causa.
  - **Avisos:** un push resumen a los gestores (admin y jefe de mantenimiento) con las nuevas o empeoradas.
  - **Web:** filtro y columna de estado, acciones *Marcar vista*, *Posponer*, *Reactivar* y *Nota*, histórico de
    90 días. Se ha eliminado la calculadora en cliente.
- [x] **3.3** Taller: **historial unificado** en una sola rejilla, como eligió el usuario. *(commit f408009)*
  - Reparaciones terminadas, mantenimientos realizados e ITV, con columna Tipo.
  - Filtros por tipo, estado, vehículo, taller y fecha de salida, y una ficha específica para cada tipo.
  - Los mantenimientos que ya tienen orden de reparación no se duplican.
- [x] **3.4** Taller: integración con mantenimiento, ITV y averías. *(074, 075, 076)*
  - `fecha_fin_garantia` se calcula en la BD (finalización + meses de garantía).
  - Al finalizar o cerrar una orden, la avería de origen recibe el coste total, el taller y los trabajos, sin
    cambiar de estado. El informe de costes ya no la cuenta dos veces.
  - El mantenimiento de origen queda enlazado con el nº de orden y el taller.
  - `taller_id` (FK a `ttalleres`) en mantenimientos, ITV y averías: lo resuelve un trigger a partir del nombre,
    y renombrar un taller propaga el nombre. Las apps no han cambiado.
  - Verificado con usuarios reales (técnico y jefe de mantenimiento) en transacción.
  - El modelo Dart todavía no expone `taller_id`. Habrá que añadirlo cuando se quiera filtrar por taller en la app;
    el modelo de averías usa `build_runner`.
- [ ] **3.5** Tráfico (5 rutas) y Otros (3 rutas) son páginas de relleno: implementar u ocultar del menú.
- [ ] **3.6** Informe de satisfacción del paciente (sin tablas y con botones deshabilitados).
- [ ] **3.7** Configuración general editable (no existe tabla de configuración).
- [ ] **3.8** Matriz de permisos editable y `CrudPermissions` en el resto de módulos.
- [ ] **3.9** Asistente de servicios: permitir editar las modalidades días alternos y semanas alternas.
- [ ] **3.10** Fallos pequeños: el refresco de tráfico diario no recarga; rutas de técnicos carga a todo el
  personal; la generación automática del cuadrante ignora las preferencias del personal.

## 4. Móvil y escritorio

- [ ] **4.1** Al tocar una notificación de vacaciones o ausencias, abrir `/tramites/...` (hoy muestra "gestiónalo en la web").
- [ ] **4.2** Cola offline también para fichajes, checklist e incidencias.
- [ ] **4.3** Push: comprobar el envío real de punta a punta (Edge Function `enviar-push` + FCM/APNs).
- [ ] **4.4** Sentry: pasar `SENTRY_DSN` en los scripts de compilación.
- [ ] **4.5** Quitar el código que no se usa (caducidades duplicada, ruta `/vehiculo/checklist`).
- [ ] **4.6** Escritorio: decidir si se continúa o se aparca. Borrar los 8 archivos `.backup`.
  **Además no compila:** `apps/desktop` pide `freezed_annotation ^2.4.4` y `ambutrack_core_datasource` usa `^3.1.0`,
  así que `pub get` falla. No tiene `.fvmrc` (web y móvil usan Flutter 3.47.8).
- [ ] **4.7** Tests móvil: checklist, caducidades, trámites, registro horario.

## 5. Deuda técnica

- [ ] **5.1** 40 archivos de más de 400 líneas (prioridad: `servicio_form_wizard_dialog.dart` 1780, `app_router.dart` 1171).
- [ ] **5.2** 176 métodos `_build...` que devuelven widgets → extraer a clases.
- [ ] **5.3** 35 SnackBar y 4 AlertDialog → `CrudOperationHandler` o diálogos profesionales.
- [ ] **5.4** Internacionalización: solo 1 archivo usa `context.tr()` y hay unos 280 textos fijos en el código.
- [ ] **5.5** Tests: unos 171 casos en web, 47 en móvil; los datasources de Supabase casi no tienen tests.
- [ ] **5.6** Borrar la rama `feature/tramites_mobile` (ya fusionada).
- [ ] **5.7** Borrar `packages/ambutrack_core` (solo queda `DEPRECATION.md`) y el código Firebase antiguo de `users`.
- [ ] **5.8** Actualizar los planes de `docs/plans/` que figuran como pendientes pero ya están hechos.
- [ ] **5.9** Fusionar `features/taller_vehiculos` a `main` (92 commits por delante).
- [ ] **5.10** `ambutrack_core_datasource`: `flutter analyze` da 36 avisos anteriores (14 warnings): `@override` sin
  método padre en `supabase_usuarios_datasource.dart`, `??` inútiles (`dead_null_aware_expression`) en `traslado_entity`
  y en `usuario_supabase_model`, `print()` en `supabase_registro_horario_datasource.dart` y comentarios con `<>`.

---

## Registro de cambios

### 03/12/2026 — Alertas persistentes (077) e historial unificado (commit f408009)

**Base de datos (077, aplicada en producción):**
- **Carga inicial:** 147 alertas (5 críticas), sin enviar avisos; quedan marcadas como ya avisadas.
- **Cron:** `alertas-mantenimiento-diarias` programado a las `0 5 * * *`.

**Verificación en transacción con usuarios reales:**

| Caso | Resultado |
|---|---|
| Segundo cálculo seguido | 0 nuevas, 0 cambios (idempotente) ✅ |
| Conductor: ver o gestionar alertas | ve 0; gestionar → rechazado ✅ |
| Jefe: marcar vista, posponer con nota, posponer a fecha pasada | OK, OK, rechazado ✅ |
| UPDATE directo a la tabla como jefe | 0 filas (solo se escribe vía funciones) ✅ |
| ITV que vence | alerta crítica nueva y 1 aviso a cada gestor (4) ✅ |
| Fecha renovada | la alerta pasa a resuelta, con `resuelta_at` ✅ |
| Recálculo como jefe (lo que hace la web) | correcto; ve las 147 alertas ✅ |

**Web:**
- `build_runner`, autorizado por el usuario: solo cambia `locator.config.dart`.
- `flutter analyze`: sin avisos.
- **180 tests web correctos**, 7 de ellos nuevos (historial y alertas), y 2 tests nuevos en el paquete
  compartido (lectura del modelo).

### 03/12/2026 — Taller: tablero, garantía, sincronización y `taller_id` (074–076, commits f44d536 y 655c4c4)

| Pieza | Verificación |
|---|---|
| Tablero Kanban (web) | `flutter analyze` sin avisos; 5 tests nuevos correctos |
| 074 garantía y sincronización | Transacción: el mantenimiento se enlaza al crear la orden; la avería no recibe coste mientras la orden está abierta, recibe 150 € al finalizar y 180 € al subir el coste; la garantía vence el 01/06/2027; el estado de la avería no cambia |
| 075 `taller_id` | Relleno 3/3 + 2/2; un cambio de taller en mayúsculas resuelve bien; un nombre fuera del catálogo queda en NULL; renombrar propaga el nombre y conserva el id |
| 076 fix | Detectado en revisión: como invoker, guardar desde la app habría fallado. Repetido con usuarios reales (técnico reporta avería; jefe edita mantenimiento, renombra taller y lleva una orden de abierta a finalizada): todo correcto |

### 03/12/2026 — Migración `073_notificaciones_sin_insercion_libre` (aplicada en producción)

**Cambios:** puntos 1.10 y 1.11; revisión de 1.12 (falsa alarma).

**Verificación** (en transacción con ROLLBACK, como un usuario técnico real):
- `crear_notificacion_jefes_personal` y `crear_notificacion_gestores_flota`, con 6 y con 7 argumentos: crean
  los avisos (8 en la prueba) ✅
- INSERT directo en `tnotificaciones` para otro usuario: rechazado ✅
- Controles del test `escritura_abierta` = 0 y casos nuevos `notificacion:insert_directo` y
  `notificacion:rpc_gestores_flota`: correctos ✅

**Commit anterior:** `67f05a1` (bloques 1 y 2, migraciones 064–072).

### 03/12/2026 — Bloque 2: rendimiento de la base de datos (migraciones 067–072, aplicadas en producción)

| Migración | Qué hace |
|---|---|
| `067_rls_auth_uid_initplan` | Reescribe 63 políticas: `auth.uid()` → `(select auth.uid())`. Ensayada en transacción: solo cambia eso. |
| `068_drop_indices_duplicados` | Borra 26 índices idénticos a otro. Se conserva el de la restricción UNIQUE o el más usado. |
| `069_indices_claves_foraneas` | Crea 39 índices en claves foráneas (no los de `created_by`/`updated_by`). |
| `070_drop_servicios_old` | Borra la tabla heredada `servicios_old` (vacía, sin uso). |
| `071_rls_fusionar_politicas_permisivas` | Fusiona en una política por acción las de 11 tablas y quita una INSERT redundante de `tnotificaciones`. |
| `072_rls_registros_horarios_insert` | Fusiona las 2 políticas INSERT de fichajes. |

**Verificación:**
- **071, antes y después:** para los 7 usuarios reales en las 11 tablas, mismas filas visibles y actualizables
  (0 diferencias).
- **072:** el técnico ficha para sí mismo (OK), no para otro (rechazado), y el admin crea fichajes manuales (OK).
- **Suite completa `rls_por_rol.sql`:** 58 casos OK, 0 fallos y ningún rol omitido (ejecutada antes de añadir los
  controles 7 y 8).
- **Controles 7 y 8 añadidos al test** (`auth.uid()` sin envolver y políticas solapadas): ambos a 0.

**Linter de rendimiento**, antes → después:

| Aviso | Antes | Después |
|---|---|---|
| `auth_rls_initplan` | 63 | 0 |
| `multiple_permissive_policies` | 55 | 0 |
| `duplicate_index` | 9 | 0 |
| `unindexed_foreign_keys` | 59 | 20 (solo auditoría, intencionado) |
| `unused_index` | 264 | 278 (los índices nuevos aún no se han usado; ver 2.6) |

**Hallazgos nuevos** (no corregidos, porque cambiarían el comportamiento): 1.11 (inserción libre de notificaciones)
y 1.12 (posible fallo de visibilidad en `formacion_personal`).

**`flutter analyze`:** web y móvil, 0 avisos. Paquete: 0 avisos en los archivos tocados. El escritorio no resuelve
dependencias (4.6).

### 02/12/2026 — Login por DNI en servidor (punto 1.7, fase 1)

**Base de datos:** migración `066_login_intentos` aplicada.

**Edge Function:** `login-dni` v1 desplegada (`apps/web/supabase/functions/login-dni/index.ts`).

**Código** (sin commit):
- `apps/web/lib/core/services/auth_service.dart` y `apps/desktop/lib/core/services/auth_service.dart`: llaman a
  `login-dni` y activan la sesión con `setSession(refresh_token)`.
- `auth_bloc.dart` de web y escritorio: mensaje para `too_many_attempts`; se quita `dni_not_found`, que revelaba
  si un DNI existía.
- `packages/ambutrack_core_datasource`: `AuthDataSource.getEmailByDni` sustituido por `signInWithDni`.
- `apps/mobile`: el repositorio y `AuthBloc` usan `signInWithDni`.

**Verificación de la función** (curl contra producción):

| Caso | Resultado |
|---|---|
| DNI inexistente | 401 `invalid_credentials`, unos 1,0 s ✅ |
| DNI con formato no válido (`%%`) | 401 `invalid_credentials`, unos 1,0 s; no se registra intento ✅ |
| Cuerpo que no es JSON | 400 `invalid_request` ✅ |
| 6.º intento fallido con el mismo DNI | 429 `too_many_attempts` ✅ |
| CORS (OPTIONS) | 200 ✅ |
| Hash SHA-256 de la función igual al de `sha256()` de Postgres | ✅ (filas de prueba borradas) |

**Pendiente:** `flutter analyze`, prueba de login correcto con un usuario real y publicación de las apps.

### 02/12/2026 — Leaked Password Protection (punto 1.8)

El usuario la activó en el panel de Supabase Auth.

### 02/12/2026 — Migración `065_drop_backups_20261118` (aplicada en producción)

**Archivo:** `apps/web/supabase/migrations/065_drop_backups_20261118.sql`

**Cambios:** punto 1.9. Antes de borrar se comprobó que no había vistas ni claves foráneas que dependieran de
las tablas. Después del borrado quedan 0 tablas `backup_*` en `public`. Así desaparecen también 3 avisos
`rls_enabled_no_policy` y 3 avisos `no_primary_key` del linter.

### 02/12/2026 — Migración `064_seguridad_funciones_por_usuario` (aplicada en producción)

**Archivo:** `apps/web/supabase/migrations/064_seguridad_funciones_por_usuario.sql`

**Cambios:** puntos 1.1 a 1.5.

**Verificación** (en transacción con ROLLBACK, simulando usuarios reales con JWT):

| Caso | Resultado |
|---|---|
| Función nueva creada por `postgres` → ¿ejecutable por anon? | `false` ✅ |
| Función nueva → ¿ejecutable por authenticated? | `true` ✅ |
| Funciones ejecutables por anon | solo `get_email_by_dni` ✅ |
| Triggers ejecutables por authenticated | ninguno ✅ |
| Alertas activas o críticas propias | 199 / 6, funcionan ✅ |
| Marcar alerta propia como vista | OK ✅ |
| Marcar alerta de otro / resetear vistas de otro | bloqueado (42501) ✅ |
| Guardar o leer umbrales de otro | bloqueado ✅ |
| `crear_notificacion` directa | bloqueado ✅ |
| `obtener_resumen_alertas()` sin parámetros (lo usa la web) | OK ✅ |

**Linter de seguridad de Supabase**, antes → después:
- `anon_security_definer_function_executable`: 2 → 1 (queda `get_email_by_dni`, punto 1.7).
- `authenticated_security_definer_function_executable`: 55 → 47 (las que quedan están revisadas e intencionadas).

**Impacto en las apps:** ninguno esperado. Las apps siempre pasan el id del usuario autenticado o `null`.
Prueba manual recomendada: en la web, abrir el diálogo de caducidades y marcar una alerta como vista.

**Test:** `apps/web/supabase/tests/rls_por_rol.sql` ampliado (punto 1.6). Los bloques estructurales y por usuario
se han ejecutado y pasan. Ejecutar la suite completa:
`psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f apps/web/supabase/tests/rls_por_rol.sql`

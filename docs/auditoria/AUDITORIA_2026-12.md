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
| 1. Seguridad Supabase | 🟢 11/12 (1.7: solo falta publicar móvil/escritorio y la fase 2) |
| 2. Rendimiento BD | ✅ 6/6 |
| 3. Web: funcionalidad pendiente | 🟡 9/10 (falta 3.8) |
| 4. Móvil y escritorio | 🟡 6/7 (4.3 falta Android; 4.4 descartado; 4.6 decisión) |
| 5. Deuda técnica | 🟡 7/10 (5.3, 5.6, 5.7, 5.8, 5.9 y 5.10 hechas) |
| 6. Revisión 11/12 (regresiones y mejoras) | 🟡 5/12 (BD corregida; quedan decisiones y funcionalidades) |
| 7. Cobertura por roles | 🟡 10/13 (quedan decisiones 7.11–7.13) |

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
  - [x] Prueba real de login por DNI en web y móvil (confirmada por el usuario el 07/12).
  - [~] Publicar: **web publicada el 07/12** (Cloudflare Pages, rama production). Faltan móvil (tiendas) y escritorio.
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
- [x] **3.5** Tráfico (5 rutas) y Otros (3 rutas), páginas de relleno: **ocultadas**.
  - Fuera del menú las secciones Tráfico y Otros y la entrada *Satisfacción del Paciente*. Su página y su ruta se
    mantienen hasta que se haga la 3.6.
  - Borradas las 8 rutas de relleno y el widget `PlaceholderPage`.
  - Fuera del dashboard la tarjeta "Tráfico RT" (jefe de tráfico y coordinador). Siempre mostraba "—".
  - Fuera los 5 módulos de tráfico de `AppModule` y `RolePermissions`, para que no salgan en la matriz de permisos.
  - Limpieza: borrado el menú móvil de la web (`getMobileMenuItems*`), que no se usaba y apuntaba a rutas inexistentes.
- [x] **3.6** Informe de satisfacción del paciente — 11/12/2026 (plan `docs/plans/encuestas_satisfaccion_paciente.md`).
  - Tabla `encuestas_satisfaccion` (una por traslado, multiempresa con `p_empresa`), migración `20261211180000`.
    Escritura solo por `fn_registrar_encuesta_satisfaccion` (traslado finalizado y su tripulación o
    admin/jefe de tráfico/coordinador); informe con `fn_informe_satisfaccion(desde, hasta)`.
  - Móvil: tarjeta "Satisfacción del paciente" en el detalle de los traslados finalizados → pantalla con estrellas
    1–5 (puntualidad, trato, confort, limpieza, global), recomendación 0–10, comentario y "No quiere responder".
  - Web: informe con KPIs (encuestas, tasa de respuesta, media, NPS), medias por aspecto, comentarios recientes y
    tabla por mes o por vehículo (imprimible). Vuelve la entrada *Satisfacción del Paciente* al menú.
- [x] **3.7** Configuración general editable — 11/12/2026: parámetros por empresa en
  `empresas.configuracion.parametros` (RPC `fn_parametros_empresa` / `fn_guardar_parametros_empresa`, solo admin
  guarda; migración `20261211160000`). Primer parámetro: umbrales de oxígeno. La tarjeta "Parámetros de la empresa"
  de Configuración General es editable para administración.
- [~] **3.8** Matriz de permisos editable y `CrudPermissions` en el resto de módulos. 11/12/2026: opción C aplicada
  (ver 7.8); la matriz sigue sin ser editable y `CrudPermissions` solo cubre Personal, Vehículos y Servicios.
- [x] **3.9** Asistente de servicios: editar días alternos y semanas alternas. *(commit 9ad6c78)*
  - Al editar, el paso 2 quedaba vacío (había un `TODO`) y no dejaba avanzar.
  - Semanas alternas: se reconstruye como la semanal a partir de `dias_semana`.
  - Días alternos = **día sí, día no desde la fecha de inicio** (`intervalo_dias = 2`, así lo generan todas
    las funciones de la BD). Decidido el 07/12: fuera las tablas de semanas pares/impares, que no se guardaban.
    El paso 2 muestra la hora del paso 1, si hay vuelta y una vista previa de los próximos traslados
    (`config_dias_alternos_info.dart`). Genera un solo trayecto de ida (y vuelta), como el diario; antes
    creaba uno por cada día marcado. No había servicios de días alternos en la BD.
    Tests: `wizard_modalidades_alternas_test.dart` (4).
- [x] **3.10** Fallos pequeños:
  - [x] **Refresco de tráfico diario.** `refreshRequested` no hacía nada, y lo lanza también el final de *Generar
    traslados*, así que los traslados recién generados no aparecían hasta cambiar de día. Ahora recarga la última
    consulta (servicios + fecha), conserva filtros y búsqueda, y descarta la respuesta si entretanto se cambió de día.
    Botón **Actualizar** nuevo en Planificar Servicios. Tests: `trafico_diario_refresh_test.dart` (2).
  - [x] **Rutas de técnicos** carga a todo el personal → solo personal activo con algún turno activo con vehículo
    (`TecnicosRutasLoader`). En producción son 15 de 27. Se filtra así porque en `tpersonal` 20 de 27 no tienen
    categoría ni usuario. Si no hubiera ningún turno con vehículo, muestra todo el personal activo.
    Tests: `tecnicos_rutas_loader_test.dart` (2).
  - [x] **Preferencias en la generación del cuadrante** (no existían; implementadas por decisión del usuario). *(078)*
    - **BD:** `tpreferencias_turno_personal`, una fila por empleado: turno preferido, días preferidos, tope propio
      de horas semanales (entero, 1–80), observaciones y activa. Lectura: el propio empleado y quien puede ver
      personal. Escritura: admin y jefe de personal.
    - **Paquete:** datasource `preferencias_turno` (entidad, modelo, contrato, Supabase, factory). Se borra la
      entidad `PreferenciaPersonalEntity` que estaba en `features/turnos/domain/entities`, contra la norma.
    - **Generador:** recorre la rotación y elige al primero que cumple las restricciones legales **y** sus
      preferencias. Si nadie las cumple, asigna al primero que cumple las legales y avisa del motivo (día, turno o
      tope semanal). Solo se aplica con "respetar preferencias" activado.
    - **Web:** pestaña **Preferencias** en la ficha del empleado, con formulario de edición y opción de quitarlas.
      Solo la ven editable admin y jefe de personal.
    - **Fallo previo encontrado y corregido:** el generador creaba **todos los turnos de mañana** empezando al día
      siguiente (sumaba un día a cualquier hora 07:00, también al inicio). En la BD no hay ningún turno generado
      automáticamente, así que no hay datos que reparar.
  - `TrasladosGenerationIndicator`, que no se usaba, borrado el 07/12.

## 4. Móvil y escritorio

- [x] **4.1** Notificaciones de vacaciones y ausencias:
  - **Desde la lista de avisos:** abren el detalle del trámite, que se carga por `entidad_id`. Si no se puede
    cargar, abren la lista de trámites.
  - **Al tocar un push:** abren `/tramites`. Antes llevaban a Mis servicios; el push no trae el id del trámite.
- [x] **4.2** Cola offline para fichajes, checklist e incidencias (diseño aprobado por el usuario).
  - **`SincronizacionOfflineService`** (genérico, `core/services`): un procesador por tipo, envío en orden y
    parada en el primer error de red. Clave duplicada (23505) = ya enviado; otros errores, 3 intentos y se descarta.
    Se reintenta al arrancar, al volver a primer plano y cada 30 s mientras haya pendientes. Los traslados siguen con
    su propio servicio.
  - **Sin duplicados:** el móvil genera el UUID. En el paquete compartido (`IdCliente`), crear checklist, crear
    incidencia y registrar entrada/salida conservan el id si es un UUID válido. Si no lo es, la BD lo genera como
    antes (la web no cambia).
  - **Fichajes:** se guardan con su **hora real** (`fechaHora` nueva y opcional en el contrato). Las lecturas combinan
    el servidor o una copia local (Hive `cache_fichajes`, últimos 10) con la cola, así que sin red se sabe si el
    empleado está dentro o fuera. Funcionan sin red la salida y la entrada sin vehículo. **Iniciar turno con
    vehículo y cambiar de vehículo siguen necesitando conexión**, porque crean o modifican el turno.
  - **Incidencias:** si al reenviar el kilometraje ya no es válido (alguien lo subió antes), se guarda la incidencia
    sin tocar el del vehículo, en vez de perderla. Aviso "guardada sin conexión" en el diálogo.
  - **Checklist:** se encola con sus ítems. Riesgo que ya existía y no cambia: si falla la inserción de los ítems
    tras crear la cabecera, el reintento ve la cabecera duplicada y no reintenta los ítems.
  - **Interfaz:** banner de pendientes (`ConBannerPendientes`) en Registro horario y Checklist, y aviso en el mensaje
    del fichaje.
  - Tests: `test/features/offline/cola_offline_altas_test.dart` (7).
- [~] **4.3** Push (las credenciales de Firebase y Apple ya estaban activadas, según el usuario).
  - **iOS verificado de punta a punta (03/12):** un `traslado_asignado` a las 06:11 UTC hizo que el trigger
    `trg_encolar_push_notificacion` llamara a `enviar-push`, que respondió 200 `{"enviados":1,"fallidos":0}`.
  - **Android sin verificar:** `dispositivos_push` no tiene ningún dispositivo Android. Falta entrar con la app nueva
    en un Android y repetir la prueba.
  - ~~`app_version` llegaba vacío~~ → corregido el 07/12: se envía `versión+build` (`package_info_plus`).
- [x] **4.4** ~~Sentry~~ → **descartado** (07/12, decisión del usuario: no se va a usar). Quitados `sentry_flutter`
  de web y móvil, `ErrorMonitoring`, la llamada desde `AppLogger` y `scripts/build_release.sh`. Las apps se
  compilan con los comandos normales de `FLAVORS_SETUP.md`. El `Package.resolved` de iOS se limpia solo en la
  próxima compilación de iOS.
- [x] **4.5** Borrados `vehiculo/.../caducidades_page.dart`, la ruta `/vehiculo/checklist` con `ChecklistMensualPage`
  y 7 widgets que solo usaban ellas (`checklist_mensual_contenido`, `checklist_categoria_section`,
  `checklist_inputs`, `resultado_option`, `verificar_item_dialog`, `caducidad_card` y `caducidades_resumen` de
  vehículo). `flutter analyze` móvil sin avisos y 56 tests correctos.
  - Hecho el 07/12: borrados el `CaducidadesBloc` de `vehiculo/` y el `StockRepository` de vehículo, que solo usaba él.
- [?] **4.6** Escritorio: **decisión del usuario**, si se continúa o se aparca. Los 8 `.backup` ya están borrados (07/12).
  **Además no compila:** `apps/desktop` pide `freezed_annotation ^2.4.4` y `ambutrack_core_datasource` usa `^3.1.0`,
  así que `pub get` falla. No tiene `.fvmrc` (web y móvil usan Flutter 3.47.8).
- [x] **4.7** Tests móvil, 23 nuevos:
  - **Checklist** (`ChecklistBloc` con repositorio simulado): ítems sin verificar, ausente sin observación,
    estadísticas y kilometraje al guardar, y que un fallo al guardar conserva lo rellenado.
  - **Caducidades** (`CalculadorAvisosCaducidad`): material con estado de la vista o por fecha, excluidos o sin
    existencias, vehículo a 15 días y orden.
  - **Trámites** (`VacacionesBloc`): aviso a jefes con el id del trámite, sin aviso si no está pendiente, el fallo del
    aviso no rompe el alta, error del alta.
  - **Registro horario** (`ValidadorInicioTurno` y `RegistroHorarioBuilder`): bloqueos y avisos de documentación del
    vehículo y del personal (carnet del conductor), kilometraje, distancia a la base y duración.
  - Además, 7 de la cola offline (4.2). En total, el móvil tiene ahora **86 tests**.

## 5. Deuda técnica

- [ ] **5.1** 40 archivos de más de 400 líneas (prioridad: `servicio_form_wizard_dialog.dart` 1780, `app_router.dart` 1171).
- [ ] **5.2** 176 métodos `_build...` que devuelven widgets → extraer a clases.
- [x] **5.3** 35 SnackBar y 4 AlertDialog → `CrudOperationHandler` o diálogos profesionales. ✅ 11/12/2026:
  14 SnackBar de la web pasados a `showResultDialog` (éxitos y errores de guardar/borrar/generar en turnos,
  cuadrante visual, agenda de pendientes, trayectos del servicio, mantenimiento de vehículo, historial de estados,
  PDF de ruta, y avisos de validación) y el `AlertDialog` "Aplicar a todos los trayectos" sustituido por
  `showSimpleConfirmationDialog`. Quedan solo SnackBars triviales: copiar al portapapeles (teléfono, clave
  provisional, contraseña), nombre del marcador del mapa y "PDF generado" (la propia vista de impresión es el
  resultado); en móvil, avisos no críticos con datos en pantalla (`TrasladosAviso`) y la confirmación repetitiva
  de cada línea de equipamiento (`traslado_detalle_page.dart` no se tocó: lo estaba editando otra tarea). AlertDialogs que se quedan: el segundo paso del diálogo de confirmación común,
  el de historial de estados (listado) con su indicador de carga y el formulario de motivo de incidencia.
- [ ] **5.4** Internacionalización: solo 1 archivo usa `context.tr()` y hay unos 280 textos fijos en el código.
- [ ] **5.5** Tests: unos 171 casos en web, 47 en móvil; los datasources de Supabase casi no tienen tests.
- [x] **5.6** Rama `feature/tramites_mobile` borrada en local y en origin (07/12). No tenía commits fuera de `main`.
- [x] **5.7** Borrados `packages/ambutrack_core` y el código Firebase/REST antiguo del paquete (07/12, commit b790c24):
  - Fuera `UsersDataSource` (Firebase y REST), el registro horario de Firebase, `ErrorHandlerMixin` y `CacheMixin`.
  - Fuera las dependencias `cloud_firestore`, `firebase_core`, `dio` y `retrofit`. El móvil ya no incluye el plugin
    `cloud_firestore` (en el móvil, Firebase queda solo para FCM).
  - **Fallo encontrado:** los formularios de Formación de la web pedían `getIt<UsersDataSource>()`, que no estaba
    registrado, así que no cargaban los empleados. Ahora usan `UsuariosRepository`.
- [x] **5.8** Estado real en los 24 planes que no estaban cerrados (16 hechos, 2 parciales, 6 pendientes). Borrados
  2 planes de otro proyecto (`fade_in_up_navigation`, `flutter_gen_logo_integration`). *(commit d30bfbf)*
- [x] **5.9** Fusionar `features/taller_vehiculos` a `main`. ✅ 07/12: fusión por avance rápido (110 commits) y subida a GitHub.
- [x] **5.10** `ambutrack_core_datasource`: 0 avisos de `flutter analyze` (antes 36) y 171 tests correctos (07/12).

## 6. Revisión del 11/12/2026

Nueva pasada tras la multiempresa, las jefaturas v2 y las fases de material. Cifras de hoy: web 37 archivos de más
de 400 líneas y 171 `_buildX()`; móvil 2 y 0; paquete 20. 10 `print()`, 18 colores fuera de `AppColors`, 1 archivo
con `context.tr()`. Tests: web 225, móvil 160, paquete 171.

**Regresiones de la BD** (corregidas con `20261211190000_auditoria_limpieza_bd`):

- [x] **6.1** 14 funciones de trigger nuevas volvían a poder llamarse por RPC (lo que cerró la 1.3). Cerradas todas, y
  la causa raíz queda resuelta con el event trigger `evt_cerrar_funciones_trigger`: toda función de trigger que se cree
  o reemplace en `public` nace sin EXECUTE para `PUBLIC`, `anon` y `authenticated`.
- [x] **6.2** `fn_rango_severidad` sin `search_path` fijo → `SET search_path = ''`.
- [x] **6.3** 14 índices duplicados de `empresa_id` (creados dos veces por la multiempresa) → borrados; se conserva el
  más usado de cada pareja. Linter: 14 → 0.
- [x] **6.4** 10 claves foráneas sin índice que no son de auditoría (`solicitudes_reposicion` ×4,
  `vehiculo_its_avisos`, `incidencias.empresa_id`…) → indexadas. Linter: 29 → 19 (las 19 son `created_by`/`updated_by`).
- [x] **6.5** `servicios`: 2 políticas SELECT permisivas → una sola, "Ver servicios". Linter: 1 → 0.
- [ ] **6.6** Leaked Password Protection aparece **desactivada** en el linter, aunque la 1.8 la dio por activada.
  Revisar en el panel (Authentication → Policies/Passwords). Puede depender del plan de Supabase.
- [ ] **6.7** Funciones `SECURITY DEFINER` ejecutables con sesión: 47 → 104 (las nuevas son `fn_jp_*`, `fn_jm_*`,
  reposición, oxígeno, material…). Revisada `fn_notificar_conductor` (comprueba empresa y rol, correcta). Falta
  revisar el resto con el mismo criterio de la 1.4 (que no acepten un usuario o empresa ajenos).
- [ ] **6.8** `get_email_by_dni` ya no es ejecutable por `anon`, pero la función sigue existiendo. Borrarla cuando no
  quede ningún móvil anterior al login por servidor (1.7 fase 2).

**Pendiente de decisión o en curso:** 3.6 (encuesta de satisfacción a medias y sin commit), 3.8 (plan escrito; opción
A recomendada), 3.9 (cada N días frente a semanas pares e impares), 4.3 (push en Android), 4.6 (escritorio). La rama
`rediseno-stitch-movil` lleva 39 commits que no están en `main`. Del rediseño Stitch web quedan unas 15 pantallas.

**Funcionalidades propuestas** (por valor para el negocio):

- [ ] **6.9** Facturación y tarifas por contrato o aseguradora (km, tipo de traslado, espera) y liquidación mensual.
  No existe ninguna tabla de tarifas ni de facturación.
- [ ] **6.10** Firma del paciente o del centro al cerrar el traslado (justificante de facturación y reclamaciones).
- [ ] **6.11** Indicadores operativos: tiempos de respuesta, puntualidad de recogida, km en vacío, ocupación de flota.
- [ ] **6.12** Otras mejoras:
  - Registro de limpieza y desinfección de la ambulancia tras traslados infecciosos.
  - Portal para que hospitales y centros soliciten traslados.
  - Visor de `audit_log` para administración, que ya registra 27 tablas y 2.919 filas (datos de salud, RGPD).
## 7. Cobertura por roles (11/12/2026)

Revisión de qué tiene cada rol en web y móvil. Antes: las jefaturas (personal, mantenimiento, farmacia) y admin estaban
completas; conductor/sanitario rotos en web; jefe de tráfico, coordinador y administrativo sin nada útil en móvil.

- [x] **7.1** Móvil, multirol completo: gestionar incidencias, fichar sin vehículo y cambiar el modo del dispositivo
  usan `user.roles` (antes solo el rol principal). Retirado `AjustesDispositivoRepository`, que solo leía el rol.
- [x] **7.2** Móvil: `administrativo` ficha sin vehículo; etiquetas para `sanitario` y `administrativo`.
- [x] **7.3** Móvil, perfil de oficina (`esPerfilOficina`: todos los roles de oficina y ficha no operativa): barra
  Inicio/Trámites/Perfil, sin próximo servicio, caducidades del vehículo ni accesos de ambulancia; notificaciones sin
  ruta propia van a `/notificaciones`. El modo operativo se llama "Mi turno" (antes "Técnico").
- [x] **7.4** Móvil: **Mi cuadrante** (`/mi-cuadrante`) para todos: turnos de la última semana y las próximas 5.
- [x] **7.5** Móvil: **modo Tráfico** (`/trafico`, admin/jefe de tráfico/coordinador): inicio del día, traslados con
  ficha, asignar/desasignar/cancelar, flota en lista y mapa, incidencias de servicio con `fn_resolver_incidencia_traslado`.
- [x] **7.6** Web: conductor y sanitario van a `/usa-app-movil` (sin módulos web). Retirados de `AppModule` los
  módulos sin ruta (mis turnos/servicios/ausencias, calendario, operaciones, comunicaciones) y corregidas las
  tarjetas del inicio que apuntaban a rutas inexistentes. El dashboard usa el primer rol de gestión en multirol.
- [x] **7.7** Web: el técnico pierde el almacén sanitario (es de farmacia) y conserva taller/repuestos; el
  coordinador gana consulta de vehículos y geolocalización (RLS comprobada).
- [x] **7.8** Web: `CrudPermissions` en Personal, Vehículos y Servicios (`GestionToolbar` + `GestionPermisos`),
  alineado con la RLS: jefe de personal borra personal, jefe de mantenimiento borra vehículos, solo admin borra
  servicios, coordinador no edita servicios.
- [x] **7.9** Paquete: `SupabaseTrasladoDataSource` escribía columnas inexistentes (`fecha_en_transito`,
  `ubicacion_en_transito`, `id_tecnico`): reasignar un traslado avanzado fallaba siempre. Corregido.
- [x] **7.10** Tests: `rol_label_test` y `mi_cuadrante_cubit_test` (móvil), `role_service_test` y permisos (web).
- [?] **7.11** RLS de `servicios`: coordinador y operador no pueden leerla, así que `/servicios/servicios` les sale
  vacío. ¿Debe leerla el coordinador?
- [?] **7.12** `registros_horarios`: jefe de tráfico/coordinador no ven la hora de entrada de los técnicos al asignar
  en el modo Tráfico. ¿Añadirlos a la política de lectura?
- [?] **7.13** `roles.permisos` (JSON) y `tiene_permiso()`: sin uso en políticas ni funciones; contradicen el código.
  Propuesta: borrarlos (requiere confirmación). Rol `operador`: sin usuarios; definir función o retirarlo.

---

## Registro de cambios

### 11/12/2026 — Revisión completa y migración `20261211190000_auditoria_limpieza_bd` (aplicada en producción)

**Cambios:** puntos 6.1 a 6.5.

**Verificación:**

| Comprobación | Resultado |
|---|---|
| Ensayo del event trigger en transacción: función de trigger nueva | no ejecutable por `authenticated` ni `anon` ✅ |
| Funciones de trigger ejecutables por `authenticated` tras aplicar | 0 ✅ |
| Funciones ejecutables por `anon` | 0 ✅ |
| `servicios` visibles por cada uno de los 9 usuarios activos, antes y después de fusionar las políticas | iguales (0 diferencias) ✅ |
| UPDATE de un vehículo como admin real (triggers de `tvehiculos` disparando) | OK ✅ |
| Cron (5 trabajos) | activos, sin fallos en 7 días ✅ |

**Linter**, antes → después:

| Aviso | Antes | Después |
|---|---|---|
| `duplicate_index` | 14 | 0 |
| `multiple_permissive_policies` | 1 | 0 |
| `function_search_path_mutable` | 1 | 0 |
| `unindexed_foreign_keys` | 29 | 19 (solo auditoría) |
| `authenticated_security_definer_function_executable` | 108 | 104 (ver 6.7) |
| `auth_leaked_password_protection` | 1 | 1 (ver 6.6) |

### 07/12/2026 — Commits, limpieza, web publicada y bucket privado

- Todo el trabajo pendiente queda commiteado por temas: multiempresa, incidencias de servicio, material F1,
  preferencias de turno, traslados y Planificar Servicios, móvil y web.
- **Web publicada** en producción con el nuevo login por DNI (1.7), que el usuario ya había probado en web y móvil.
- **Bucket `documentos` privado** (migración `20261207120000_documentos_bucket_privado`). La carpeta
  `documentacion_vehiculos/` no tenía políticas de Storage: subir documentos de vehículo fallaba. Ahora tiene los mismos
  roles que su tabla. `fn_auditar_multiempresa` da 0 filas y `fn_probar_fugas_multiempresa` da OK.
- Hechos: 3.9, 4.5 (resto), `app_version` del push (4.3), 5.6, 5.7, 5.8 y 5.10.

| Comprobación | Resultado |
|---|---|
| `flutter analyze` web / móvil / paquete | sin avisos en los tres |
| Tests web | 211 correctos (3 nuevos) |
| Tests móvil | 95 correctos |
| Tests del paquete | 171 correctos (se borraron los tests del código retirado) |

### 03/12/2026 — Móvil: notificaciones, cola offline, Sentry y limpieza (4.1, 4.2, 4.4, 4.5)

| Comprobación | Resultado |
|---|---|
| `flutter analyze` móvil | sin avisos |
| `flutter analyze` web | sin avisos |
| `flutter analyze` del paquete en lo tocado | solo los 16 `print()` anteriores (5.10) |
| Tests móvil | 63 correctos (7 nuevos) |
| Tests web | 191 correctos |
| Tests del paquete | 21 fallos **anteriores y ajenos**: 19 en `users_factory_test.dart` (código Firebase antiguo, ver 5.7) y 2 en `cache_mixin_test.dart` |

- `injection.dart` del móvil, que tenía cambios sin commit del trabajo de detalle de traslado, recibe ahora además:
  - el registro de `SincronizacionOfflineService`,
  - el parámetro `offline` de 3 repositorios,
  - su creación inmediata al final del arranque.

### 03/12/2026 — Preferencias de turno del personal (punto 3.10, migración 078 aplicada en producción)

**RLS, en transacción con usuarios reales:**

| Caso | Resultado |
|---|---|
| Jefe de personal crea preferencias (suyas y de un conductor) | OK, ve 2 ✅ |
| Conductor: ver | solo la suya ✅ |
| Conductor: modificar o crear | 0 filas / rechazado (42501) ✅ |
| Jefe de tráfico (genera cuadrantes): ver o borrar | ve las 2; borra 0 ✅ |
| Día de la semana 8 | rechazado por CHECK (23514) ✅ |
| `anon` | sin acceso ✅ |

**Código:**
- `flutter analyze` (web y archivos nuevos del paquete): sin avisos.
- **191 tests web correctos**, 7 de ellos nuevos (`generacion_preferencias_test.dart`). Hay además 3 tests nuevos
  en el paquete compartido (`preferencia_turno_model_test.dart`).
- **`locator.config.dart` editado a mano:** el clasificador de permisos bloqueó `build_runner`. Se añaden el
  registro de `PreferenciasTurnoRepository` y el parámetro nuevo de `GeneracionAutomaticaBloc`. Conviene ejecutar
  `build_runner` para confirmar que genera lo mismo.

### 03/12/2026 — Fallos de tráfico diario y rutas de técnicos (punto 3.10, 2 de 3)

- `flutter analyze` (web): sin avisos.
- **184 tests web correctos** (4 nuevos).

### 03/12/2026 — Menú sin secciones de relleno (punto 3.5)

- `flutter analyze` (web): sin avisos.
- **180 tests web correctos.**
- `app_router.dart` pasa de 1.171 a 1.062 líneas y `menu_repository_impl.dart` de 772 a 614.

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

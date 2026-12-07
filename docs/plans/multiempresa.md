# Plan: Multiempresa real (aislamiento de datos por empresa)

> Creado: 04/12/2026 · Proyecto Supabase: `ycmopmnrhrpnnzkvnihr` (producción)
> Objetivo: que varias empresas usen la misma web y la misma app **sin que se vean datos entre ellas**.

## 1. Situación de partida

| Dato | Valor |
|---|---|
| Tablas en `public` | 107 |
| Con `empresa_id` | 30 |
| Con RLS que filtra de verdad por empresa | ~8 |
| Funciones `SECURITY DEFINER` (saltan RLS) | 94 |
| Vistas | 8 |
| Buckets Storage | `documentos`, `equipamiento-vehiculos`, `fotos-km`, `vestuario-fotos`, `empresas-logos` |
| Empresas | Ambulancias Barbate (`00000000-…-0001`) y DEMO APPLE REVIEW (`de000000-…-0001`) |

Problemas detectados:
- `traslados`, `servicios`, `pacientes`, `turnos`… no tienen `empresa_id` y su RLS es solo por rol.
- `tpersonal` y `tvehiculos` tienen `empresa_id`, pero su RLS no lo usa (`tvehiculos_select = true`).
- Dos tablas de empresas duplicadas: `empresas` y `tempresas` (con FK a una u otra según la tabla).
- `UNIQUE` globales que impiden datos iguales en empresas distintas (`tpersonal.dni`, `tvehiculos.matricula`…).
- 1 usuario y 1 ficha de personal sin empresa.

## 2. Decisiones tomadas

1. **Centros hospitalarios y facultativos: por empresa** (cada empresa trabaja en su zona).
2. **Superadmin de plataforma**: tabla aparte `plataforma_superadmins` (no un rol en `usuarios`, para que no se pueda autoasignar).
3. **El superadmin no ve datos mezclados**: elige su *empresa activa* (`usuarios.empresa_id`) y ve solo esa. Así la RLS es la misma para todos.
4. **Tabla única de empresas**: `empresas`. `tempresas` queda obsoleta (FKs migradas a `empresas`).
5. **`empresa_id` también en tablas hijas** (desnormalizado, rellenado por trigger desde el padre): RLS simple y rápida, sin `EXISTS` encadenados.
6. **Sin cambios obligatorios en web/móvil para insertar**: un trigger rellena `empresa_id` con la empresa del usuario (o del padre).

## 3. Patrón técnico

```sql
-- Empresa del usuario autenticado (ya existe; se mantiene)
fn_mi_empresa_id() → uuid

-- Superadmin
create table plataforma_superadmins (usuario_id uuid primary key references auth.users);
fn_es_superadmin() → boolean

-- Tabla con empresa
alter table X add column empresa_id uuid references empresas(id);
update X set empresa_id = <Barbate | heredado del padre>;
alter table X alter column empresa_id set not null;
create index on X (empresa_id);
create trigger trg_empresa_X before insert on X
  for each row execute function fn_set_empresa_id();          -- raíz: empresa del usuario
  -- o fn_heredar_empresa_desde('<tabla_padre>', '<columna_fk>') para hijas

-- RLS: se AÑADE la empresa a las políticas existentes (los permisos por rol no cambian)
using ( empresa_id = (select fn_mi_empresa_id()) and <condición de rol actual> )
with check ( empresa_id = (select fn_mi_empresa_id()) )
```

Reglas del trigger `fn_set_empresa_id`:
- Si `empresa_id` viene informado y el usuario no es superadmin → debe coincidir con su empresa (si no, error).
- Si viene nulo → `fn_mi_empresa_id()`.
- Sin sesión (cron, service_role) → obligatorio informarlo o heredarlo del padre.

Catálogos globales: `select` para todos los autenticados; escritura solo superadmin.

## 4. Clasificación de tablas

### 4.1 Globales (sin `empresa_id`, compartidas)
`tcomunidades`, `tprovincias`, `tpoblaciones`, `tespecialidades`, `tipos_vehiculo`, `tcategorias_vehiculo`, `categorias_equipamiento`, `equipamiento_reglamentario_vehiculo`, `productos`, `ambutrack_tipos_documento_vehiculo`, `roles`

### 4.2 Sistema / plataforma (solo superadmin o service_role)
`empresas` (cada usuario lee la suya), `tempresas` (obsoleta), `login_intentos`, `cron_job_logs`, `plataforma_superadmins` (nueva)

### 4.3 Por usuario (ya filtran por `auth.uid()`; se mantienen)
`user_grid_preferences`, `dispositivos_push`, `ambutrack_alertas_caducidad_vistas`, `ambutrack_alertas_umbrales_config`

### 4.4 Catálogos por empresa
| Tabla | Tiene empresa_id |
|---|---|
| `tmotivos_traslado`, `tmotivos_cancelacion`, `tmotivos_incidencia_traslado`, `ttipos_traslado`, `ttipos_paciente` | No |
| `tcentros_hospitalarios`, `tfacultativos` | No |
| `tpuestos`, `tcategorias`, `tcontratos`, `tsit_laboral`, `tipos_ausencia` | No |
| `plantillas_turnos`, `tprotocolos_normativas`, `cursos`, `certificaciones` | No |
| `proveedores`, `stock_vestuario` | No |
| `ttalleres`, `tproveedores_taller` | Sí |
| `plantilla_checklist_inicio_turno`, `plantilla_checklist_vehiculo`, `plantillas_equipamiento` | Sí |
| `plantilla_equipamiento_items` (hija de `plantillas_equipamiento`) | No |

### 4.5 Datos de negocio (raíz → hijas)
| Raíz | Hijas (heredan empresa_id) |
|---|---|
| `pacientes` | — |
| `servicios` | `servicios_recurrentes`, `traslados` |
| `traslados` | `historial_estados_traslado`, `traslados_eventos`, `traslados_incidencias` |
| `servicios_pendientes`, `tagenda_pendientes`* | — |
| `tpersonal`* | `ausencias`, `vacaciones`, `registros_horarios`, `tallas_personal`, `vestuario`, `solicitudes_vestuario`*, `tdocumentos_personal`*, `tevaluaciones_desempeno`*, `tpreferencias_turno_personal`, `inicios_turno`*, `equipamiento_personal`, `historial_medico`, `formacion_personal` |
| `registros_horarios` | `control_horario_acciones` |
| `bases`, `contratos`, `dotaciones`, `turnos`, `cuadrante_asignaciones`, `asignaciones_vehiculos_turnos`, `excepciones_calendario` | `turnos_personal_vehiculos` |
| `tvehiculos`* | `thistorial_ubicaciones`*, `tmantenimientos`*, `taverias`*, `titv_revisiones`*, `tconsumo_combustible`*, `tequipamiento_vehiculo`*, `tdocumentos_vehiculo`*, `ambutrack_documentacion_vehiculos`, `incidencias_vehiculos`*, `checklists_vehiculo`*, `talertas_mantenimiento`*, `revisiones_mensuales`, `mantenimiento_electromedicina`, `stock_vehiculo`, `alertas_stock` |
| `checklists_vehiculo`* | `items_checklist_vehiculo` |
| `revisiones_mensuales` | `items_revision` |
| `tordenes_reparacion`* | `trepuestos_orden` |
| `almacenes` | `stock`, `movimientos_stock` |
| `entradas_almacen` | `detalle_entradas_almacen` |
| `stock_almacen`, `transferencias_stock` | — |
| `usuarios`*, `usuario_roles`*, `tnotificaciones`*, `incidencias`*, `audit_log`* | — |

\* ya tiene `empresa_id` (falta NOT NULL, trigger y/o RLS).

## 5. Fases

Cada fase: migración SQL en `supabase/migrations/` → **pruebas de fuga en transacción con ROLLBACK** (suplantando usuarios reales de Barbate y DEMO) → aplicar → verificación final.

### Fase 0 — Infraestructura ✅ (04/12/2026, migración `20261204190000_multiempresa_fase0_fase1.sql`)
- [x] `plataforma_superadmins` + `fn_es_superadmin()`; RPC `fn_cambiar_empresa_activa(empresa_id)` solo superadmin. **Pendiente: dar de alta el usuario superadmin.**
- [x] Trigger genérico `fn_set_empresa_id([tabla_padre, columna_fk])` + utilidades `fn_mt_preparar_tabla`, `fn_mt_cerrar_tabla`, `fn_copiar_catalogo`.
- [x] Asignar Barbate al usuario y a la ficha de personal sin empresa.
- [x] Migrar FKs de `tempresas` → `empresas`. `empresas`/`tempresas`: cada usuario ve solo la suya (antes `tempresas` era pública).
- [x] Proteger `usuarios.empresa_id`: solo superadmin o procesos sin sesión. Edge Function `admin-users` v5: admin limitado a su empresa.

### Fase 1 — Núcleo operativo ✅ (04/12/2026, verificado con usuarios reales de Barbate y DEMO)
- [x] `pacientes`, `servicios`, `servicios_recurrentes`, `servicios_pendientes`, `traslados`, `historial_estados_traslado`, `traslados_eventos`, `traslados_incidencias`
- [x] `tpersonal`, `tvehiculos`, `turnos`, `usuarios`, `tnotificaciones`, `registros_horarios`, `inicios_turno`
- [x] Catálogos de servicio: `tmotivos_traslado`, `tmotivos_cancelacion`, `tmotivos_incidencia_traslado`, `ttipos_traslado`, `ttipos_paciente`, `tcentros_hospitalarios`, `tfacultativos`
- [x] Funciones del núcleo: traslados generados heredan empresa del servicio; `crear_notificacion_jefes_personal` ya no avisa a jefes de otras empresas; `tnotificaciones.empresa_id` text→uuid. Pendiente Fase 4: RPCs de incidencias validen que el motivo es de la empresa del traslado.

### Fase 2 — RR. HH. y cuadrante ✅ (04/12/2026, `20261204200000_multiempresa_fase2_fase3.sql`)
- [x] `bases`, `contratos`, `dotaciones`, `cuadrante_asignaciones`, `asignaciones_vehiculos_turnos`, `turnos_personal_vehiculos`, `excepciones_calendario`, `plantillas_turnos`, `tpreferencias_turno_personal`
- [x] `ausencias`, `vacaciones`, `tipos_ausencia`, `control_horario_acciones`, `vestuario`, `tallas_personal`, `solicitudes_vestuario`, `stock_vestuario`, `equipamiento_personal`, `historial_medico`, `formacion_personal`, `cursos`, `certificaciones`, `tdocumentos_personal`, `tevaluaciones_desempeno`, `usuario_roles`
- [x] Catálogos RR. HH.: `tpuestos`, `tcategorias`, `tcontratos`, `tsit_laboral`, `tprotocolos_normativas` (UNIQUE por empresa)
- [x] `tagenda_pendientes` (detectada después por la auditoría, `20261204250000`)

### Fase 3 — Flota, taller y almacén ✅ (04/12/2026, misma migración)
- [x] Hijas de `tvehiculos`, `checklists_vehiculo` + ítems, `incidencias`
- [x] Plantillas de checklist (vehículo, inicio de turno) y de equipamiento: ahora **por empresa** (las globales pasaron a Barbate y se copiaron a la demo)
- [x] Taller: `ttalleres`, `tproveedores_taller`, `tordenes_reparacion`, `trepuestos_orden`, `talertas_mantenimiento`
- [x] Almacén: `almacenes`, `stock`, `stock_almacen`, `stock_vehiculo`, `movimientos_stock`, `entradas_almacen`, `detalle_entradas_almacen`, `transferencias_stock`, `alertas_stock`, `revisiones_mensuales`, `items_revision`, `proveedores`, `mantenimiento_electromedicina`
- [x] Trigger con varios padres en cascada (p. ej. `movimientos_stock`: vehículo → almacén origen → almacén destino)

### Fase 4 — Transversal ✅ (04/12/2026, `…210000_fase4_funciones`, `…220000_fase4_storage`, `…230000_dni_por_empresa`)
- [x] Guard `fn_exigir_misma_empresa(tabla, id)` inyectado en 11 RPC que reciben un id (incidencias de traslado, vestuario, alertas de mantenimiento, stock, plantillas, avisos de avería, notificar conductor)
- [x] Filtro por empresa en consultas: `fn_catalogo_vestuario`, `fn_fichajes_conductores`, `fn_ocupacion_vehiculo`, `fn_historial_registro`; `obtener_alertas_*` pasan a SECURITY INVOKER
- [x] Avisos: gestores de flota, jefes de personal, coordinación e inicio de turno solo a usuarios de la empresa afectada; cron de alertas de mantenimiento envía un aviso **por empresa**
- [x] `get_email_by_dni` cerrada (era accesible sin sesión)
- [x] `audit_log` por empresa
- [x] Catálogos globales (productos, provincias, tipos de vehículo…): cualquiera con permiso añade; **solo el superadmin modifica o borra**
- [x] Vistas: ya eran todas `security_invoker`
- [x] Storage: política restrictiva por empresa de quien subió el fichero (`owner`); logos: cada empresa solo escribe en su carpeta
- [x] Edge Functions: `admin-users` v5 y `resetear-clave` v4 (antes un admin podía cambiar la clave de usuarios de otra empresa); `enviar-push` y `login-dni` ya eran seguras
- [x] `tpersonal.dni` único por empresa. `usuarios.dni` sigue global (identifica la cuenta del login por DNI)
- [x] Crons: generación de traslados hereda empresa del servicio; alertas por empresa; demo con IDs fijos
- [x] Realtime (`postgres_changes`) respeta la RLS
- [ ] **PENDIENTE (requiere desplegar la web primero):** hacer privado el bucket `documentos` (hoy es público: los historiales médicos se abren con la URL sin login). La web ya abre los documentos con URL firmada (`core/utils/storage_documento.dart`). Tras desplegarla:
  ```sql
  update storage.buckets set public = false where id = 'documentos';
  ```
- [ ] Decisión abierta: `tvehiculos.matricula`/`numero_bastidor` y `usuarios.dni` siguen únicos globales (al repetir uno de otra empresa, el error revela que existe)

### Fase 5 — Web de plataforma (superadmin) ✅ código (pendiente despliegue)
- [x] Superadmin creado: `superadmin@ambutrack.com` (empresa activa inicial: Barbate)
- [x] RPC `fn_alta_empresa(nombre, cif, email, telefono, direccion)`: crea la empresa y copia catálogos base (motivos, tipos, plantillas de turno, checklist y equipamiento)
- [x] Selector de empresa activa en la barra superior de la web (solo superadmin; cambia y recarga) — `core/layout/shell/top_bar_empresa_selector.dart`
- [x] Botón "Nueva empresa" en Multicentro (solo superadmin) con `fn_alta_empresa` — `multicentro/.../empresa_alta/empresa_alta_form_dialog.dart`
- [ ] Probar en navegador tras desplegar la web

### Fase 6 — Pruebas de fuga automatizadas ✅
- [x] `select * from fn_auditar_multiempresa();` → tablas sin `empresa_id`/política/trigger y RPC sin control de empresa. **Debe devolver 0 filas.**
- [x] `select fn_probar_fugas_multiempresa();` → suplanta a cada usuario activo en todas las tablas. Último resultado: `OK: 9 usuarios x 88 tablas, 0 filas de otra empresa`
- [x] **Regla para tablas nuevas:** `fn_mt_preparar_tabla(...)` → backfill → `fn_mt_cerrar_tabla(...)`, o añadirla a las excepciones de `fn_auditar_multiempresa` si es global/por usuario/sistema

## 6. Cómo se prueba cada fase (sin riesgo)

```sql
begin;
  -- aplicar migración de la fase
  set local role authenticated;
  set local request.jwt.claims = '{"sub":"<usuario>","role":"authenticated"}';
  select count(*) from traslados where empresa_id <> '<su empresa>';  -- debe ser 0
  -- ...resto de comprobaciones
rollback;
```

## 7. Riesgos

| Riesgo | Mitigación |
|---|---|
| Un usuario real deja de ver sus datos | Backfill completo antes de NOT NULL + pruebas con usuarios reales de Barbate antes de aplicar |
| Inserciones desde web/móvil fallan por `empresa_id` nulo | Trigger por defecto; NOT NULL solo después |
| Funciones `SECURITY DEFINER` filtran datos de otra empresa | Fase 4 (auditoría una a una) — **no dar de alta empresas reales hasta terminarla** |
| Rendimiento de RLS | Índice en `empresa_id` + `(select fn_mi_empresa_id())` (se evalúa una vez por consulta) |
| Colisión de DNI en login entre empresas | Fase 4: DNI único por empresa; si un DNI está en varias, `login-dni` pide elegir empresa |

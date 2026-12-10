# Perfiles Jefe de Personal y Jefe de Mantenimiento + multirol

> Estado: implementado el 10/12/2026 (sin commit). Ver "5. Estado de la implementación".
> Ámbito: diseño Stitch (app móvil EmerTrack) + reglas de permisos + cambio de modelo para multirol.

## 0. Contexto actual (lo que ya existe)

- **Un solo rol por usuario**: columna de texto `usuarios.rol`. Las funciones SQL filtran con
  `u.rol in (...)` (ej. `crear_notificacion_jefes_personal` en
  `supabase/migrations/20261209100000_jefes_personal_sin_trafico.sql`).
- **Ambigüedad de `tecnico`**: en web (`apps/web/lib/core/auth/enums/user_role.dart`) es el técnico de
  taller; en móvil (`apps/mobile/lib/core/utils/rol_label.dart`) se muestra como "Técnico en Emergencias
  Sanitarias".
- **Decisión**: la condición de "Técnico (conductor)" la marca la **categoría de la ficha de personal**
  (TES/conductor/sanitario), como ya hace `rolFichaSinVehiculo`. El rol de usuario se usa para los
  permisos de jefatura.
- Permisos web por rol: `apps/web/lib/core/auth/permissions/role_permissions.dart`.
- Permisos móvil: `rolGestionaIncidencias` (`rol_label.dart`), `_rolesGestion` (`ajustes_dispositivo_card.dart`).

---

## 1. Prompts para Stitch

### 1.1 Base común (pegar primero)

```
App móvil "EmerTrack" para empresas de ambulancias en España. iPhone, vertical, idioma español.
Estilo: profesional sanitario, limpio, mucho aire, tarjetas con esquinas redondeadas de 16px,
sombras suaves, tipografía sans-serif moderna. Paleta: azul médico #1E40AF (principal),
verde salud #059669 (éxito/operativo), ámbar #D97706 (aviso), rojo #DC2626 (urgente/error),
fondo gris muy claro #F8FAFC, texto #0F172A / #475569.
Barra inferior de 5 pestañas con icono + texto. Cabecera con avatar, nombre del usuario
EN MAYÚSCULAS y un selector de "modo" tipo chip desplegable a la derecha
(ej. "Modo: Técnico ▾" / "Modo: Jefe de Personal ▾"), solo visible si el usuario tiene varios roles.
Los badges de estado se ajustan al ancho del texto, nunca ocupan toda la fila.
Respeta zonas seguras (notch y barra de gestos).
```

### 1.2 Jefe de Personal

```
Diseña el modo "Jefe de Personal" de EmerTrack (base de estilo anterior). Pestañas inferiores:
Inicio · Solicitudes · Plantilla · Cuadrante · Perfil.

1) INICIO: saludo + fecha. Fila de 4 indicadores: "Pendientes de aprobar" (número grande, ámbar),
"Fichados ahora", "Ausentes hoy", "Huecos sin cubrir hoy" (rojo si > 0).
Tarjeta "Requiere tu atención": lista de 3-4 elementos con icono y badge (vacaciones pendiente,
baja médica nueva, exceso de jornada de un trabajador, documento de personal caducando en 7 días).
Tarjeta "Cobertura de hoy" con barras por turno (Mañana / Tarde / Noche): puestos cubiertos/necesarios.

2) SOLICITUDES: segmentos "Pendientes / Aprobadas / Rechazadas". Tarjetas con nombre del trabajador,
tipo (Vacaciones, Asuntos propios, Ausencia justificada), fechas, días computados, saldo restante
del año y aviso si afecta a la cobertura ("Deja 1 hueco el 23/12 turno noche").
Dos botones en cada tarjeta: "Rechazar" (contorno) y "Aprobar" (verde). Rechazar abre una hoja
inferior con motivo obligatorio. Ver justificante adjunto (icono clip).
Las solicitudes del propio jefe aparecen también en la lista, con una etiqueta "Tuya", y se pueden
aprobar igual que las demás.

3) PLANTILLA: buscador + chips de filtro (En turno, Libre, Ausente, Base). Filas con avatar, nombre,
categoría (TES, Conductor, Enfermero/a) y badge de estado. Al tocar: ficha con datos de contacto,
saldos de días por motivo, documentación con caducidades y últimos fichajes.

4) CUADRANTE: selector de día/semana, lista por turno con huecos sin cubrir marcados en rojo
y botón "Asignar" que abre una hoja con personal disponible ordenado por idoneidad.

5) FICHAJES (accesible desde Inicio): fichajes incompletos o fuera de horario, con opción
"Corregir" que pide motivo y deja constancia de quién lo corrige.
```

### 1.3 Jefe de Mantenimiento

```
Diseña el modo "Jefe de Mantenimiento" de EmerTrack (base de estilo anterior). Pestañas inferiores:
Inicio · Incidencias · Flota · Almacén · Perfil.

1) INICIO: fila de indicadores de flota: "Operativos" (verde), "En taller" (ámbar), "De baja" (rojo),
"Incidencias abiertas". Tarjeta "Urgente": incidencias de prioridad alta con matrícula y antigüedad.
Tarjeta "Próximos vencimientos": ITV, revisiones por km, seguros y documentos del vehículo en
los próximos 30 días, con barra de progreso de días restantes. Tarjeta "Material": productos con stock
bajo y material sanitario a punto de caducar.

2) INCIDENCIAS: segmentos "Abiertas / En taller / Resueltas". Tarjeta con matrícula, descripción,
quién la reportó (conductor) y cuándo, fotos en miniatura, badge de prioridad.
Detalle: galería de fotos, línea de tiempo de estados, botones "Cambiar estado"
(Abierta → En revisión → En taller → Resuelta), "Marcar vehículo no operativo",
campo "Solución aplicada" y "Coste".

3) FLOTA: lista de vehículos con indicativo, matrícula, tipo (SVB, SVA, TNA), km actuales y
estado en un badge. Ficha: datos, km, historial de mantenimiento, ITV, documentación, equipamiento
asignado y checklist del último turno con fallos destacados.

4) ALMACÉN: stock por producto con lotes y caducidades, acción "Transferir a vehículo"
(elige vehículo, lote y cantidad) y registro de movimientos.

5) PLANIFICAR MANTENIMIENTO (desde Flota): calendario mensual con revisiones e ITV,
botón "Programar" que crea la cita y avisa al jefe de tráfico de que el vehículo no estará disponible.
```

### 1.4 Selector de modo (usuario con varios roles)

```
Diseña para EmerTrack la hoja inferior "Cambiar de modo", que se abre desde el chip de la cabecera.
Usuario de ejemplo: "CARLOS MARTÍN RUIZ", TES y Jefe de Personal.
Opciones en tarjetas grandes con icono, nombre del modo y resumen:
"Técnico — Mi turno, servicios, vehículo, checklist" y
"Jefe de Personal — Solicitudes, plantilla, cuadrante (3 pendientes)".
Marca el modo activo con borde azul y check. Debajo, el texto: "Las notificaciones de ambos roles
te llegan siempre; cada una indica a qué rol pertenece."
Muestra también el estado "en turno": si está fichado como Técnico, una banda verde arriba
"En servicio · Ambulancia A-12" que se mantiene visible aunque esté en modo Jefe de Personal.
```

---

## 2. Jefe de Personal (`jefe_personal`): qué puede y qué no puede hacer

| Área | ✅ Puede | ❌ No puede |
|---|---|---|
| Vacaciones y ausencias | Aprobar o rechazar (con motivo), **incluidas sus propias solicitudes**; ver saldos y cupos por motivo; recibir avisos | — |
| Plantilla | Ver y editar fichas, documentación, formación, equipamiento personal | Borrar trabajadores con historial (solo darlos de baja) |
| Turnos y cuadrante | Crear y editar cuadrantes, plantillas y dotaciones; cubrir huecos | Asignar servicios o traslados concretos (eso es de tráfico) |
| Fichajes | Ver todos, corregir con motivo (queda registrado), recibir avisos de exceso de jornada | Corregir sus propios fichajes |
| Cuentas de usuario | Crear el acceso desde la ficha de personal | Asignar los roles admin o jefe_* (solo el admin) |
| Servicios y tráfico | — | Planificar, asignar o cancelar servicios |
| Vehículos e incidencias | Ver qué vehículo lleva cada trabajador | Gestionar incidencias, mantenimiento, ITV o almacén |
| Historial médico | Consultar aptitud (apto/no apto) | Ver diagnósticos clínicos detallados (RGPD) |

## 3. Jefe de Mantenimiento (`jefe_mantenimiento`): qué puede y qué no puede hacer

| Área | ✅ Puede | ❌ No puede |
|---|---|---|
| Incidencias de vehículo | Cambiar el estado, anotar solución y coste, marcar el vehículo como no operativo, recibir avisos | Borrar incidencias reportadas |
| Flota | Ver y editar fichas, km, documentación, estadísticas | Dar de alta o baja definitiva vehículos (solo el admin) |
| Mantenimiento e ITV | Programar revisiones, órdenes de reparación, talleres, repuestos | Cambiar la planificación de servicios afectada (solo avisa a tráfico) |
| Almacén y material | Stock, lotes, caducidades, transferir a vehículo, proveedores | — |
| Checklists | Ver los resultados y fallos de todos los vehículos | Rellenar un checklist en nombre de otro |
| Personal | Ver quién conduce cada vehículo y quién reportó cada incidencia | Fichas, vacaciones, ausencias, cuadrantes, fichajes |
| Servicios | — | Asignar o modificar traslados |

---

## 4. Multirol (ej. Técnico + Jefe de Personal)

### 4.1 Reglas de negocio

| Regla | Comportamiento |
|---|---|
| Permisos | Se **suman** los de todos sus roles |
| Obligaciones operativas | Si su categoría es TES o conductor, al entrar de turno pasa por el asistente completo (vehículo, km, checklist, material), igual que `rolFichaSinVehiculo` |
| Fichaje | Uno solo por jornada, aunque tenga dos roles |
| Solicitudes propias | El Jefe de Personal **puede aprobar sus propias solicitudes**. Queda registrado quién aprobó (será él mismo) |
| Conflicto de interés (resto) | No corrige sus propios fichajes ni cierra incidencias de vehículo que él mismo reportó: van a otro jefe del mismo rol o al admin |
| Notificaciones | Le llegan las de todos sus roles, cada una con una etiqueta de rol |
| Interfaz | Selector de modo en la cabecera; la barra inferior cambia según el modo; la banda "En servicio" se ve siempre |
| Asignar roles | Solo el admin |

### 4.2 Cambio de modelo de datos (propuesta)

1. Nueva tabla `usuario_roles (usuario_id, rol, empresa_id, created_at)` con PK `(usuario_id, rol)`,
   RLS multiempresa (patrón `p_empresa`) y escritura solo para admin.
2. Mantener `usuarios.rol` como **rol principal** (compatibilidad). Migración de datos: insertar en
   `usuario_roles` el rol actual de cada usuario.
3. Nueva función `fn_tiene_rol(p_rol text) returns boolean` (security definer, `search_path` fijo)
   y `fn_mis_roles() returns text[]`.
4. Sustituir en funciones y políticas SQL los filtros `u.rol in (...)` por un `exists` sobre
   `usuario_roles` (ej. `crear_notificacion_jefes_personal`, avisos de incidencias, fichajes).
5. App:
   - Core datasource: `usuario_roles` en el `UserEntity` (`roles: List<String>`).
   - Web: `RolePermissions` calcula la unión de módulos de todos los roles.
   - Móvil: `rolGestionaIncidencias`, `_rolesGestion` y `rolFichaSinVehiculo` reciben la lista de roles;
     nuevo selector de modo + `StatefulShellRoute` con ramas por modo.
   - Web (gestión de usuarios): selección múltiple de roles, solo admin.

### 4.3 Fases

| Fase | Contenido |
|---|---|
| F1 | BD: tabla, funciones, migración de datos, sustitución de `u.rol in (...)` |
| F2 | Core datasource + web (permisos como unión + editor de roles en usuarios) |
| F3 | Móvil: diseño Stitch de las pantallas de los dos jefes y del selector de modo |
| F4 | Móvil: implementación de los modos Jefe de Personal y Jefe de Mantenimiento |

---

## 5. Estado de la implementación (10/12/2026)

### F1 · Base de datos ✅
- Se reutiliza la tabla **existente** `usuario_roles (user_id, rol_id → roles, empresa_id)` en lugar de crear otra.
  `usuarios.rol` sigue siendo el rol principal; `usuario_roles` guarda los adicionales.
- Migraciones: `20261210100000_multirol_usuario_roles.sql`, `20261210100500_multirol_revocar_funciones_internas.sql`.
- Funciones: `fn_usuario_roles`, `fn_usuario_tiene_rol` (internas), `fn_mis_roles()` y `fn_tiene_rol(text)` (clientes),
  `fn_guardar_roles_adicionales(usuario, roles[])` (solo admin, misma empresa).
- `fn_rol_en(...)` pasa a ser multirol → las ~240 políticas RLS que la usan ya suman roles.
- 19 funciones que miraban solo el rol principal (`fn_rol_actual()`, `get_current_user_role()`, `u.rol IN (...)`)
  reescritas: helpers de permisos y destinatarios de avisos (jefes de personal, gestores de flota, coordinación…).
- 14 políticas que leían `usuarios.rol` directamente pasan a `fn_rol_en`.
- La autoaprobación de solicitudes del jefe de personal ya la permitía `fn_es_gestor_personal()`: sin cambios.

### F2 · Core + web ✅
- Core: `SupabaseAuthDataSource` rellena `UserEntity.roles` (principal primero + adicionales vía `fn_mis_roles`).
  Nuevo datasource `usuario_roles/` (contract + factory + Supabase).
- Web: `UserEntity.roles`; `RoleService.getCurrentUserRoles()`, `canCreate/canUpdate/canDelete`, `hasAccessToRoute`,
  `getAllowedModules` = unión de roles; menú lateral (`MenuFilter.filterForRoles`) y guard de rutas también.
- Gestión de usuarios: campo "Roles adicionales" (chips, solo admin), columna Rol con "+N" y detalle.

### F3 · Diseño Stitch ⏸
- Los prompts de la sección 1 están listos, pero las pantallas se han implementado siguiendo el estilo Stitch
  ya existente en la app (sin generar diseños nuevos en Stitch). Si se generan, ajustar después.

### F4 · Móvil
- Base: `core/utils/modo_app.dart` (modos y roles que los habilitan; admin ve ambas jefaturas),
  `core/widgets/modo/selector_modo.dart` (chip + hoja "Cambiar de modo"),
  `core/widgets/layouts/jefatura_shell.dart` (barra inferior propia + banda "En servicio"),
  `core/config/routes/jefatura_routes.dart` (shells `/jefe-personal/...` y `/jefe-mantenimiento/...`,
  redirección a `/` si no tiene el rol). Chip de modo en la cabecera de Inicio.
- Pantallas: `features/jefe_personal/` y `features/jefe_mantenimiento/`.
- **Jefe de Personal** ✅ — Inicio (4 indicadores, "Requiere tu atención", cobertura por franja), Solicitudes
  (aprobar/rechazar con motivo, propias con etiqueta "Tuya" y aprobables), Plantilla + ficha, Cuadrante (consulta),
  Fichajes (validar fuera de base / cerrar jornada; nunca los propios). Migración `20261210110000_jefe_personal_movil.sql`
  (RPCs `fn_jp_*`, todas con `fn_jp_exigir_rol()` + empresa). Datasource core `jefatura_personal/`.
- **Jefe de Mantenimiento** ✅ — Inicio (estado de flota, urgentes, vencimientos 30 días, material), Incidencias
  (segmentos, detalle con fotos, cambio de estado, vehículo no operativo; no puede resolver/cerrar las que reportó),
  Flota + ficha, Almacén (stock, lotes, caducidades, transferir a vehículo). Sin migraciones (bastan RLS y RPCs existentes).

### Pendiente / simplificado
- Cuadrante móvil sin "Asignar" (se hace desde web); cobertura por franja aproximada (suma de dotaciones).
- Cerrar jornada desde jefatura usa la hora de fin prevista (no se elige hora).
- Almacén móvil sin historial de movimientos; ficha de vehículo sin equipamiento ni fallos de checklist.
- Selector de vehículo al transferir: desplegable simple (no hay buscador en móvil).
- Probar en dispositivo con un usuario multirol (asignar roles adicionales desde la web → cerrar y abrir sesión).

# Plan · Matriz de permisos editable (auditoría 3.8)

> **Fecha**: 11/12/2026 · **Estado**: pendiente de decisión del usuario (no implementado)

## Situación actual

- Qué módulos ve cada rol está fijado en código: `apps/web/lib/core/auth/permissions/role_permissions.dart`
  (`_roleModuleMap`). Admin lo ve todo. La página Administración › Permisos de acceso solo **muestra** esa matriz.
- `CrudPermissions` (crear, leer, editar, borrar por rol y módulo) existe, pero solo la usa la propia página de
  permisos. Las pantallas de gestión no la consultan: cualquiera que entra en un módulo ve todos los botones.
- La seguridad real está en la BD (RLS por rol con `fn_rol_en` y RPC con su propia comprobación). El menú y los
  botones de la web solo ocultan; no protegen.

## Por qué no se ha implementado sin el usuario

Hacer la matriz editable cambia quién ve qué y abre una puerta a dejar sin acceso a un rol o dárselo de más. Además,
si la web muestra un módulo que la RLS no permite, el usuario verá errores. Hay que decidir el alcance.

## Opciones

| Opción | Qué hace | Riesgo / coste |
|---|---|---|
| **A (recomendada)** | Tabla `permisos_rol_modulo` (empresa, rol, módulo, crear, editar, borrar) con los valores de hoy como semilla. La página de permisos la edita (solo admin). `RolePermissions` y `CrudPermissions` la leen al iniciar sesión, con el código actual como valor por defecto. Solo afecta a la **web** (menú y botones); la RLS no cambia | Medio. Un rol puede ver un módulo cuyas tablas la RLS no le deja leer: la página avisaría de "sin permiso" |
| B | Como A, pero además la RLS consulta la tabla (`fn_puede(modulo, accion)`) | Alto: hay que revisar decenas de políticas y RPC |
| C | Mantener la matriz en código y solo aplicar `CrudPermissions` en las pantallas (ocultar Crear/Editar/Borrar según rol) | Bajo; no es editable |

Con cualquiera de ellas, el segundo paso es aplicar `CrudPermissions` en las barras de herramientas de gestión
(`GestionToolbar`): pasar el módulo y desactivar las acciones que el rol no tiene.

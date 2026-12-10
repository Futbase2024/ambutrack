# Catálogo y stock de repuestos del taller

> Fecha: 10/12/2026 · Estado: implementado

## Objetivo

Separar cada material en su sitio:

| Material | Dónde | Tabla | Rol que lo gestiona |
|---|---|---|---|
| Sanitario (medicación, fungibles, electromedicina, gases, material de ambulancia) | Almacén | `productos` + `stock` | `responsable_farmacia` |
| Repuestos y material de taller | Taller › Repuestos | `trepuestos_taller` | `jefe_mantenimiento` |
| Ropa | Personal › Stock de vestuario | `stock_vestuario` | gestión de personal |

## Base de datos (migración `taller_catalogo_repuestos`)

- `trepuestos_taller`, por empresa (`trg_00_empresa` + `p_empresa`), con auditoría y `updated_at`.
  - Campos: código, nombre, descripción, familia, stock actual y mínimo, ubicación, proveedor de taller, precio y activo.
  - Familias: frenos, embrague, correas, lubricantes_filtros, electricidad, climatizacion, carroceria, motor, suspension, otros.
  - Permisos de lectura: admin, jefe_trafico, jefe_mantenimiento y tecnico. Permisos de escritura: admin y jefe_mantenimiento.
- `trepuestos_orden.repuesto_id`: enlace opcional con el catálogo.
  - El trigger `fn_repuesto_orden_stock` descuenta stock cuando el repuesto pasa a `instalado` y lo devuelve si deja de estarlo o se borra.
- Los 184 repuestos importados del inventario (PDF OCR) pasan de `productos` a `trepuestos_taller` (empresa Barbate).
  - 37 llevan "REVISAR" en la descripción.
- El valor `REPUESTOS_TALLER` queda en `categoria_producto_enum` sin uso, porque Postgres no permite borrar valores de un enum.
- Vestuario: 10 prendas dadas de alta en `stock_vestuario` con stock 0.

## Web

- Core: `datasources/repuestos_taller/` (entity, model, contract, factory, Supabase).
- Taller › Repuestos (`/taller/repuestos`), con rejilla de gestión, filtros, ficha lateral y formulario.
  - Repositorio y BLoC registrados a mano en `initializeDependencies()`, sin build_runner.
- Orden de reparación: el formulario de repuesto permite elegir del catálogo (rellena descripción, referencia y precio).
- Almacén: se retira la categoría "Repuestos de Taller" del código.

## Pendiente

- Revisar contra las fotos los repuestos marcados "REVISAR".
- Recuento físico para cargar el stock real (todos empiezan a 0).
- App móvil del jefe de mantenimiento: consulta del catálogo.

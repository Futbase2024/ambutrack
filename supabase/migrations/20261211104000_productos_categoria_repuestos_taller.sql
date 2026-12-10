-- Categoría de producto para repuestos de taller (aplicada el 10/12/2026).
-- Queda sin uso: los repuestos se movieron a trepuestos_taller (ver 20261210184235).
ALTER TYPE categoria_producto_enum ADD VALUE IF NOT EXISTS 'REPUESTOS_TALLER' BEFORE 'OTROS';

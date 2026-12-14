-- Situación laboral del personal: baja en la empresa y fin de contrato.
--
-- `activo` sigue indicando si la persona pertenece a la empresa. Al darla de baja
-- (activo = false) se guarda cuándo y por qué. Las bajas temporales (médica,
-- vacaciones, permisos…) NO van aquí: salen de `ausencias`.

ALTER TABLE public.tpersonal
  ADD COLUMN IF NOT EXISTS fecha_baja_empresa date,
  ADD COLUMN IF NOT EXISTS motivo_baja_empresa text,
  ADD COLUMN IF NOT EXISTS fecha_fin_contrato date;

ALTER TABLE public.tpersonal
  DROP CONSTRAINT IF EXISTS tpersonal_motivo_baja_empresa_check;

ALTER TABLE public.tpersonal
  ADD CONSTRAINT tpersonal_motivo_baja_empresa_check CHECK (
    motivo_baja_empresa IS NULL OR motivo_baja_empresa IN (
      'fin_contrato', 'voluntaria', 'despido', 'excedencia', 'jubilacion', 'incapacidad', 'otro'
    )
  );

COMMENT ON COLUMN public.tpersonal.fecha_baja_empresa IS
  'Fecha en que la persona deja la empresa (solo si activo = false)';
COMMENT ON COLUMN public.tpersonal.motivo_baja_empresa IS
  'Motivo de la baja en la empresa: fin_contrato, voluntaria, despido, excedencia, jubilacion, incapacidad, otro';
COMMENT ON COLUMN public.tpersonal.fecha_fin_contrato IS
  'Fecha prevista de fin del contrato laboral (null = indefinido)';

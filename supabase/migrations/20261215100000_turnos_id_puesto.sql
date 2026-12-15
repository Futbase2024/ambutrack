-- Puesto de trabajo por turno
-- Quien no va en vehículo (jefes de tráfico, administración, coordinación…)
-- puede ocupar un puesto distinto según el día. Si es null, se usa el puesto
-- de su ficha (tpersonal.puesto_trabajo_id).

ALTER TABLE public.turnos
  ADD COLUMN IF NOT EXISTS id_puesto uuid REFERENCES public.tpuestos(id) ON DELETE SET NULL;

COMMENT ON COLUMN public.turnos.id_puesto IS
  'Puesto de trabajo en este turno (solo para categorías sin vehículo). Null = el de la ficha del trabajador.';

CREATE INDEX IF NOT EXISTS idx_turnos_id_puesto ON public.turnos (id_puesto) WHERE id_puesto IS NOT NULL;

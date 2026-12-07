-- 078 · Preferencias de turno del personal (auditoría 3.10)
--
-- Una fila por empleado. La generación automática del cuadrante intenta
-- primero asignar a quien cumple sus preferencias; si nadie las cumple,
-- asigna igualmente (respetando las restricciones legales) y avisa.
--
-- Lectura: el propio empleado y quien puede ver personal.
-- Escritura: admin y jefe de personal.

CREATE TABLE IF NOT EXISTS public.tpreferencias_turno_personal (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  personal_id uuid NOT NULL UNIQUE REFERENCES public.tpersonal(id) ON DELETE CASCADE,
  tipo_turno_preferido text
    CHECK (tipo_turno_preferido IN ('manana', 'tarde', 'noche')),
  dias_semana_preferidos smallint[] NOT NULL DEFAULT '{}'
    CHECK (dias_semana_preferidos <@ ARRAY[1, 2, 3, 4, 5, 6, 7]::smallint[]),
  horas_maximas_semanales integer
    CHECK (horas_maximas_semanales BETWEEN 1 AND 80),
  observaciones text,
  activo boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid DEFAULT auth.uid(),
  updated_by uuid DEFAULT auth.uid()
);

COMMENT ON TABLE public.tpreferencias_turno_personal IS
  'Preferencias de turno por empleado: las usa la generación automática del cuadrante';
COMMENT ON COLUMN public.tpreferencias_turno_personal.dias_semana_preferidos IS
  '1 = lunes … 7 = domingo. Vacío = sin preferencia de días';
COMMENT ON COLUMN public.tpreferencias_turno_personal.horas_maximas_semanales IS
  'Tope personal de horas por semana (puede ser menor que el legal). NULL = sin tope propio';

CREATE TRIGGER trg_tpreferencias_turno_personal_updated_at
  BEFORE UPDATE ON public.tpreferencias_turno_personal
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

ALTER TABLE public.tpreferencias_turno_personal ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.tpreferencias_turno_personal FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.tpreferencias_turno_personal TO authenticated;

CREATE POLICY tpreferencias_turno_personal_select ON public.tpreferencias_turno_personal
  FOR SELECT TO authenticated
  USING (personal_id = (SELECT public.fn_mi_personal_id()) OR (SELECT public.fn_puede_ver_personal()));

CREATE POLICY tpreferencias_turno_personal_insert ON public.tpreferencias_turno_personal
  FOR INSERT TO authenticated
  WITH CHECK ((SELECT public.fn_es_gestor_personal()));

CREATE POLICY tpreferencias_turno_personal_update ON public.tpreferencias_turno_personal
  FOR UPDATE TO authenticated
  USING ((SELECT public.fn_es_gestor_personal()))
  WITH CHECK ((SELECT public.fn_es_gestor_personal()));

CREATE POLICY tpreferencias_turno_personal_delete ON public.tpreferencias_turno_personal
  FOR DELETE TO authenticated
  USING ((SELECT public.fn_es_gestor_personal()));

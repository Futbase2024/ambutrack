-- =====================================================
-- Notificaciones de traslado asignado/desasignado: añadir la fecha a metadata
-- La app pinta el aviso (verde/naranja) con paciente, fecha-hora, origen y destino
-- leyendo metadata. Al desasignar, el conductor ya no puede leer el traslado (RLS),
-- así que la fecha tiene que viajar en la notificación.
--
-- Solo se añade 'fecha' (DD/MM/YYYY) delante de 'rol' en cada jsonb_build_object;
-- el resto de ambas funciones queda igual.
-- =====================================================

do $$
declare
  v_def text;
begin
  -- Asignado: la fila es NEW
  v_def := pg_get_functiondef('public.notificar_traslado_asignado'::regproc);
  if position('''fecha''' in v_def) = 0 then
    v_def := replace(v_def, '''rol'',', '''fecha'', TO_CHAR(NEW.fecha, ''DD/MM/YYYY''), ''rol'',');
    execute v_def;
  end if;

  -- Desasignado: los datos del traslado salen de OLD
  v_def := pg_get_functiondef('public.notificar_traslado_desadjudicado'::regproc);
  if position('''fecha''' in v_def) = 0 then
    v_def := replace(v_def, '''rol'',', '''fecha'', TO_CHAR(OLD.fecha, ''DD/MM/YYYY''), ''rol'',');
    execute v_def;
  end if;
end;
$$;

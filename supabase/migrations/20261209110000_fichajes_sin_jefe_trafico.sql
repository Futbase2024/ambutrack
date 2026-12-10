-- Avisos de fichajes (inicio de turno fuera de base y jornada sin cerrar) son de
-- personal: el jefe de tráfico deja de recibirlos.
do $$
declare
  r record;
  v_def text;
begin
  for r in select * from (values
    ('public.fn_inicios_turno_after_insert()'::regprocedure,
     'u.rol IN (''admin'',''jefe_personal'',''jefe_trafico'',''coordinador'')',
     'u.rol IN (''admin'',''jefe_personal'',''coordinador'')'),
    ('public.fn_vigilar_jornadas_excedidas()'::regprocedure,
     'u.rol IN (''admin'', ''jefe_personal'', ''jefe_trafico'', ''coordinador'')',
     'u.rol IN (''admin'', ''jefe_personal'', ''coordinador'')')
  ) as v(fn, buscar, poner)
  loop
    v_def := pg_get_functiondef(r.fn);
    if position(r.buscar in v_def) = 0 then
      if position(r.poner in v_def) > 0 then
        continue; -- ya aplicada
      end if;
      raise exception 'Fragmento no encontrado en %', r.fn;
    end if;
    execute replace(v_def, r.buscar, r.poner);
  end loop;
end;
$$;

-- Parámetros de la ruta compartida configurables por empresa (minutos enteros)
--   ruta_adelanto_min        30  recogida como mucho N min antes de lo que tocaría yendo directo
--   ruta_margen_retraso_min  15  retraso máximo admitido sobre la cita
--   ruta_parada_min           5  tiempo en cada parada de un paciente sentado
--   ruta_parada_camilla_min  10  tiempo en cada parada de un paciente en camilla

create or replace function public.fn_parametros_por_defecto()
returns jsonb
language sql
immutable
set search_path to 'public'
as $function$
  select jsonb_build_object(
    'oxigeno_umbral_bajo_pct', 25,
    'oxigeno_umbral_medio_pct', 50,
    'ruta_adelanto_min', 30,
    'ruta_margen_retraso_min', 15,
    'ruta_parada_min', 5,
    'ruta_parada_camilla_min', 10
  );
$function$;

create or replace function public.fn_guardar_parametros_empresa(p_parametros jsonb)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_empresa uuid := fn_mi_empresa_id();
  v_clave   text;
  v_nuevos  jsonb;
  v_bajo    integer;
  v_medio   integer;
begin
  if coalesce(fn_rol_en(array['admin']), false) = false then
    raise exception 'Permiso denegado: solo administración' using errcode = '42501';
  end if;
  if p_parametros is null or jsonb_typeof(p_parametros) <> 'object' then
    raise exception 'Parámetros no válidos' using errcode = '22023';
  end if;
  for v_clave in select jsonb_object_keys(p_parametros) loop
    if not (fn_parametros_por_defecto() ? v_clave) then
      raise exception 'Parámetro desconocido: %', v_clave using errcode = '22023';
    end if;
    if jsonb_typeof(p_parametros -> v_clave) <> 'number'
       or (p_parametros ->> v_clave)::numeric <> trunc((p_parametros ->> v_clave)::numeric) then
      raise exception 'El parámetro % debe ser un número entero', v_clave using errcode = '22023';
    end if;
  end loop;

  v_nuevos := fn_parametros_empresa_de(v_empresa) || p_parametros;
  v_bajo := (v_nuevos ->> 'oxigeno_umbral_bajo_pct')::integer;
  v_medio := (v_nuevos ->> 'oxigeno_umbral_medio_pct')::integer;
  if v_bajo < 5 or v_bajo > 90 then
    raise exception 'El umbral de oxígeno bajo debe estar entre 5 y 90 %%' using errcode = '22023';
  end if;
  if v_medio <= v_bajo or v_medio > 95 then
    raise exception 'El umbral de aviso debe ser mayor que el de oxígeno bajo y como mucho 95 %%' using errcode = '22023';
  end if;
  if (v_nuevos ->> 'ruta_adelanto_min')::integer not between 0 and 120 then
    raise exception 'El adelanto máximo de recogida debe estar entre 0 y 120 min' using errcode = '22023';
  end if;
  if (v_nuevos ->> 'ruta_margen_retraso_min')::integer not between 0 and 60 then
    raise exception 'El margen de retraso debe estar entre 0 y 60 min' using errcode = '22023';
  end if;
  if (v_nuevos ->> 'ruta_parada_min')::integer not between 1 and 30 then
    raise exception 'El tiempo de parada debe estar entre 1 y 30 min' using errcode = '22023';
  end if;
  if (v_nuevos ->> 'ruta_parada_camilla_min')::integer not between 1 and 60 then
    raise exception 'El tiempo de parada con camilla debe estar entre 1 y 60 min' using errcode = '22023';
  end if;

  update empresas
     set configuracion = jsonb_set(coalesce(configuracion, '{}'::jsonb), '{parametros}',
                                   coalesce(configuracion -> 'parametros', '{}'::jsonb) || p_parametros),
         updated_at = now()
   where id = v_empresa;
  return fn_parametros_empresa_de(v_empresa);
end;
$function$;

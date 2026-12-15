-- Festivos nacionales y regionales que caen en domingo pasan al lunes.
-- 1. excepciones_calendario.ambito: NACIONAL, REGIONAL o LOCAL (los locales no se mueven).
-- 2. fn_festivo_aplica: única regla para saber si un festivo cae en un día.
-- 3. fn_dias_laborables y fn_importar_cuadrante la usan.

alter table public.excepciones_calendario
  add column if not exists ambito varchar(10) not null default 'NACIONAL';

alter table public.excepciones_calendario
  drop constraint if exists excepciones_calendario_ambito_check;
alter table public.excepciones_calendario
  add constraint excepciones_calendario_ambito_check check (ambito in ('NACIONAL', 'REGIONAL', 'LOCAL'));

comment on column public.excepciones_calendario.ambito is
  'Ámbito del festivo: NACIONAL y REGIONAL pasan al lunes si caen en domingo; LOCAL se queda en su día';

-- Los festivos de municipio ya existentes son locales
update public.excepciones_calendario
   set ambito = 'LOCAL'
 where upper(descripcion) like '%PUERTO REAL%';

-- ¿El festivo (fecha, anual) coincide con el día? Los anuales por día y mes
create or replace function public.fn_festivo_coincide(p_fecha date, p_repetir boolean, p_dia date)
returns boolean
language sql immutable set search_path = public as $$
  select p_fecha = p_dia
      or (coalesce(p_repetir, false)
          and extract(month from p_fecha) = extract(month from p_dia)
          and extract(day from p_fecha) = extract(day from p_dia));
$$;

-- ¿El festivo se disfruta ese día? Nacional/regional en domingo => el lunes siguiente
create or replace function public.fn_festivo_aplica(p_fecha date, p_repetir boolean, p_ambito text, p_dia date)
returns boolean
language sql immutable set search_path = public as $$
  select case
           when upper(coalesce(p_ambito, 'NACIONAL')) in ('NACIONAL', 'REGIONAL') then
             (extract(isodow from p_dia) <> 7 and public.fn_festivo_coincide(p_fecha, p_repetir, p_dia))
             or (extract(isodow from p_dia) = 1 and public.fn_festivo_coincide(p_fecha, p_repetir, p_dia - 1))
           else public.fn_festivo_coincide(p_fecha, p_repetir, p_dia)
         end;
$$;

comment on function public.fn_festivo_aplica(date, boolean, text, date) is
  'Si el festivo cae en el día; los nacionales y regionales que caen en domingo se trasladan al lunes';

-- Días laborables (L-V menos festivos de la empresa) -------------------------
create or replace function public.fn_dias_laborables(p_desde date, p_hasta date, p_empresa_id uuid default null)
returns integer
language sql stable security invoker set search_path = public as $$
  select count(*)::integer
    from generate_series(p_desde, p_hasta, interval '1 day') as g(d)
   where extract(isodow from g.d) < 6
     and not exists (
       select 1 from public.excepciones_calendario e
        where e.activo
          and upper(e.tipo) = 'FESTIVO'
          and e.empresa_id = coalesce(p_empresa_id, (select public.fn_mi_empresa_id()))
          and public.fn_festivo_aplica(e.fecha, e.repetir_anualmente, e.ambito, g.d::date)
     );
$$;

comment on function public.fn_dias_laborables(date, date, uuid) is
  'Días laborables (lunes a viernes sin festivos de la empresa) entre dos fechas, ambas incluidas';

-- Importación del cuadrante: el festivo trasladado al lunes también usa horario de festivo
create or replace function public.fn_importar_cuadrante(
  p_anio int,
  p_mes int,
  p_archivo text,
  p_hoja text,
  p_personal uuid[],
  p_turnos jsonb,
  p_ausencias jsonb,
  p_alias jsonb default '[]'::jsonb
) returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_emp uuid := public.fn_mi_empresa_id();
  v_ini date;
  v_fin date;
  v_id uuid;
  v_turnos int;
  v_ausencias int;
  v_sustituidos int;
begin
  if not public.fn_rol_en(array['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']) then
    raise exception 'No tienes permiso para importar el cuadrante' using errcode = '42501';
  end if;
  if v_emp is null then
    raise exception 'Usuario sin empresa activa' using errcode = '42501';
  end if;
  if p_mes not between 1 and 12 or p_anio not between 2000 and 2100 then
    raise exception 'Mes o año no válidos';
  end if;
  if coalesce(cardinality(p_personal), 0) = 0 then
    raise exception 'La importación no tiene personas';
  end if;

  v_ini := make_date(p_anio, p_mes, 1);
  v_fin := (v_ini + interval '1 month' - interval '1 day')::date;

  -- Validaciones de pertenencia a la empresa
  if exists (select 1 from unnest(p_personal) u(pid)
              left join public.tpersonal tp on tp.id = u.pid and tp.empresa_id = v_emp
             where tp.id is null) then
    raise exception 'Hay personas que no pertenecen a tu empresa';
  end if;

  if exists (select 1 from jsonb_to_recordset(coalesce(p_turnos, '[]')) x(id_personal uuid, fecha date, plantilla_id uuid)
              left join public.plantillas_turnos p on p.id = x.plantilla_id and p.empresa_id = v_emp
             where p.id is null or x.id_personal is null or x.fecha is null
                or not (x.id_personal = any(p_personal)) or x.fecha not between v_ini and v_fin) then
    raise exception 'Hay turnos con plantilla, persona o fecha no válidas';
  end if;

  if exists (select 1 from jsonb_to_recordset(coalesce(p_turnos, '[]')) x(id_vehiculo uuid)
              left join public.tvehiculos v on v.id = x.id_vehiculo and v.empresa_id = v_emp
             where x.id_vehiculo is not null and v.id is null) then
    raise exception 'Hay turnos con un vehículo que no pertenece a tu empresa';
  end if;

  if exists (select 1 from jsonb_to_recordset(coalesce(p_ausencias, '[]'))
                      x(id_personal uuid, id_tipo_ausencia uuid, fecha_inicio date, fecha_fin date)
              left join public.tipos_ausencia t on t.id = x.id_tipo_ausencia and t.empresa_id = v_emp
             where t.id is null or x.id_personal is null or x.fecha_inicio is null or x.fecha_fin is null
                or not (x.id_personal = any(p_personal))
                or x.fecha_inicio < v_ini or x.fecha_fin > v_fin or x.fecha_fin < x.fecha_inicio) then
    raise exception 'Hay ausencias con tipo, persona o fechas no válidas';
  end if;

  insert into public.importaciones_cuadrante (empresa_id, anio, mes, archivo_nombre, hoja, num_personas)
  values (v_emp, p_anio, p_mes, p_archivo, p_hoja, cardinality(p_personal))
  returning id into v_id;

  -- Sustituir turnos de coordinación de esas personas en el mes (los de la app no se tocan)
  update public.turnos t
     set activo = false, sustituido_por_importacion = v_id
   where t.empresa_id = v_emp and t.activo and t.origen = 'cuadrante'
     and t."idPersonal" = any(select u::text from unnest(p_personal) u)
     and ((t."fechaInicio" at time zone 'Europe/Madrid')::date between v_ini and v_fin
          or t.id_importacion in (select i.id from public.importaciones_cuadrante i
                                   where i.empresa_id = v_emp and i.anio = p_anio and i.mes = p_mes and i.id <> v_id));
  get diagnostics v_sustituidos = row_count;

  -- Sustituir ausencias de importaciones anteriores del mismo mes (las registradas a mano no se tocan)
  update public.ausencias a
     set activo = false, sustituido_por_importacion = v_id
   where a.empresa_id = v_emp and a.activo
     and a.id_personal = any(p_personal)
     and a.id_importacion in (select i.id from public.importaciones_cuadrante i
                               where i.empresa_id = v_emp and i.anio = p_anio and i.mes = p_mes and i.id <> v_id);

  insert into public.turnos ("idPersonal", "nombrePersonal", "tipoTurno", "fechaInicio", "fechaFin",
                             "horaInicio", "horaFin", "idVehiculo", origen, validado, activo, empresa_id, id_importacion,
                             id_plantilla_cuadrante)
  select x.id_personal::text,
         upper(trim(tp.nombre || ' ' || coalesce(tp.apellidos, ''))),
         case lower(p.tipo_turno) when 'mañana' then 'manana' when 'manana' then 'manana'
                                  when 'tarde' then 'tarde' when 'noche' then 'noche' else 'personalizado' end,
         -- La celda es el día de salida cuando la plantilla empieza el día anterior (código "6")
         ((x.fecha - case when p.empieza_dia_anterior then 1 else 0 end) + h.ini) at time zone 'Europe/Madrid',
         ((x.fecha - case when p.empieza_dia_anterior then 1 else 0 end
                   + case when h.fin <= h.ini then 1 else 0 end) + h.fin) at time zone 'Europe/Madrid',
         to_char(h.ini, 'HH24:MI'),
         to_char(h.fin, 'HH24:MI'),
         x.id_vehiculo::text,
         'cuadrante', true, true, v_emp, v_id, p.id
    from jsonb_to_recordset(coalesce(p_turnos, '[]')) x(id_personal uuid, fecha date, plantilla_id uuid, id_vehiculo uuid)
    join public.plantillas_turnos p on p.id = x.plantilla_id
    join public.tpersonal tp on tp.id = x.id_personal
    -- Horario de sábado y domingo si la plantilla lo tiene (código "7": 7 a 16)
    -- ¿Sábado, domingo o festivo de la empresa? (calendario: excepciones_calendario tipo FESTIVO)
    cross join lateral (
      select extract(isodow from x.fecha) in (6, 7)
             or exists (select 1 from public.excepciones_calendario ec
                         where ec.empresa_id = v_emp and ec.activo and upper(ec.tipo) = 'FESTIVO'
                           and ec.dotacion_id is null and ec.hospital_id is null and ec.base_id is null
                           and public.fn_festivo_aplica(ec.fecha, ec.repetir_anualmente, ec.ambito, x.fecha)) as especial
    ) dia
    -- Horario especial de la plantilla en esos días (código "7": 7 a 16)
    cross join lateral (
      select case when dia.especial and p.hora_fin_fin_semana is not null
                  then coalesce(p.hora_inicio_fin_semana, p.hora_inicio) else p.hora_inicio end as ini,
             case when dia.especial and p.hora_fin_fin_semana is not null
                  then p.hora_fin_fin_semana else p.hora_fin end as fin
    ) h;
  get diagnostics v_turnos = row_count;

  insert into public.ausencias (id_personal, id_tipo_ausencia, fecha_inicio, fecha_fin, motivo, estado,
                                fecha_aprobacion, activo, empresa_id, id_importacion, anio_imputacion)
  select x.id_personal, x.id_tipo_ausencia,
         x.fecha_inicio::timestamp at time zone 'UTC',
         x.fecha_fin::timestamp at time zone 'UTC',
         'Importado del cuadrante', 'Aprobada', now(), true, v_emp, v_id, x.anio_imputacion
    from jsonb_to_recordset(coalesce(p_ausencias, '[]'))
         x(id_personal uuid, id_tipo_ausencia uuid, fecha_inicio date, fecha_fin date, anio_imputacion int);
  get diagnostics v_ausencias = row_count;

  -- Recordar alias de nombres para el mes siguiente
  insert into public.personal_alias_importacion (empresa_id, alias_normalizado, id_personal)
  select v_emp, upper(trim(x.alias)), x.id_personal
    from jsonb_to_recordset(coalesce(p_alias, '[]')) x(alias text, id_personal uuid)
    join public.tpersonal tp on tp.id = x.id_personal and tp.empresa_id = v_emp
   where coalesce(trim(x.alias), '') <> ''
  on conflict (empresa_id, alias_normalizado)
  do update set id_personal = excluded.id_personal, updated_at = now();

  update public.importaciones_cuadrante
     set num_turnos = v_turnos, num_ausencias = v_ausencias, num_turnos_sustituidos = v_sustituidos
   where id = v_id;

  return jsonb_build_object('id', v_id, 'turnos', v_turnos, 'ausencias', v_ausencias,
                            'turnos_sustituidos', v_sustituidos);
end;
$function$;

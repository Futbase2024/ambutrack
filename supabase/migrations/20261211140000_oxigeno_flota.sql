-- Estado de oxígeno de toda la flota de la empresa: una fila por botella
-- (línea de dotación × posición) con su última lectura. Misma lógica que
-- fn_estado_oxigeno(p_vehiculo_id), pero para todos los vehículos activos.

create or replace function public.fn_estado_oxigeno_flota()
returns table (
  vehiculo_id uuid,
  matricula text,
  numero_interno text,
  stock_vehiculo_id uuid,
  producto_id uuid,
  producto_nombre text,
  posicion integer,
  nivel_pct integer,
  registrado_at timestamptz,
  registrado_por_nombre text
)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
#variable_conflict use_column
begin
  if auth.uid() is null or fn_rol_actual() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  return query
  select v.id, v.matricula::text, v.numero_interno::text,
         sv.id, p.id, upper(p.nombre)::text, g.pos::integer, l.nivel_pct::integer, l.created_at,
         coalesce(
           (select nullif(upper(btrim(coalesce(tp.nombre, '') || ' ' || coalesce(tp.apellidos, ''))), '')
              from tpersonal tp where tp.usuario_id = l.registrado_por limit 1),
           (select nullif(upper(btrim(coalesce(u.nombre, '') || ' ' || coalesce(u.apellidos, ''))), '')
              from usuarios u where u.id = l.registrado_por)
         )::text
    from tvehiculos v
    join stock_vehiculo sv on sv.vehiculo_id = v.id
    join productos p on p.id = sv.producto_id
    cross join lateral generate_series(1, least(greatest(sv.cantidad_actual, 1), 20)) as g(pos)
    left join lateral (
      select lo.nivel_pct, lo.created_at, lo.registrado_por
        from lecturas_oxigeno lo
       where lo.stock_vehiculo_id = sv.id and lo.posicion = g.pos
       order by lo.created_at desc
       limit 1
    ) l on true
   where v.empresa_id = (select fn_mi_empresa_id())
     and coalesce(v.activo, true)
     and not sv.excluido
     and p.categoria::text = 'GASES_MEDICINALES'
     and p.nombre ilike 'BOTELLA%'
   order by v.matricula, p.nombre, sv.id, g.pos;
end;
$$;

revoke all on function public.fn_estado_oxigeno_flota() from public, anon;
grant execute on function public.fn_estado_oxigeno_flota() to authenticated;

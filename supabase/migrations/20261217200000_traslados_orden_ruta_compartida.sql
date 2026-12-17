-- Ruta compartida: orden de paradas de un conductor que lleva a varios pacientes a la vez
--
-- Cada traslado tiene dos paradas (recoger y dejar). ruta_orden_recogida y
-- ruta_orden_entrega indican su posición (1, 2, 3…) en la ruta aceptada por
-- coordinación. null = sin ruta compartida (se hace como siempre).

alter table public.traslados
  add column if not exists ruta_orden_recogida smallint,
  add column if not exists ruta_orden_entrega smallint;

alter table public.traslados
  drop constraint if exists traslados_ruta_orden_chk;
alter table public.traslados
  add constraint traslados_ruta_orden_chk check (
    (ruta_orden_recogida is null and ruta_orden_entrega is null)
    or (ruta_orden_recogida >= 1 and ruta_orden_entrega > ruta_orden_recogida)
  );

comment on column public.traslados.ruta_orden_recogida is
  'Posición de la parada de recogida en la ruta compartida del conductor (null = sin ruta)';
comment on column public.traslados.ruta_orden_entrega is
  'Posición de la parada de entrega en la ruta compartida del conductor (null = sin ruta)';

-- Guarda el orden de varios traslados en una sola operación.
-- p_paradas: [{"id": uuid, "recogida": 1, "entrega": 3}, …]
-- p_quitar: ids a los que se les quita el orden (p. ej. los que salen de la ruta)
-- SECURITY INVOKER: se aplican las políticas RLS de traslados (multiempresa).
create or replace function public.fn_guardar_ruta_compartida(
  p_paradas jsonb,
  p_quitar uuid[] default '{}'
)
returns integer
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_filas integer := 0;
  v_n integer;
begin
  update traslados
     set ruta_orden_recogida = null,
         ruta_orden_entrega = null
   where id = any(p_quitar);

  update traslados t
     set ruta_orden_recogida = (p->>'recogida')::smallint,
         ruta_orden_entrega = (p->>'entrega')::smallint
    from jsonb_array_elements(p_paradas) p
   where t.id = (p->>'id')::uuid;
  get diagnostics v_n = row_count;
  v_filas := v_n;

  if v_filas <> jsonb_array_length(p_paradas) then
    raise exception 'Solo se han podido actualizar % de % traslados', v_filas, jsonb_array_length(p_paradas);
  end if;
  return v_filas;
end;
$$;

revoke execute on function public.fn_guardar_ruta_compartida(jsonb, uuid[]) from public, anon;
grant execute on function public.fn_guardar_ruta_compartida(jsonb, uuid[]) to authenticated;

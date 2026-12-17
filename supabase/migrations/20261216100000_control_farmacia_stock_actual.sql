-- Control de farmacia: stock actual del almacén de TODOS los productos (columna "Ahora" de la revisión),
-- también los que aún no están en la hoja de control (primera importación).
create or replace function public.fn_farmacia_stock_actual(p_almacen_id uuid default null)
returns table (producto_id uuid, cantidad integer)
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
declare
  v_almacen uuid;
begin
  if coalesce(fn_rol_en(array['admin', 'responsable_farmacia']), false) = false then
    raise exception 'Permiso denegado: solo farmacia o administración' using errcode = '42501';
  end if;
  v_almacen := fn_farmacia_almacen(p_almacen_id);
  return query
  select s.id_producto, coalesce(sum(s.cantidad_actual), 0)::integer
    from stock s
   where s.id_almacen = v_almacen and s.activo and s.numero_serie is null
   group by s.id_producto;
end;
$function$;

revoke all on function public.fn_farmacia_stock_actual(uuid) from public, anon;
grant execute on function public.fn_farmacia_stock_actual(uuid) to authenticated;

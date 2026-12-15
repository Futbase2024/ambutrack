-- =============================================================================
-- Importación del cuadrante: borrar del historial una importación deshecha
-- Las aplicadas no se pueden borrar (hay que deshacerlas antes).
-- Los turnos y ausencias que creó ya están inactivos: solo se suelta la referencia.
-- =============================================================================

create or replace function public.fn_eliminar_importacion_cuadrante(p_importacion_id uuid)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_emp uuid := public.fn_mi_empresa_id();
  v_imp public.importaciones_cuadrante;
begin
  if not public.fn_rol_en(array['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']) then
    raise exception 'No tienes permiso para borrar importaciones' using errcode = '42501';
  end if;

  select * into v_imp from public.importaciones_cuadrante
   where id = p_importacion_id and empresa_id = v_emp
   for update;

  if v_imp.id is null then
    raise exception 'Importación no encontrada';
  end if;
  if v_imp.estado <> 'deshecha' then
    raise exception 'Solo se pueden borrar importaciones deshechas: deshazla primero';
  end if;

  update public.turnos set id_importacion = null
   where id_importacion = v_imp.id and empresa_id = v_emp;
  update public.turnos set sustituido_por_importacion = null
   where sustituido_por_importacion = v_imp.id and empresa_id = v_emp;
  update public.ausencias set id_importacion = null
   where id_importacion = v_imp.id and empresa_id = v_emp;
  update public.ausencias set sustituido_por_importacion = null
   where sustituido_por_importacion = v_imp.id and empresa_id = v_emp;

  delete from public.importaciones_cuadrante where id = v_imp.id;
end;
$function$;

revoke all on function public.fn_eliminar_importacion_cuadrante(uuid) from public, anon;
grant execute on function public.fn_eliminar_importacion_cuadrante(uuid) to authenticated;

-- =====================================================
-- MULTIEMPRESA · Fase 5: alta de empresa (solo superadmin)
-- Crea la empresa y le copia los catálogos base de otra empresa (por defecto Barbate).
-- No copia datos propios de cada empresa: bases, contratos, centros, facultativos,
-- talleres, proveedores, personal, vehículos...
-- =====================================================
create or replace function public.fn_alta_empresa(
  p_nombre text,
  p_cif text default null,
  p_email text default null,
  p_telefono text default null,
  p_direccion text default null,
  p_copiar_catalogos_de uuid default '00000000-0000-0000-0000-000000000001')
returns uuid
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_id uuid := gen_random_uuid();
  v_nombre text := nullif(trim(p_nombre), '');
  t text;
begin
  if not public.fn_es_superadmin() then
    raise exception 'Solo un superadmin puede dar de alta empresas' using errcode = '42501';
  end if;
  if v_nombre is null then
    raise exception 'El nombre de la empresa es obligatorio' using errcode = '22023';
  end if;
  if exists (select 1 from public.empresas where lower(nombre) = lower(v_nombre)) then
    raise exception 'Ya existe una empresa con ese nombre' using errcode = '23505';
  end if;

  insert into public.empresas (id, nombre, cif, email, telefono, direccion, activo)
  values (v_id, v_nombre, nullif(trim(p_cif), ''), nullif(trim(p_email), ''),
          nullif(trim(p_telefono), ''), nullif(trim(p_direccion), ''), true);
  insert into public.tempresas (id, nombre, activo) values (v_id, v_nombre, true);

  if p_copiar_catalogos_de is not null then
    foreach t in array array['tmotivos_traslado', 'tmotivos_cancelacion', 'tmotivos_incidencia_traslado',
      'ttipos_traslado', 'ttipos_paciente', 'plantillas_turnos', 'tipos_ausencia', 'tpuestos', 'tcategorias',
      'tcontratos', 'tsit_laboral', 'plantilla_checklist_vehiculo', 'plantilla_checklist_inicio_turno']
    loop
      perform public.fn_copiar_catalogo(t, p_copiar_catalogos_de, v_id);
    end loop;
    perform public.fn_copiar_catalogo_con_hijos('plantillas_equipamiento', 'plantilla_equipamiento_items',
      'plantilla_id', p_copiar_catalogos_de, v_id);
  end if;

  return v_id;
end;
$$;
revoke all on function public.fn_alta_empresa(text, text, text, text, text, uuid) from public, anon;
grant execute on function public.fn_alta_empresa(text, text, text, text, text, uuid) to authenticated;

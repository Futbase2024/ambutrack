-- =====================================================
-- MULTIEMPRESA · Fase 2 (RR. HH. y cuadrante) + Fase 3 (flota, taller y almacén)
-- Plan: docs/plans/multiempresa.md · Patrón: ver 20261204190000_multiempresa_fase0_fase1.sql
-- =====================================================

-- -----------------------------------------------------
-- 1. Utilidades: varios padres en cascada
-- -----------------------------------------------------

-- BEFORE INSERT: empresa_id del primer padre resoluble (args: tabla1, fk1, tabla2, fk2, ...) o del usuario
create or replace function public.fn_set_empresa_id()
returns trigger
language plpgsql security definer
set search_path to 'public'
as $$
declare
  i integer := 0;
  v_valor text;
  v_empresa uuid;
begin
  if new.empresa_id is not null then
    return new;
  end if;
  while i + 1 < tg_nargs and v_empresa is null loop
    v_valor := to_jsonb(new) ->> tg_argv[i + 1];
    if v_valor is not null then
      execute format('select empresa_id from public.%I where id = $1::uuid', tg_argv[i])
        into v_empresa using v_valor;
    end if;
    i := i + 2;
  end loop;
  new.empresa_id := coalesce(v_empresa, public.fn_mi_empresa_id());
  return new;
end;
$$;

drop function if exists public.fn_mt_preparar_tabla(text, text, text);
create or replace function public.fn_mt_preparar_tabla(p_tabla text, variadic p_padres text[] default '{}')
returns void
language plpgsql
set search_path to 'public'
as $$
declare
  v_args text;
begin
  execute format('alter table public.%I add column if not exists empresa_id uuid', p_tabla);
  execute format('create index if not exists %I on public.%I (empresa_id)', 'idx_' || p_tabla || '_empresa', p_tabla);
  execute format('drop trigger if exists trg_00_empresa on public.%I', p_tabla);
  select string_agg(quote_literal(x), ', ') into v_args from unnest(p_padres) as x;
  execute format('create trigger trg_00_empresa before insert on public.%I
                  for each row execute function public.fn_set_empresa_id(%s)', p_tabla, coalesce(v_args, ''));
end;
$$;

-- Backfill: empresa del primer padre resoluble; lo que quede → Barbate
create or replace function public.fn_mt_backfill(p_tabla text, variadic p_padres text[] default '{}')
returns void
language plpgsql
set search_path to 'public'
as $$
declare
  i integer := 1;
begin
  while i < coalesce(array_length(p_padres, 1), 0) loop
    execute format('update public.%I h set empresa_id = p.empresa_id from public.%I p
                     where p.id::text = h.%I::text and h.empresa_id is null',
                   p_tabla, p_padres[i], p_padres[i + 1]);
    i := i + 2;
  end loop;
  execute format('update public.%I set empresa_id = %L where empresa_id is null',
                 p_tabla, '00000000-0000-0000-0000-000000000001');
end;
$$;

-- UNIQUE (col) global → UNIQUE (empresa_id, col)
create or replace function public.fn_mt_unique_por_empresa(p_tabla text, p_columna text)
returns void
language plpgsql
set search_path to 'public'
as $$
declare
  v_con text;
begin
  for v_con in
    select conname from pg_constraint
     where conrelid = ('public.' || p_tabla)::regclass and contype = 'u'
       and pg_get_constraintdef(oid) = format('UNIQUE (%s)', p_columna)
  loop
    execute format('alter table public.%I drop constraint %I', p_tabla, v_con);
  end loop;
  execute format('alter table public.%I add constraint %I unique (empresa_id, %I)',
                 p_tabla, p_tabla || '_empresa_' || p_columna || '_key', p_columna);
end;
$$;

-- Copia un catálogo con sus filas hijas (p. ej. plantilla + ítems)
create or replace function public.fn_copiar_catalogo_con_hijos(
  p_tabla text, p_hija text, p_fk text, p_origen uuid, p_destino uuid)
returns integer
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_cols text;
  v_cols_h text;
  r record;
  v_nuevo uuid;
  v_n integer := 0;
begin
  select string_agg(quote_ident(column_name), ', ' order by ordinal_position) into v_cols
    from information_schema.columns
   where table_schema = 'public' and table_name = p_tabla and is_generated = 'NEVER'
     and column_name not in ('id', 'empresa_id', 'created_at', 'updated_at');
  select string_agg(quote_ident(column_name), ', ' order by ordinal_position) into v_cols_h
    from information_schema.columns
   where table_schema = 'public' and table_name = p_hija and is_generated = 'NEVER'
     and column_name not in ('id', 'empresa_id', 'created_at', 'updated_at', p_fk);
  for r in execute format('select id from public.%I where empresa_id = $1', p_tabla) using p_origen loop
    execute format('insert into public.%I (%s, empresa_id) select %s, $2 from public.%I where id = $1 returning id',
                   p_tabla, v_cols, v_cols, p_tabla)
      into v_nuevo using r.id, p_destino;
    execute format('insert into public.%I (%s, %I, empresa_id) select %s, $2, $3 from public.%I where %I = $1',
                   p_hija, v_cols_h, p_fk, v_cols_h, p_hija, p_fk)
      using r.id, v_nuevo, p_destino;
    v_n := v_n + 1;
  end loop;
  return v_n;
end;
$$;

revoke all on function public.fn_mt_preparar_tabla(text, text[]) from public, anon, authenticated;
revoke all on function public.fn_mt_backfill(text, text[]) from public, anon, authenticated;
revoke all on function public.fn_mt_unique_por_empresa(text, text) from public, anon, authenticated;
revoke all on function public.fn_copiar_catalogo_con_hijos(text, text, text, uuid, uuid) from public, anon, authenticated;

-- -----------------------------------------------------
-- 2. Tablas (en orden: padres antes que hijas)
-- -----------------------------------------------------
create temp table _mt_specs (orden serial, tabla text, padres text[]) on commit drop;
insert into _mt_specs (tabla, padres) values
  -- Fase 2 · RR. HH. y cuadrante
  ('bases', '{}'),
  ('contratos', '{}'),
  ('plantillas_turnos', '{}'),
  ('dotaciones', '{bases,base_id,contratos,contrato_id}'),
  ('cuadrante_asignaciones', '{tpersonal,id_personal,tvehiculos,id_vehiculo,bases,id_base}'),
  ('asignaciones_vehiculos_turnos', '{tvehiculos,vehiculo_id}'),
  ('turnos_personal_vehiculos', '{turnos,turno_personal_id}'),
  ('excepciones_calendario', '{bases,base_id,dotaciones,dotacion_id}'),
  ('tpreferencias_turno_personal', '{tpersonal,personal_id}'),
  ('tipos_ausencia', '{}'),
  ('ausencias', '{tpersonal,id_personal}'),
  ('vacaciones', '{tpersonal,id_personal}'),
  ('control_horario_acciones', '{registros_horarios,registro_id,tpersonal,personal_id}'),
  ('stock_vestuario', '{}'),
  ('vestuario', '{tpersonal,personal_id}'),
  ('tallas_personal', '{tpersonal,personal_id}'),
  ('solicitudes_vestuario', '{tpersonal,personal_id}'),
  ('equipamiento_personal', '{tpersonal,personal_id}'),
  ('historial_medico', '{tpersonal,personal_id}'),
  ('cursos', '{}'),
  ('certificaciones', '{}'),
  ('formacion_personal', '{tpersonal,personal_id}'),
  ('tdocumentos_personal', '{tpersonal,personal_id}'),
  ('tevaluaciones_desempeno', '{tpersonal,personal_id}'),
  ('tpuestos', '{}'),
  ('tcategorias', '{}'),
  ('tcontratos', '{}'),
  ('tsit_laboral', '{}'),
  ('tprotocolos_normativas', '{}'),
  ('usuario_roles', '{usuarios,user_id}'),
  -- Fase 3 · Flota
  ('thistorial_ubicaciones', '{tvehiculos,vehiculo_id}'),
  ('tmantenimientos', '{tvehiculos,vehiculo_id}'),
  ('taverias', '{tvehiculos,vehiculo_id}'),
  ('titv_revisiones', '{tvehiculos,vehiculo_id}'),
  ('tconsumo_combustible', '{tvehiculos,vehiculo_id}'),
  ('tequipamiento_vehiculo', '{tvehiculos,vehiculo_id}'),
  ('tdocumentos_vehiculo', '{tvehiculos,vehiculo_id}'),
  ('ambutrack_documentacion_vehiculos', '{tvehiculos,vehiculo_id}'),
  ('incidencias_vehiculos', '{tvehiculos,vehiculo_id}'),
  ('incidencias', '{tvehiculos,vehiculo_id}'),
  ('checklists_vehiculo', '{tvehiculos,vehiculo_id}'),
  ('items_checklist_vehiculo', '{checklists_vehiculo,checklist_id}'),
  ('talertas_mantenimiento', '{tvehiculos,vehiculo_id}'),
  ('revisiones_mensuales', '{tvehiculos,vehiculo_id}'),
  ('items_revision', '{revisiones_mensuales,revision_id}'),
  ('mantenimiento_electromedicina', '{tvehiculos,id_vehiculo}'),
  ('plantilla_checklist_vehiculo', '{}'),
  ('plantilla_checklist_inicio_turno', '{}'),
  ('plantillas_equipamiento', '{}'),
  ('plantilla_equipamiento_items', '{plantillas_equipamiento,plantilla_id}'),
  ('stock_vehiculo', '{tvehiculos,vehiculo_id}'),
  ('alertas_stock', '{tvehiculos,vehiculo_id}'),
  -- Fase 3 · Taller
  ('ttalleres', '{}'),
  ('tproveedores_taller', '{}'),
  ('tordenes_reparacion', '{tvehiculos,vehiculo_id}'),
  ('trepuestos_orden', '{tordenes_reparacion,orden_id}'),
  -- Fase 3 · Almacén
  ('proveedores', '{}'),
  ('almacenes', '{tvehiculos,id_vehiculo}'),
  ('stock', '{almacenes,id_almacen}'),
  ('movimientos_stock', '{tvehiculos,vehiculo_id,almacenes,id_almacen_origen,almacenes,id_almacen_destino}'),
  ('stock_almacen', '{}'),
  ('transferencias_stock', '{}'),
  ('entradas_almacen', '{}'),
  ('detalle_entradas_almacen', '{entradas_almacen,entrada_id}');

-- 2.1 Columnas, índices y triggers
do $$
declare
  s record;
begin
  for s in select * from _mt_specs order by orden loop
    perform public.fn_mt_preparar_tabla(s.tabla, variadic s.padres);
  end loop;
end;
$$;

-- 2.2 Backfill sin triggers de usuario (no auditar ni notificar)
do $$
declare
  s record;
begin
  for s in select * from _mt_specs order by orden loop
    execute format('alter table public.%I disable trigger user', s.tabla);
  end loop;
  for s in select * from _mt_specs order by orden loop
    perform public.fn_mt_backfill(s.tabla, variadic s.padres);
  end loop;
  for s in select * from _mt_specs order by orden loop
    execute format('alter table public.%I enable trigger user', s.tabla);
  end loop;
end;
$$;

-- 2.3 UNIQUE por empresa en catálogos
select public.fn_mt_unique_por_empresa(t, c) from (values
  ('contratos', 'codigo'), ('certificaciones', 'codigo'), ('tpuestos', 'nombre'), ('tcategorias', 'nombre'),
  ('tcontratos', 'nombre'), ('tsit_laboral', 'codigo'), ('proveedores', 'codigo'), ('almacenes', 'codigo')
) as v(t, c);

-- 2.4 NOT NULL + FK + RLS restrictiva
do $$
declare
  s record;
begin
  for s in select * from _mt_specs order by orden loop
    perform public.fn_mt_cerrar_tabla(s.tabla);
  end loop;
end;
$$;

-- -----------------------------------------------------
-- 3. Empresa DEMO: catálogos y plantillas propias
-- -----------------------------------------------------
select public.fn_copiar_catalogo(t, '00000000-0000-0000-0000-000000000001', 'de000000-0000-4000-8000-000000000001')
  from unnest(array['plantillas_turnos', 'tipos_ausencia', 'tpuestos', 'tcategorias', 'tcontratos', 'tsit_laboral',
                    'plantilla_checklist_vehiculo', 'plantilla_checklist_inicio_turno']) as t;

select public.fn_copiar_catalogo_con_hijos('plantillas_equipamiento', 'plantilla_equipamiento_items', 'plantilla_id',
  '00000000-0000-0000-0000-000000000001', 'de000000-0000-4000-8000-000000000001');

-- El stock del vehículo demo apuntaba a ítems de la plantilla de Barbate: se rehace con la suya
delete from public.stock_vehiculo
 where vehiculo_id = 'de000000-0000-4000-8000-000000000004'
   and plantilla_item_id in (select id from public.plantilla_equipamiento_items
                              where empresa_id = '00000000-0000-0000-0000-000000000001');
select public.fn_aplicar_plantillas_equipamiento(null, 'de000000-0000-4000-8000-000000000004', null);

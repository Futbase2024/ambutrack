-- =====================================================================
-- Rol "mecanico" (antes "tecnico" = técnico de taller)
-- Plan: docs/plans/taller_jefe_mantenimiento_y_mecanico.md (Fase 0)
--
-- 1. Renombra el rol tecnico -> mecanico (roles, usuarios, CHECK).
-- 2. Políticas RLS y funciones: 'tecnico' -> 'mecanico'.
-- 3. El mecánico pierde el almacén sanitario (es de responsable_farmacia).
-- =====================================================================

-- 1. Datos ------------------------------------------------------------
alter table public.usuarios drop constraint usuarios_rol_check;

update public.usuarios set rol = 'mecanico' where rol = 'tecnico';
update public.roles set nombre = 'mecanico' where nombre = 'tecnico';

alter table public.usuarios add constraint usuarios_rol_check check (rol = any (array[
  'admin', 'administrativo', 'conductor', 'coordinador', 'jefe_mantenimiento', 'jefe_personal',
  'jefe_trafico', 'mecanico', 'operador', 'responsable_farmacia', 'sanitario'
]));

-- 2-3. Políticas RLS -------------------------------------------------
do $$
declare
  p record;
  v_sanitarias text[] := array[
    'almacenes', 'detalle_entradas_almacen', 'entradas_almacen', 'movimientos_stock', 'productos',
    'proveedores', 'solicitudes_reposicion', 'stock', 'stock_vehiculo', 'stock_vestuario', 'transferencias_stock'
  ];
  v_qual text;
  v_check text;
  v_sql text;
begin
  for p in
    select schemaname, tablename, policyname, qual, with_check
      from pg_policies
     where qual like '%''tecnico''%' or with_check like '%''tecnico''%'
  loop
    if p.tablename = any (v_sanitarias) then
      v_qual := replace(p.qual, ', ''tecnico''::text', '');
      v_check := replace(p.with_check, ', ''tecnico''::text', '');
    else
      v_qual := replace(p.qual, '''tecnico''::text', '''mecanico''::text');
      v_check := replace(p.with_check, '''tecnico''::text', '''mecanico''::text');
    end if;

    v_sql := format('alter policy %I on %I.%I', p.policyname, p.schemaname, p.tablename);
    if v_qual is not null then
      v_sql := v_sql || ' using (' || v_qual || ')';
    end if;
    if v_check is not null then
      v_sql := v_sql || ' with check (' || v_check || ')';
    end if;
    execute v_sql;
  end loop;

  if exists (select 1 from pg_policies where qual like '%''tecnico''%' or with_check like '%''tecnico''%') then
    raise exception 'Quedan políticas con el rol tecnico';
  end if;
end $$;

-- 2-3. Funciones -----------------------------------------------------
do $$
declare
  f record;
  v_def text;
begin
  for f in
    select p.oid, p.proname
      from pg_proc p
     where p.pronamespace = 'public'::regnamespace and p.prosrc like '%''tecnico''%'
  loop
    v_def := pg_get_functiondef(f.oid);
    -- Almacén sanitario: se quita el rol
    if f.proname in ('fn_consumir_material_servicio', 'fn_sv_exigir_almacen',
                     'fn_editar_lote_vehiculo', 'fn_registrar_lote_vehiculo') then
      v_def := replace(v_def, '''responsable_farmacia'', ''tecnico''', '''responsable_farmacia''');
    end if;
    -- fn_historial_registro: stock / productos / proveedores
    v_def := replace(v_def, '''responsable_farmacia'',''tecnico'']', '''responsable_farmacia'']');
    -- Resto: se renombra
    v_def := replace(v_def, '''tecnico''', '''mecanico''');
    execute v_def;
  end loop;

  if exists (select 1 from pg_proc where pronamespace = 'public'::regnamespace and prosrc like '%''tecnico''%') then
    raise exception 'Quedan funciones con el rol tecnico';
  end if;
end $$;

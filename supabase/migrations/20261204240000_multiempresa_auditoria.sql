-- =====================================================
-- MULTIEMPRESA · Fase 6: auditoría permanente del aislamiento
--
--   select * from fn_auditar_multiempresa();      -- debe devolver 0 filas
--   select fn_probar_fugas_multiempresa();         -- debe devolver 'OK ...'
--
-- Si se crea una tabla de negocio nueva, debe nacer con:
--   select fn_mt_preparar_tabla('tabla'[, 'padre', 'fk' ...]); ... select fn_mt_cerrar_tabla('tabla');
-- o añadirse a la lista de excepciones de abajo si es global / por usuario / de sistema.
-- =====================================================

create or replace function public.fn_auditar_multiempresa()
returns table (tabla text, problema text)
language sql stable security definer
set search_path to 'public'
as $$
  with excepciones(t) as (values
    -- Globales (compartidas entre empresas)
    ('tcomunidades'), ('tprovincias'), ('tpoblaciones'), ('tespecialidades'), ('tipos_vehiculo'),
    ('tcategorias_vehiculo'), ('categorias_equipamiento'), ('equipamiento_reglamentario_vehiculo'),
    ('productos'), ('ambutrack_tipos_documento_vehiculo'), ('roles'),
    -- Por usuario (RLS por auth.uid())
    ('user_grid_preferences'), ('dispositivos_push'), ('ambutrack_alertas_caducidad_vistas'),
    ('ambutrack_alertas_umbrales_config'),
    -- Sistema / plataforma
    ('empresas'), ('tempresas'), ('login_intentos'), ('cron_job_logs'), ('plataforma_superadmins')
  ),
  tablas as (
    select c.relname::text as t, c.relrowsecurity as rls
      from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
  )
  select t, 'RLS desactivada' from tablas where not rls
  union all
  select t, 'sin columna empresa_id y no está en excepciones'
    from tablas
   where t not in (select t from excepciones)
     and not exists (select 1 from information_schema.columns c
                      where c.table_schema = 'public' and c.table_name = tablas.t and c.column_name = 'empresa_id')
  union all
  select t, 'sin política restrictiva p_empresa'
    from tablas
   where t not in (select t from excepciones)
     and exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = tablas.t and c.column_name = 'empresa_id')
     and not exists (select 1 from pg_policies p
                      where p.schemaname = 'public' and p.tablename = tablas.t
                        and p.policyname = 'p_empresa' and p.permissive = 'RESTRICTIVE')
  union all
  select t, 'sin trigger trg_00_empresa (empresa_id no se rellena al insertar)'
    from tablas
   where t not in (select t from excepciones) and t not in ('usuarios', 'audit_log')
     and exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = tablas.t and c.column_name = 'empresa_id')
     and not exists (select 1 from pg_trigger g
                      where g.tgrelid = ('public.' || tablas.t)::regclass and g.tgname = 'trg_00_empresa')
  union all
  select p.proname::text, 'RPC SECURITY DEFINER sin control de empresa (revisar)'
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.prosecdef
     and pg_get_function_result(p.oid) <> 'trigger'
     and has_function_privilege('authenticated', p.oid, 'execute')
     and p.prosrc !~* '(empresa|auth\.uid\(\)|fn_mi_personal_id|fn_rol|is_admin|is_manager|fn_es_|fn_puede|fn_exigir)'
$$;
revoke all on function public.fn_auditar_multiempresa() from public, anon, authenticated;

-- Suplanta a cada usuario activo y cuenta filas visibles de otra empresa en todas las tablas con empresa_id
create or replace function public.fn_probar_fugas_multiempresa()
returns text
language plpgsql
set search_path to 'public'
as $$
declare
  u record;
  t record;
  n integer;
  v_emp uuid;
  v_fugas integer := 0;
  v_detalle text := '';
  v_usuarios integer := 0;
  v_tablas integer := 0;
begin
  for u in select id, email from public.usuarios where activo loop
    v_usuarios := v_usuarios + 1;
    select empresa_id into v_emp from public.usuarios where id = u.id;
    perform set_config('request.jwt.claims', json_build_object('sub', u.id, 'role', 'authenticated')::text, true);
    execute 'set local role authenticated';
    v_tablas := 0;
    for t in
      select c.table_name from information_schema.columns c
        join information_schema.tables x on x.table_schema = c.table_schema and x.table_name = c.table_name
       where c.table_schema = 'public' and c.column_name = 'empresa_id' and x.table_type = 'BASE TABLE'
    loop
      v_tablas := v_tablas + 1;
      execute format('select count(*) from public.%I where empresa_id is distinct from $1', t.table_name)
        into n using v_emp;
      if n > 0 then
        v_fugas := v_fugas + n;
        v_detalle := v_detalle || format(' [%s ve %s filas ajenas en %s]', u.email, n, t.table_name);
      end if;
    end loop;
    execute 'reset role';
  end loop;
  perform set_config('request.jwt.claims', '', true);
  if v_fugas = 0 then
    return format('OK: %s usuarios x %s tablas, 0 filas de otra empresa', v_usuarios, v_tablas);
  end if;
  return format('FUGAS: %s filas.%s', v_fugas, v_detalle);
end;
$$;
revoke all on function public.fn_probar_fugas_multiempresa() from public, anon, authenticated;

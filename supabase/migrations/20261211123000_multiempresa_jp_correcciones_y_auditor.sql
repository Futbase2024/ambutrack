-- jp_correcciones_fichaje: patrón multiempresa completo
drop policy if exists p_empresa on public.jp_correcciones_fichaje;
create policy p_empresa on public.jp_correcciones_fichaje as restrictive for all
  using (empresa_id = (select public.fn_mi_empresa_id()));
drop trigger if exists trg_00_empresa on public.jp_correcciones_fichaje;
create trigger trg_00_empresa before insert on public.jp_correcciones_fichaje
  for each row execute function public.fn_set_empresa_id('tpersonal', 'personal_id');

-- Auditor: las RPC que delegan en funciones internas con control (fn_*_exigir*, fn_sv_*_interno) no son hallazgos
create or replace function public.fn_auditar_multiempresa()
returns table(tabla text, problema text)
language sql
stable security definer
set search_path to 'public'
as $function$
  with excepciones(t) as (values
    ('tcomunidades'), ('tprovincias'), ('tpoblaciones'), ('tespecialidades'), ('tipos_vehiculo'),
    ('tcategorias_vehiculo'), ('categorias_equipamiento'), ('equipamiento_reglamentario_vehiculo'),
    ('productos'), ('ambutrack_tipos_documento_vehiculo'), ('roles'),
    ('user_grid_preferences'), ('dispositivos_push'), ('ambutrack_alertas_caducidad_vistas'),
    ('ambutrack_alertas_umbrales_config'),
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
     and p.prosrc !~* '(empresa|auth\.uid\(\)|fn_mi_personal_id|fn_rol|is_admin|is_manager|fn_es_|fn_puede|fn_exigir|fn_\w*_exigir\w*|fn_sv_\w+_interno|\mrol\M|get_current_user_role)'
$function$;

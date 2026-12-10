-- Multirol: un usuario puede tener varios roles.
--   - usuarios.rol sigue siendo el ROL PRINCIPAL (compatibilidad).
--   - usuario_roles (ya existente) guarda los roles ADICIONALES por empresa.
--   - Los permisos efectivos son la unión de ambos.
-- Plan: docs/plans/perfiles_jefaturas_y_multirol.md

-- ---------------------------------------------------------------------------
-- 1. Funciones base
-- ---------------------------------------------------------------------------

-- Roles efectivos de un usuario (principal + adicionales de su empresa). Vacío si está inactivo.
create or replace function public.fn_usuario_roles(p_usuario_id uuid)
returns text[]
language sql stable security definer
set search_path to 'public'
as $$
  select coalesce(array_agg(distinct s.rol order by s.rol), '{}'::text[])
    from (
      select u.rol
        from public.usuarios u
       where u.id = p_usuario_id and u.activo = true and u.rol is not null
      union
      select r.nombre
        from public.usuario_roles ur
        join public.roles r on r.id = ur.rol_id
        join public.usuarios u on u.id = ur.user_id
       where ur.user_id = p_usuario_id and u.activo = true and ur.empresa_id = u.empresa_id
    ) s
$$;

-- Roles efectivos del usuario autenticado (lo usan web y móvil vía RPC)
create or replace function public.fn_mis_roles()
returns text[]
language sql stable security definer
set search_path to 'public'
as $$
  select public.fn_usuario_roles(auth.uid())
$$;

-- ¿El usuario tiene alguno de estos roles? (para buscar destinatarios de avisos)
create or replace function public.fn_usuario_tiene_rol(p_usuario_id uuid, p_roles text[])
returns boolean
language sql stable security definer
set search_path to 'public'
as $$
  select exists (
      select 1 from public.usuarios u
       where u.id = p_usuario_id and u.activo = true and u.rol = any (p_roles))
    or exists (
      select 1
        from public.usuario_roles ur
        join public.roles r on r.id = ur.rol_id
        join public.usuarios u on u.id = ur.user_id
       where ur.user_id = p_usuario_id and u.activo = true
         and ur.empresa_id = u.empresa_id and r.nombre = any (p_roles))
$$;

-- ¿El usuario autenticado tiene alguno de estos roles? (usada por ~240 políticas RLS)
create or replace function public.fn_rol_en(p_roles text[])
returns boolean
language sql stable security definer
set search_path to 'public'
as $$
  select coalesce(public.fn_usuario_tiene_rol(auth.uid(), p_roles), false)
$$;

create or replace function public.fn_tiene_rol(p_rol text)
returns boolean
language sql stable security definer
set search_path to 'public'
as $$
  select public.fn_rol_en(array[p_rol])
$$;

revoke all on function public.fn_usuario_roles(uuid) from public, anon;
revoke all on function public.fn_usuario_tiene_rol(uuid, text[]) from public, anon;
grant execute on function public.fn_usuario_roles(uuid) to authenticated, service_role;
grant execute on function public.fn_usuario_tiene_rol(uuid, text[]) to authenticated, service_role;
grant execute on function public.fn_mis_roles() to authenticated;
grant execute on function public.fn_tiene_rol(text) to authenticated;

create or replace function public.can_modify_servicios()
returns boolean
language sql stable security definer
set search_path to 'public'
as $$
  select public.fn_rol_en(array['admin', 'jefe_trafico'])
$$;

-- ---------------------------------------------------------------------------
-- 2. Funciones que comprobaban solo el rol principal → pasan a multirol
--    (reescritura mecánica de fn_rol_actual()/get_current_user_role()/u.rol IN)
-- ---------------------------------------------------------------------------
do $mig$
declare
  v_fn record;
  v_def text;
begin
  for v_fn in
    select p.oid, p.proname
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.proname in (
         'fn_puede_borrar_pacientes', 'rpc_aplicar_plantilla_equipamiento', 'transferir_stock_a_vehiculo',
         'fn_es_gestor_personal', 'fn_puede_ver_personal', 'fn_puede_editar_pacientes',
         'fn_puede_ver_pacientes', 'fn_stock_vehiculo_proteger_plantilla', 'is_admin',
         'fn_puede_ver_usuarios', 'is_manager', 'can_manage_servicios',
         'crear_notificacion_gestores_flota', 'crear_notificacion_jefes_personal',
         'fn_incidencia_traslado_avisar_coordinacion', 'fn_inicios_turno_after_insert',
         'fn_solicitudes_vestuario_notificar', 'fn_vigilar_jornadas_excedidas', 'reenviar_aviso_averia')
  loop
    v_def := pg_get_functiondef(v_fn.oid);
    v_def := regexp_replace(v_def,
      'coalesce\(\s*(?:public\.)?fn_rol_actual\(\)\s*,\s*''''\s*\)\s+NOT\s+IN\s*\(([^)]*)\)',
      'NOT public.fn_rol_en(ARRAY[\1])', 'gi');
    v_def := regexp_replace(v_def, '(?:public\.)?fn_rol_actual\(\)\s+IN\s*\(([^)]*)\)',
      'public.fn_rol_en(ARRAY[\1])', 'gi');
    v_def := regexp_replace(v_def, '(?:public\.)?get_current_user_role\(\)\s+IN\s*\(([^)]*)\)',
      'public.fn_rol_en(ARRAY[\1])', 'gi');
    v_def := regexp_replace(v_def, '(?:public\.)?get_current_user_role\(\)\s*=\s*''admin''',
      'public.fn_rol_en(ARRAY[''admin''])', 'gi');
    v_def := regexp_replace(v_def, '\m(\w+)\.rol\s+IN\s*\(([^)]*)\)',
      'public.fn_usuario_tiene_rol(\1.id, ARRAY[\2])', 'gi');
    v_def := regexp_replace(v_def, '([^.\w])rol\s+IN\s*\(([^)]*)\)',
      '\1public.fn_usuario_tiene_rol(id, ARRAY[\2])', 'gi');
    if v_def ~* '(fn_rol_actual\(\)|get_current_user_role\(\)|\mrol\s+in\s*\()' then
      raise exception 'multirol: % conserva comprobaciones del rol principal', v_fn.proname;
    end if;
    execute v_def;
  end loop;
end
$mig$;

-- ---------------------------------------------------------------------------
-- 3. Políticas RLS que leían usuarios.rol directamente
-- ---------------------------------------------------------------------------
alter policy "Personal, Admin o Jefe Personal pueden ver registros" on public.registros_horarios
  using (
    personal_id in (select tpersonal.id from public.tpersonal where tpersonal.usuario_id = (select auth.uid()))
    or public.fn_rol_en(array['admin', 'jefe_personal'])
  );

alter policy "Solo admins pueden actualizar plantillas" on public.plantilla_checklist_vehiculo
  using (public.fn_rol_en(array['admin']));
alter policy "Solo admins pueden eliminar plantillas" on public.plantilla_checklist_vehiculo
  using (public.fn_rol_en(array['admin']));
alter policy "Solo admins pueden crear plantillas" on public.plantilla_checklist_vehiculo
  with check (
    (empresa_id is null and public.fn_rol_en(array['admin']))
    or empresa_id in (select tpersonal.empresa_id from public.tpersonal
                       where tpersonal.usuario_id = (select auth.uid()))
  );

alter policy admin_update_roles on public.roles
  using (public.fn_rol_en(array['admin'])) with check (public.fn_rol_en(array['admin']));

alter policy audit_log_select_admin on public.audit_log
  using (
    public.fn_rol_en(array['admin'])
    and exists (select 1 from public.usuarios u
                 where u.id = (select auth.uid())
                   and (audit_log.empresa_id is null or u.empresa_id is null
                        or u.empresa_id = audit_log.empresa_id))
  );

alter policy cron_job_logs_select_admin on public.cron_job_logs
  using (public.fn_rol_en(array['admin']));

alter policy traslados_eventos_select on public.traslados_eventos
  using (
    public.fn_rol_en(array['admin', 'operador', 'coordinador'])
    or exists (select 1 from public.tpersonal
                where tpersonal.id = traslados_eventos.old_conductor_id
                  and tpersonal.usuario_id = (select auth.uid()))
    or exists (select 1 from public.tpersonal
                where tpersonal.id = traslados_eventos.new_conductor_id
                  and tpersonal.usuario_id = (select auth.uid()))
  );

alter policy ttipos_paciente_select on public.ttipos_paciente
  using ((select auth.role()) = 'authenticated' or public.fn_rol_en(array['admin']));
alter policy ttipos_paciente_insert on public.ttipos_paciente
  with check (public.fn_rol_en(array['admin']));
alter policy ttipos_paciente_update on public.ttipos_paciente
  using (public.fn_rol_en(array['admin'])) with check (public.fn_rol_en(array['admin']));
alter policy ttipos_paciente_delete on public.ttipos_paciente
  using (public.fn_rol_en(array['admin']));

-- Roles adicionales: solo el admin los ve/gestiona (cada usuario ve los suyos)
alter policy usuario_roles_select on public.usuario_roles
  using (public.fn_rol_en(array['admin']) or user_id = (select auth.uid()));
alter policy usuario_roles_insert on public.usuario_roles
  with check (public.fn_rol_en(array['admin']));
alter policy usuario_roles_update on public.usuario_roles
  using (public.fn_rol_en(array['admin'])) with check (public.fn_rol_en(array['admin']));
alter policy usuario_roles_delete on public.usuario_roles
  using (public.fn_rol_en(array['admin']));

create index if not exists idx_usuario_roles_user on public.usuario_roles (user_id);

-- ---------------------------------------------------------------------------
-- 4. Guardar los roles adicionales de un usuario de una vez (gestión de usuarios web)
-- ---------------------------------------------------------------------------
create or replace function public.fn_guardar_roles_adicionales(p_usuario_id uuid, p_roles text[])
returns text[]
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid;
  v_principal text;
begin
  if not public.fn_rol_en(array['admin']) then
    raise exception 'Solo un administrador puede asignar roles' using errcode = '42501';
  end if;

  select u.empresa_id, u.rol into v_empresa, v_principal
    from public.usuarios u where u.id = p_usuario_id;
  if v_empresa is null or v_empresa is distinct from public.fn_mi_empresa_id() then
    raise exception 'El usuario no pertenece a tu empresa' using errcode = '42501';
  end if;

  if exists (select 1 from unnest(coalesce(p_roles, '{}')) x(rol)
              where not exists (select 1 from public.roles r where r.nombre = x.rol)) then
    raise exception 'Rol desconocido' using errcode = '22023';
  end if;

  delete from public.usuario_roles where user_id = p_usuario_id and empresa_id = v_empresa;

  insert into public.usuario_roles (user_id, rol_id, empresa_id)
  select p_usuario_id, r.id, v_empresa
    from public.roles r
   where r.nombre = any (coalesce(p_roles, '{}'))
     and r.nombre is distinct from v_principal;

  return public.fn_usuario_roles(p_usuario_id);
end;
$$;

revoke all on function public.fn_guardar_roles_adicionales(uuid, text[]) from public, anon;
grant execute on function public.fn_guardar_roles_adicionales(uuid, text[]) to authenticated;

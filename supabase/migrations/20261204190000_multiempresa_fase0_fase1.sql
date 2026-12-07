-- =====================================================
-- MULTIEMPRESA · Fase 0 (infraestructura) + Fase 1 (núcleo operativo)
-- Plan: docs/plans/multiempresa.md
--
-- Patrón por tabla:
--   empresa_id NOT NULL → empresas(id) + índice
--   trigger trg_00_empresa (BEFORE INSERT): rellena empresa_id desde el padre o desde el usuario
--   política RESTRICTIVA p_empresa: empresa_id = fn_mi_empresa_id()  (AND con las de rol)
-- =====================================================

-- -----------------------------------------------------
-- 0.1 Superadmin de plataforma
-- -----------------------------------------------------
create table if not exists public.plataforma_superadmins (
  usuario_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.plataforma_superadmins enable row level security;
comment on table public.plataforma_superadmins is
  'Superadmins de la plataforma (multiempresa). Sin políticas: solo service_role y funciones SECURITY DEFINER.';

create or replace function public.fn_es_superadmin()
returns boolean
language sql stable security definer
set search_path to 'public'
as $$
  select exists (select 1 from public.plataforma_superadmins where usuario_id = auth.uid())
$$;

-- El superadmin trabaja siempre sobre UNA empresa activa (usuarios.empresa_id)
create or replace function public.fn_cambiar_empresa_activa(p_empresa_id uuid)
returns void
language plpgsql security definer
set search_path to 'public'
as $$
begin
  if not public.fn_es_superadmin() then
    raise exception 'Solo un superadmin puede cambiar de empresa' using errcode = '42501';
  end if;
  if not exists (select 1 from public.empresas where id = p_empresa_id) then
    raise exception 'La empresa no existe' using errcode = 'P0002';
  end if;
  update public.usuarios set empresa_id = p_empresa_id where id = auth.uid();
end;
$$;
revoke all on function public.fn_cambiar_empresa_activa(uuid) from public, anon;
grant execute on function public.fn_cambiar_empresa_activa(uuid) to authenticated;

-- Nadie (salvo superadmin o procesos sin sesión) puede cambiar la empresa de un usuario
create or replace function public.fn_usuarios_proteger_columnas()
returns trigger
language plpgsql security definer
set search_path to 'public'
as $function$
begin
  if auth.uid() is null or public.fn_es_superadmin() then
    return new;
  end if;

  if new.empresa_id is distinct from old.empresa_id then
    raise exception 'No tienes permiso para cambiar la empresa del usuario' using errcode = '42501';
  end if;

  if public.is_admin() then
    return new;
  end if;

  if new.rol is distinct from old.rol
     or new.activo is distinct from old.activo
     or new.personal_id is distinct from old.personal_id
     or new.email is distinct from old.email
     or new.dni is distinct from old.dni
     or new.debe_cambiar_password is distinct from old.debe_cambiar_password then
    raise exception 'No tienes permiso para modificar estos datos del usuario'
      using errcode = '42501';
  end if;

  return new;
end;
$function$;

-- -----------------------------------------------------
-- 0.2 Triggers y utilidades genéricas
-- -----------------------------------------------------

-- BEFORE INSERT: empresa_id = la del padre (args: tabla_padre, columna_fk) o la del usuario
create or replace function public.fn_set_empresa_id()
returns trigger
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_padre  text := tg_argv[0];
  v_fk     text := tg_argv[1];
  v_valor  text;
  v_empresa uuid;
begin
  if new.empresa_id is not null then
    return new;
  end if;
  if v_padre is not null then
    v_valor := to_jsonb(new) ->> v_fk;
    if v_valor is not null then
      execute format('select empresa_id from public.%I where id = $1::uuid', v_padre)
        into v_empresa using v_valor;
    end if;
  end if;
  new.empresa_id := coalesce(v_empresa, public.fn_mi_empresa_id());
  return new;
end;
$$;

-- Prepara una tabla: columna, índice, trigger (sin NOT NULL ni RLS todavía)
create or replace function public.fn_mt_preparar_tabla(p_tabla text, p_padre text default null, p_fk text default null)
returns void
language plpgsql
set search_path to 'public'
as $$
begin
  execute format('alter table public.%I add column if not exists empresa_id uuid', p_tabla);
  execute format('create index if not exists %I on public.%I (empresa_id)', 'idx_' || p_tabla || '_empresa', p_tabla);
  execute format('drop trigger if exists trg_00_empresa on public.%I', p_tabla);
  if p_padre is null then
    execute format('create trigger trg_00_empresa before insert on public.%I
                    for each row execute function public.fn_set_empresa_id()', p_tabla);
  else
    execute format('create trigger trg_00_empresa before insert on public.%I
                    for each row execute function public.fn_set_empresa_id(%L, %L)', p_tabla, p_padre, p_fk);
  end if;
end;
$$;

-- Cierra una tabla: NOT NULL, FK única a empresas y política restrictiva
create or replace function public.fn_mt_cerrar_tabla(p_tabla text, p_not_null boolean default true)
returns void
language plpgsql
set search_path to 'public'
as $$
declare
  v_con text;
begin
  for v_con in
    select c.conname from pg_constraint c
      join pg_attribute a on a.attrelid = c.conrelid and a.attnum = any (c.conkey)
     where c.conrelid = ('public.' || p_tabla)::regclass and c.contype = 'f' and a.attname = 'empresa_id'
  loop
    execute format('alter table public.%I drop constraint %I', p_tabla, v_con);
  end loop;
  execute format('alter table public.%I add constraint %I foreign key (empresa_id) references public.empresas(id)',
                 p_tabla, 'fk_' || p_tabla || '_empresa');
  if p_not_null then
    execute format('alter table public.%I alter column empresa_id set not null', p_tabla);
  end if;
  execute format('drop policy if exists p_empresa on public.%I', p_tabla);
  execute format('create policy p_empresa on public.%I as restrictive for all to public
                  using (empresa_id = (select public.fn_mi_empresa_id()))
                  with check (empresa_id = (select public.fn_mi_empresa_id()))', p_tabla);
end;
$$;

-- Copia las filas de un catálogo de una empresa a otra (alta de empresas)
create or replace function public.fn_copiar_catalogo(p_tabla text, p_origen uuid, p_destino uuid)
returns integer
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_cols text;
  v_n integer;
begin
  select string_agg(quote_ident(column_name), ', ' order by ordinal_position)
    into v_cols
    from information_schema.columns
   where table_schema = 'public' and table_name = p_tabla
     and column_name not in ('id', 'empresa_id', 'created_at', 'updated_at')
     and is_generated = 'NEVER';
  execute format('insert into public.%I (%s, empresa_id) select %s, $2 from public.%I where empresa_id = $1',
                 p_tabla, v_cols, v_cols, p_tabla)
    using p_origen, p_destino;
  get diagnostics v_n = row_count;
  return v_n;
end;
$$;

revoke all on function public.fn_mt_preparar_tabla(text, text, text) from public, anon, authenticated;
revoke all on function public.fn_mt_cerrar_tabla(text, boolean) from public, anon, authenticated;
revoke all on function public.fn_copiar_catalogo(text, uuid, uuid) from public, anon, authenticated;

-- -----------------------------------------------------
-- 0.3 Huecos previos: usuario y personal sin empresa → Barbate
-- -----------------------------------------------------
update public.usuarios set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.tpersonal set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;

-- -----------------------------------------------------
-- 0.4 Empresas: cada usuario ve la suya; el superadmin todas
-- -----------------------------------------------------
drop policy if exists empresas_select on public.empresas;
drop policy if exists empresas_insert on public.empresas;
drop policy if exists empresas_update on public.empresas;
drop policy if exists empresas_delete on public.empresas;

create policy empresas_select on public.empresas for select to authenticated
  using (id = (select public.fn_mi_empresa_id()) or (select public.fn_es_superadmin()));
create policy empresas_insert on public.empresas for insert to authenticated
  with check ((select public.fn_es_superadmin()));
create policy empresas_update on public.empresas for update to authenticated
  using ((select public.fn_es_superadmin())
         or (id = (select public.fn_mi_empresa_id()) and public.fn_rol_en(array['admin'])))
  with check ((select public.fn_es_superadmin())
         or (id = (select public.fn_mi_empresa_id()) and public.fn_rol_en(array['admin'])));
create policy empresas_delete on public.empresas for delete to authenticated
  using ((select public.fn_es_superadmin()));

drop policy if exists "Permitir lectura pública de empresas" on public.tempresas;
create policy tempresas_select on public.tempresas for select to authenticated
  using (id = (select public.fn_mi_empresa_id()) or (select public.fn_es_superadmin()));

-- =====================================================
-- FASE 1 · Núcleo operativo
-- =====================================================

-- 1.1 Columnas, índices y triggers
select public.fn_mt_preparar_tabla('pacientes');
select public.fn_mt_preparar_tabla('servicios', 'pacientes', 'id_paciente');
select public.fn_mt_preparar_tabla('servicios_recurrentes', 'servicios', 'id_servicio');
select public.fn_mt_preparar_tabla('servicios_pendientes');
select public.fn_mt_preparar_tabla('traslados', 'servicios', 'id_servicio');
select public.fn_mt_preparar_tabla('historial_estados_traslado', 'traslados', 'id_traslado');
select public.fn_mt_preparar_tabla('traslados_eventos', 'traslados', 'traslado_id');
select public.fn_mt_preparar_tabla('traslados_incidencias', 'traslados', 'traslado_id');
select public.fn_mt_preparar_tabla('tpersonal');
select public.fn_mt_preparar_tabla('tvehiculos');
select public.fn_mt_preparar_tabla('turnos', 'tpersonal', 'idPersonal');
select public.fn_mt_preparar_tabla('tnotificaciones', 'usuarios', 'usuario_destino_id');
select public.fn_mt_preparar_tabla('registros_horarios', 'tpersonal', 'personal_id');
select public.fn_mt_preparar_tabla('inicios_turno', 'tpersonal', 'personal_id');
select public.fn_mt_preparar_tabla('tmotivos_traslado');
select public.fn_mt_preparar_tabla('tmotivos_cancelacion');
select public.fn_mt_preparar_tabla('tmotivos_incidencia_traslado');
select public.fn_mt_preparar_tabla('ttipos_traslado');
select public.fn_mt_preparar_tabla('ttipos_paciente');
select public.fn_mt_preparar_tabla('tcentros_hospitalarios');
select public.fn_mt_preparar_tabla('tfacultativos');

-- 1.2 Backfill (raíces → hijas)
-- Sin triggers de usuario: el backfill no debe notificar, auditar ni registrar eventos
do $$
declare
  t text;
begin
  foreach t in array array['pacientes', 'servicios', 'servicios_recurrentes', 'servicios_pendientes', 'traslados',
    'historial_estados_traslado', 'traslados_eventos', 'traslados_incidencias', 'turnos', 'tnotificaciones',
    'registros_horarios', 'inicios_turno', 'tmotivos_traslado', 'tmotivos_cancelacion',
    'tmotivos_incidencia_traslado', 'ttipos_traslado', 'ttipos_paciente', 'tcentros_hospitalarios', 'tfacultativos']
  loop
    execute format('alter table public.%I disable trigger user', t);
  end loop;
end;
$$;

update public.pacientes set empresa_id = case when id = 'de000000-0000-4000-8000-000000000005'
  then 'de000000-0000-4000-8000-000000000001'::uuid else '00000000-0000-0000-0000-000000000001'::uuid end
 where empresa_id is null;

update public.servicios s set empresa_id = p.empresa_id
  from public.pacientes p where p.id = s.id_paciente and s.empresa_id is null;

update public.servicios_recurrentes r set empresa_id = s.empresa_id
  from public.servicios s where s.id = r.id_servicio and r.empresa_id is null;
update public.servicios_recurrentes r set empresa_id = p.empresa_id
  from public.pacientes p where p.id = r.id_paciente and r.empresa_id is null;

update public.servicios_pendientes set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;

update public.traslados t set empresa_id = s.empresa_id
  from public.servicios s where s.id = t.id_servicio and t.empresa_id is null;
update public.traslados t set empresa_id = p.empresa_id
  from public.pacientes p where p.id = t.id_paciente and t.empresa_id is null;

update public.historial_estados_traslado h set empresa_id = t.empresa_id
  from public.traslados t where t.id = h.id_traslado and h.empresa_id is null;
update public.traslados_eventos e set empresa_id = t.empresa_id
  from public.traslados t where t.id = e.traslado_id and e.empresa_id is null;
update public.traslados_incidencias i set empresa_id = t.empresa_id
  from public.traslados t where t.id = i.traslado_id and i.empresa_id is null;

update public.turnos t set empresa_id = p.empresa_id
  from public.tpersonal p where p.id::text = t."idPersonal" and t.empresa_id is null;

-- tnotificaciones.empresa_id era text (con 'ambutrack' de relleno) → uuid de la empresa del destinatario
update public.tnotificaciones n set empresa_id = u.empresa_id::text
  from public.usuarios u
 where u.id = n.usuario_destino_id
   and (n.empresa_id is null or n.empresa_id !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
update public.tnotificaciones set empresa_id = '00000000-0000-0000-0000-000000000001'
 where empresa_id is null or empresa_id !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
alter table public.tnotificaciones alter column empresa_id drop default;
alter table public.tnotificaciones alter column empresa_id type uuid using empresa_id::uuid;

update public.registros_horarios r set empresa_id = p.empresa_id
  from public.tpersonal p where p.id = r.personal_id and r.empresa_id is null;
update public.inicios_turno i set empresa_id = p.empresa_id
  from public.tpersonal p where p.id = i.personal_id and i.empresa_id is null;

-- Lo que quede sin padre resoluble (datos antiguos) → Barbate
update public.historial_estados_traslado set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.traslados_eventos set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.turnos set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.tnotificaciones set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.registros_horarios set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.inicios_turno set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;

update public.tmotivos_traslado set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.tmotivos_cancelacion set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.tmotivos_incidencia_traslado set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.ttipos_traslado set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.ttipos_paciente set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.tcentros_hospitalarios set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
update public.tfacultativos set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;

do $$
declare
  t text;
begin
  foreach t in array array['pacientes', 'servicios', 'servicios_recurrentes', 'servicios_pendientes', 'traslados',
    'historial_estados_traslado', 'traslados_eventos', 'traslados_incidencias', 'turnos', 'tnotificaciones',
    'registros_horarios', 'inicios_turno', 'tmotivos_traslado', 'tmotivos_cancelacion',
    'tmotivos_incidencia_traslado', 'ttipos_traslado', 'ttipos_paciente', 'tcentros_hospitalarios', 'tfacultativos']
  loop
    execute format('alter table public.%I enable trigger user', t);
  end loop;
end;
$$;

-- 1.3 UNIQUE por empresa (antes eran globales)
alter table public.tmotivos_cancelacion drop constraint if exists tmotivos_cancelacion_nombre_key;
alter table public.tmotivos_cancelacion add constraint tmotivos_cancelacion_empresa_nombre_key unique (empresa_id, nombre);
alter table public.ttipos_traslado drop constraint if exists ttipos_traslado_nombre_key;
alter table public.ttipos_traslado add constraint ttipos_traslado_empresa_nombre_key unique (empresa_id, nombre);
alter table public.ttipos_paciente drop constraint if exists ttipos_paciente_nombre_key;
alter table public.ttipos_paciente add constraint ttipos_paciente_empresa_nombre_key unique (empresa_id, nombre);
alter table public.tmotivos_incidencia_traslado drop constraint if exists tmotivos_incidencia_traslado_codigo_key;
alter table public.tmotivos_incidencia_traslado add constraint tmotivos_incidencia_traslado_empresa_codigo_key unique (empresa_id, codigo);
drop index if exists public.pacientes_documento_unique;
create unique index pacientes_documento_unique on public.pacientes (empresa_id, tipo_documento, documento)
  where documento is not null;

-- 1.4 NOT NULL + FK + RLS restrictiva
select public.fn_mt_cerrar_tabla('pacientes');
select public.fn_mt_cerrar_tabla('servicios');
select public.fn_mt_cerrar_tabla('servicios_recurrentes');
select public.fn_mt_cerrar_tabla('servicios_pendientes');
select public.fn_mt_cerrar_tabla('traslados');
select public.fn_mt_cerrar_tabla('historial_estados_traslado');
select public.fn_mt_cerrar_tabla('traslados_eventos');
select public.fn_mt_cerrar_tabla('traslados_incidencias');
select public.fn_mt_cerrar_tabla('tpersonal');
select public.fn_mt_cerrar_tabla('tvehiculos');
select public.fn_mt_cerrar_tabla('turnos');
select public.fn_mt_cerrar_tabla('tnotificaciones');
select public.fn_mt_cerrar_tabla('registros_horarios');
select public.fn_mt_cerrar_tabla('inicios_turno');
select public.fn_mt_cerrar_tabla('tmotivos_traslado');
select public.fn_mt_cerrar_tabla('tmotivos_cancelacion');
select public.fn_mt_cerrar_tabla('tmotivos_incidencia_traslado');
select public.fn_mt_cerrar_tabla('ttipos_traslado');
select public.fn_mt_cerrar_tabla('ttipos_paciente');
select public.fn_mt_cerrar_tabla('tcentros_hospitalarios');
select public.fn_mt_cerrar_tabla('tfacultativos');

-- usuarios: empresa nullable (el alta crea la fila antes de asignarla); cada uno se ve a sí mismo
select public.fn_mt_cerrar_tabla('usuarios', false);
drop policy if exists p_empresa on public.usuarios;
create policy p_empresa on public.usuarios as restrictive for all to public
  using (empresa_id = (select public.fn_mi_empresa_id()) or id = (select auth.uid()))
  with check (empresa_id = (select public.fn_mi_empresa_id()) or id = (select auth.uid()));

-- Resto de FKs que apuntaban a tempresas → empresas
do $$
declare
  r record;
begin
  for r in
    select c.conrelid::regclass::text as tabla, c.conname
      from pg_constraint c
     where c.contype = 'f' and c.confrelid = 'public.tempresas'::regclass
  loop
    execute format('alter table %s drop constraint %I', r.tabla, r.conname);
    execute format('alter table %s add constraint %I foreign key (empresa_id) references public.empresas(id)',
                   r.tabla, 'fk_' || replace(r.tabla, 'public.', '') || '_empresa');
  end loop;
end;
$$;

-- Avisos a jefes: solo los de la empresa del usuario (antes avisaba a los de todas)
create or replace function public.crear_notificacion_jefes_personal(
  p_tipo text, p_titulo text, p_mensaje text,
  p_entidad_tipo text default null, p_entidad_id text default null, p_metadata jsonb default '{}'::jsonb)
returns void
language plpgsql security definer
set search_path to 'public'
as $function$
declare
  v_jefe record;
  v_empresa_id uuid := public.fn_mi_empresa_id();
begin
  if v_empresa_id is null then
    return;
  end if;
  for v_jefe in
    select p.usuario_id
      from public.tpersonal p
     where p.categoria in ('admin', 'jefe_personal', 'jefe_trafico')
       and p.activo = true
       and p.usuario_id is not null
       and p.empresa_id = v_empresa_id
  loop
    insert into public.tnotificaciones (
      empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id,
      leida, fecha_lectura, metadata, created_at, updated_at
    ) values (
      v_empresa_id, v_jefe.usuario_id, p_tipo, p_titulo, p_mensaje, p_entidad_tipo, p_entidad_id,
      false, null, p_metadata, now(), now()
    );
  end loop;
end;
$function$;

-- -----------------------------------------------------
-- 1.5 Empresa DEMO: catálogos propios y servicio apuntando a ellos
-- -----------------------------------------------------
select public.fn_copiar_catalogo(t, '00000000-0000-0000-0000-000000000001', 'de000000-0000-4000-8000-000000000001')
  from unnest(array['tmotivos_traslado', 'tmotivos_cancelacion', 'tmotivos_incidencia_traslado',
                    'ttipos_traslado', 'ttipos_paciente']) as t;

update public.servicios s
   set id_motivo_traslado = (select m2.id from public.tmotivos_traslado m1
                               join public.tmotivos_traslado m2
                                 on m2.nombre = m1.nombre and m2.empresa_id = 'de000000-0000-4000-8000-000000000001'
                              where m1.id = s.id_motivo_traslado)
 where s.empresa_id = 'de000000-0000-4000-8000-000000000001';

update public.traslados t
   set id_motivo_traslado = s.id_motivo_traslado
  from public.servicios s
 where s.id = t.id_servicio and t.empresa_id = 'de000000-0000-4000-8000-000000000001';

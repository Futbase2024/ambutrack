-- =====================================================
-- Destinatarios de avisos de trámites por rol de usuario
-- =====================================================
-- 1. crear_notificacion_jefes_personal filtraba por tpersonal.categoria
--    ('admin', 'jefe_personal', 'jefe_trafico'), pero la categoría guarda texto
--    libre ("Jefe de Personal", "Administrador"...). Las solicitudes de
--    vacaciones y ausencias solo llegaban a quien tuviera literalmente 'admin'.
--    Pasa a usar usuarios.rol, igual que el resto de avisos.
-- 2. Filtro de empresa estricto en tres funciones que conservaban el filtro
--    permisivo (u.empresa_id IS NULL ...). La fase 4 de multiempresa no las
--    cambió porque fn_mt_reemplazar_en_funcion encontraba el texto nuevo ya
--    contenido en el antiguo y salía sin hacer nada.

create or replace function public.crear_notificacion_jefes_personal(
  p_tipo text, p_titulo text, p_mensaje text,
  p_entidad_tipo text default null, p_entidad_id text default null,
  p_metadata jsonb default '{}'::jsonb)
returns void
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_jefe record;
  v_empresa_id uuid := public.fn_mi_empresa_id();
begin
  if v_empresa_id is null then
    return;
  end if;
  for v_jefe in
    select u.id
      from public.usuarios u
     where u.activo = true
       and u.rol in ('admin', 'jefe_personal', 'jefe_trafico')
       and u.empresa_id = v_empresa_id
       and u.id <> coalesce(auth.uid(), '00000000-0000-0000-0000-000000000000'::uuid)
  loop
    insert into public.tnotificaciones (
      empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id,
      leida, fecha_lectura, metadata, created_at, updated_at
    ) values (
      v_empresa_id, v_jefe.id, p_tipo, p_titulo, p_mensaje, p_entidad_tipo, p_entidad_id,
      false, null, p_metadata, now(), now()
    );
  end loop;
end;
$$;

do $$
declare
  r record;
  v_def text;
  v_nuevo text;
begin
  for r in select * from (values
    ('public.fn_solicitudes_vestuario_notificar()'::regprocedure,
     '(NEW.empresa_id IS NULL OR u.empresa_id IS NULL OR u.empresa_id = NEW.empresa_id)',
     'u.empresa_id = NEW.empresa_id'),
    ('public.fn_inicios_turno_after_insert()'::regprocedure,
     '(NEW.empresa_id IS NULL OR u.empresa_id IS NULL OR u.empresa_id = NEW.empresa_id)',
     'u.empresa_id = NEW.empresa_id'),
    ('public.fn_incidencia_traslado_avisar_coordinacion(uuid,text,text,text,uuid)'::regprocedure,
     '(p_empresa_id IS NULL OR u.empresa_id IS NULL OR u.empresa_id = p_empresa_id)',
     'u.empresa_id = p_empresa_id')
  ) as v(fn, buscar, poner)
  loop
    v_def := pg_get_functiondef(r.fn);
    if position(r.buscar in v_def) = 0 then
      continue; -- ya corregida
    end if;
    v_nuevo := replace(v_def, r.buscar, r.poner);
    execute v_nuevo;
  end loop;
end;
$$;

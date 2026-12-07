-- =====================================================
-- DEMO APPLE REVIEW
-- Datos de prueba para la revisión de la App Store (app móvil, rol conductor).
--
-- - Empresa, conductor, vehículo, paciente y servicio ficticios con IDs fijos (prefijo de000000-).
-- - fn_demo_apple_reset(): deja cada día 1 traslado "enviado" al conductor demo y
--   turnos de 24h (ayer, hoy, mañana) con el vehículo demo preseleccionado.
-- - Cron diario a las 00:05 (Madrid ≈ 23:05 UTC).
--
-- El usuario de Auth (de000000-...-000000000002) se crea aparte con execute_sql
-- para no dejar la contraseña en el repositorio. Esta migración lo espera ya creado.
-- =====================================================

-- 1. Empresa demo (usuarios.empresa_id referencia a empresas y a tempresas)
insert into public.empresas (id, nombre, activo)
values ('de000000-0000-4000-8000-000000000001', 'DEMO APPLE REVIEW', true)
on conflict (id) do nothing;

insert into public.tempresas (id, nombre, activo)
values ('de000000-0000-4000-8000-000000000001', 'DEMO APPLE REVIEW', true)
on conflict (id) do nothing;

-- 2. Conductor demo
insert into public.tpersonal (id, nombre, apellidos, dni, email, empresa_id, usuario_id,
                              categoria, categoria_servicio, activo, fecha_alta)
values ('de000000-0000-4000-8000-000000000003', 'DEMO', 'APPLE REVIEW', '00000000T',
        'demo.conductor@ambutrack.com', 'de000000-0000-4000-8000-000000000001',
        'de000000-0000-4000-8000-000000000002', 'Técnico en Emergencias Sanitarias',
        'programado', true, current_date)
on conflict (id) do nothing;

update public.usuarios
   set rol = 'conductor',
       nombre = 'DEMO',
       apellidos = 'APPLE REVIEW',
       dni = '00000000T',
       empresa_id = 'de000000-0000-4000-8000-000000000001',
       personal_id = 'de000000-0000-4000-8000-000000000003',
       activo = true,
       debe_cambiar_password = false
 where id = 'de000000-0000-4000-8000-000000000002';

-- 3. Vehículo demo
insert into public.tvehiculos (id, matricula, tipo_vehiculo, categoria, clasificacion, marca, modelo,
                               anio_fabricacion, numero_bastidor, estado, disponible, en_servicio,
                               operativo, km_actual, proxima_itv, fecha_vencimiento_seguro,
                               homologacion_sanitaria, fecha_vencimiento_homologacion, empresa_id,
                               activo, color, tipo_combustible, observaciones)
values ('de000000-0000-4000-8000-000000000004', '0000DEMO', 'COLECTIVA', 'AMBULANCIA', 'A2',
        'DEMO', 'APPLE REVIEW', 2025, 'DEMO0000000000000', 'activo', true, false, true, 10000,
        current_date + 3650, current_date + 3650, 'VIGENTE', current_date + 3650,
        'de000000-0000-4000-8000-000000000001', true, 'BLANCO', 'Gasoil',
        'Vehículo ficticio para la revisión de Apple. No asignar a servicios reales.')
on conflict (id) do nothing;

-- 4. Paciente ficticio
insert into public.pacientes (id, nombre, primer_apellido, segundo_apellido, tipo_documento, sexo,
                              fecha_nacimiento, domicilio_direccion, recogida_informacion_adicional,
                              movilidad, activo, observaciones)
values ('de000000-0000-4000-8000-000000000005', 'PACIENTE', 'DEMO', 'APPLE', 'OTROS', 'HOMBRE',
        '1950-01-01', 'PLAZA DE LA INMACULADA, 1, BARBATE', 'PLAZA DE LA INMACULADA, 1, BARBATE',
        'SILLA_RUEDAS', true, 'Paciente ficticio para la revisión de Apple.')
on conflict (id) do nothing;

-- 5. Servicio demo (único, ya pasado: el generador nocturno no lo vuelve a tocar)
insert into public.servicios (id, codigo, id_paciente, tipo_recurrencia, fecha_servicio_inicio,
                              fecha_servicio_fin, hora_recogida, requiere_vuelta, activo, estado,
                              tipo_origen, origen, tipo_destino, destino, id_motivo_traslado,
                              modo_traslado, num_acompanantes, requiere_silla_ruedas,
                              traslados_generados_hasta, observaciones)
values ('de000000-0000-4000-8000-000000000006', 'SRV-DEMOAPPL', 'de000000-0000-4000-8000-000000000005',
        'unico', date '2026-01-01', date '2026-01-01', '10:00', false, true, 'ACTIVO',
        'domicilio_paciente', 'PLAZA DE LA INMACULADA, 1, BARBATE', 'centro_hospitalario',
        'HOSPITAL PUERTA DEL MAR, CÁDIZ',
        (select id from public.tmotivos_traslado where nombre = 'REVISIÓN MÉDICA' limit 1),
        'silla_ruedas', 0, true, date '2026-01-01', 'Servicio ficticio para la revisión de Apple.')
on conflict (id) do nothing;

-- Si el trigger de servicio único hubiera generado traslados, se eliminan (los crea el reset)
delete from public.traslados where id_servicio = 'de000000-0000-4000-8000-000000000006';

-- 6. Reset diario
create or replace function public.fn_demo_apple_reset()
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  c_servicio  constant uuid := 'de000000-0000-4000-8000-000000000006';
  c_personal  constant uuid := 'de000000-0000-4000-8000-000000000003';
  c_usuario   constant uuid := 'de000000-0000-4000-8000-000000000002';
  c_vehiculo  constant uuid := 'de000000-0000-4000-8000-000000000004';
  c_paciente  constant uuid := 'de000000-0000-4000-8000-000000000005';
  v_hoy       date := (now() at time zone 'Europe/Madrid')::date;
  v_dia       date;
begin
  -- Traslados demo anteriores (historial, eventos e incidencias caen en cascada)
  delete from traslados where id_servicio = c_servicio;

  -- Notificaciones antiguas del usuario demo
  delete from tnotificaciones
   where usuario_destino_id = c_usuario
     and created_at < now() - interval '1 day';

  -- Turnos de 24h: ayer, hoy y mañana (cubre la zona horaria del revisor).
  -- fechaInicio a mediodía UTC para que el día no cambie en ningún huso horario.
  delete from turnos where "idPersonal" = c_personal::text and "fechaInicio" < (v_hoy - 1);
  for v_dia in select generate_series(v_hoy - 1, v_hoy + 1, interval '1 day')::date loop
    if not exists (select 1 from turnos
                    where "idPersonal" = c_personal::text
                      and ("fechaInicio" at time zone 'UTC')::date = v_dia) then
      insert into turnos ("idPersonal", "nombrePersonal", "tipoTurno", "fechaInicio", "fechaFin",
                          "horaInicio", "horaFin", activo, "categoriaPersonal", "idVehiculo",
                          origen, validado)
      values (c_personal::text, 'DEMO APPLE REVIEW', 'personalizado',
              (v_dia + time '12:00') at time zone 'UTC', (v_dia + time '12:00') at time zone 'UTC',
              '00:00', '23:59', true, 'Técnico en Emergencias Sanitarias', c_vehiculo::text,
              'cuadrante', true);
    end if;
  end loop;

  -- 1 traslado del día, enviado al conductor demo
  insert into traslados (id_servicio, id_paciente, tipo_traslado, fecha, hora_programada, estado,
                         id_conductor, id_vehiculo, matricula_vehiculo, fecha_asignacion,
                         tipo_origen, origen, tipo_destino, destino, id_motivo_traslado,
                         requiere_silla_ruedas, generado_automaticamente, prioridad, observaciones)
  select c_servicio, c_paciente, 'ida', v_hoy, '10:00', 'enviado',
         c_personal, c_vehiculo, '0000DEMO', (now() at time zone 'Europe/Madrid'),
         s.tipo_origen, s.origen, s.tipo_destino, s.destino, s.id_motivo_traslado,
         true, true, 5, 'Servicio ficticio para la revisión de Apple.'
    from servicios s
   where s.id = c_servicio;
end;
$function$;

revoke all on function public.fn_demo_apple_reset() from public, anon, authenticated;

-- 7. Cron diario 00:05 Madrid (23:05 UTC; en horario de verano cae a las 01:05, igual vale)
select cron.unschedule('demo-apple-reset')
 where exists (select 1 from cron.job where jobname = 'demo-apple-reset');
select cron.schedule('demo-apple-reset', '5 23 * * *', 'select public.fn_demo_apple_reset();');

-- Primera ejecución
select public.fn_demo_apple_reset();

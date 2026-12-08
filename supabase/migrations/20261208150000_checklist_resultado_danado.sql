-- Checklist del vehículo: nuevo resultado "danado" (rediseño Stitch: OK / Falta / Dañado / N/A).
-- "danado" cuenta como incidencia, igual que "ausente".
do $$
declare c text;
begin
  select conname into c from pg_constraint
  where conrelid = 'public.items_checklist_vehiculo'::regclass and contype = 'c'
    and pg_get_constraintdef(oid) ilike '%resultado%';
  execute format('alter table public.items_checklist_vehiculo drop constraint %I', c);
end $$;

alter table public.items_checklist_vehiculo
  add constraint items_checklist_vehiculo_resultado_check
  check (resultado = any (array['presente','ausente','danado','noAplica']));

create or replace function public.actualizar_contadores_checklist()
 returns trigger
 language plpgsql
 set search_path to 'public', 'extensions'
as $function$
begin
  update checklists_vehiculo
  set
    items_presentes = (
      select count(*) from items_checklist_vehiculo
      where checklist_id = new.checklist_id and resultado = 'presente'
    ),
    items_ausentes = (
      select count(*) from items_checklist_vehiculo
      where checklist_id = new.checklist_id and resultado in ('ausente', 'danado')
    ),
    checklist_completo = (
      select count(*) from items_checklist_vehiculo
      where checklist_id = new.checklist_id and resultado in ('ausente', 'danado')
    ) = 0
  where id = new.checklist_id;

  return new;
end;
$function$;

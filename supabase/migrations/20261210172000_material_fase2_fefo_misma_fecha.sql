-- Material y caducidades · Fase 2: FEFO sin motivo si el lote elegido caduca el mismo día que el primero.
-- (Antes, entre dos lotes con la misma fecha solo uno se consideraba FEFO y la app no podía saber cuál.)
do $$
declare
  v_def text := pg_get_functiondef('public.fn_sv_transferir_interno(uuid, uuid, integer, text, text, boolean)'::regprocedure);
begin
  v_def := replace(
    v_def,
    'if v_fefo is distinct from p_stock_id then',
    'if v_fefo is distinct from p_stock_id and (select s.fecha_caducidad from stock s where s.id = v_fefo) '
      || 'is distinct from v_origen.fecha_caducidad then'
  );
  execute v_def;
end;
$$;

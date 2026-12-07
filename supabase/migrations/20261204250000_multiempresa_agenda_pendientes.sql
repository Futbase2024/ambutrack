-- =====================================================
-- MULTIEMPRESA · tagenda_pendientes (detectada por fn_auditar_multiempresa)
-- + la auditoría ignora las funciones que solo comprueban el rol del usuario
-- =====================================================
select public.fn_mt_preparar_tabla('tagenda_pendientes');
alter table public.tagenda_pendientes disable trigger user;
select public.fn_mt_backfill('tagenda_pendientes');
alter table public.tagenda_pendientes enable trigger user;
select public.fn_mt_cerrar_tabla('tagenda_pendientes');

select public.fn_mt_reemplazar_en_funcion(
  'public.fn_auditar_multiempresa()'::regprocedure,
  '(empresa|auth\.uid\(\)|fn_mi_personal_id|fn_rol|is_admin|is_manager|fn_es_|fn_puede|fn_exigir)',
  '(empresa|auth\.uid\(\)|fn_mi_personal_id|fn_rol|is_admin|is_manager|fn_es_|fn_puede|fn_exigir|\mrol\M)');

select public.fn_mt_reemplazar_en_funcion(
  'public.fn_auditar_multiempresa()'::regprocedure,
  'fn_exigir|\mrol\M)',
  'fn_exigir|\mrol\M|get_current_user_role)');

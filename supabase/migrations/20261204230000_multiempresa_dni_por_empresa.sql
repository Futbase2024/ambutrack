-- =====================================================
-- MULTIEMPRESA · DNI del personal único por empresa
-- Una persona puede figurar en la plantilla de varias empresas.
-- usuarios.dni sigue siendo único global: identifica la cuenta para el login por DNI.
-- =====================================================
select public.fn_mt_unique_por_empresa('tpersonal', 'dni');

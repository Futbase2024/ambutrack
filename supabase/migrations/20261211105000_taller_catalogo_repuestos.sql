-- Catálogo y stock de repuestos del taller (aplicada el 10/12/2026 como taller_catalogo_repuestos).
-- Los repuestos de taller salen del almacén sanitario (productos) y pasan a su propia tabla por empresa.
-- Plan: docs/plans/repuestos_taller_catalogo.md

CREATE TABLE public.trepuestos_taller (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  empresa_id uuid NOT NULL REFERENCES public.empresas(id),
  codigo varchar(60),
  nombre varchar(200) NOT NULL,
  descripcion text,
  familia text NOT NULL DEFAULT 'otros' CHECK (familia IN ('frenos','embrague','correas','lubricantes_filtros','electricidad','climatizacion','carroceria','motor','suspension','otros')),
  stock_actual integer NOT NULL DEFAULT 0,
  stock_minimo integer NOT NULL DEFAULT 0 CHECK (stock_minimo >= 0),
  ubicacion varchar(100),
  proveedor_id uuid REFERENCES public.tproveedores_taller(id) ON DELETE SET NULL,
  precio_unitario numeric(10,2) CHECK (precio_unitario IS NULL OR precio_unitario >= 0),
  activo boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.trepuestos_taller IS 'Catálogo y stock de repuestos del taller (por empresa). Lo gestiona jefe_mantenimiento.';
CREATE INDEX idx_trepuestos_taller_empresa ON public.trepuestos_taller(empresa_id);
CREATE INDEX idx_trepuestos_taller_familia ON public.trepuestos_taller(familia);
CREATE INDEX idx_trepuestos_taller_proveedor ON public.trepuestos_taller(proveedor_id);

CREATE TRIGGER trg_00_empresa BEFORE INSERT ON public.trepuestos_taller FOR EACH ROW EXECUTE FUNCTION fn_set_empresa_id();
CREATE TRIGGER trg_audit_trepuestos_taller AFTER INSERT OR DELETE OR UPDATE ON public.trepuestos_taller FOR EACH ROW EXECUTE FUNCTION fn_audit_row();
CREATE TRIGGER trg_trepuestos_taller_updated_at BEFORE UPDATE ON public.trepuestos_taller FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE public.trepuestos_taller ENABLE ROW LEVEL SECURITY;
CREATE POLICY p_empresa ON public.trepuestos_taller AS RESTRICTIVE FOR ALL TO public
  USING (empresa_id = (SELECT fn_mi_empresa_id())) WITH CHECK (empresa_id = (SELECT fn_mi_empresa_id()));
CREATE POLICY trepuestos_taller_select ON public.trepuestos_taller FOR SELECT
  USING (fn_rol_en(ARRAY['admin','jefe_trafico','jefe_mantenimiento','tecnico']));
CREATE POLICY trepuestos_taller_insert ON public.trepuestos_taller FOR INSERT
  WITH CHECK (fn_rol_en(ARRAY['admin','jefe_mantenimiento']));
CREATE POLICY trepuestos_taller_update ON public.trepuestos_taller FOR UPDATE
  USING (fn_rol_en(ARRAY['admin','jefe_mantenimiento'])) WITH CHECK (fn_rol_en(ARRAY['admin','jefe_mantenimiento']));
CREATE POLICY trepuestos_taller_delete ON public.trepuestos_taller FOR DELETE
  USING (fn_rol_en(ARRAY['admin','jefe_mantenimiento']));

-- Enlace opcional de los repuestos de una orden con el catálogo
ALTER TABLE public.trepuestos_orden ADD COLUMN repuesto_id uuid REFERENCES public.trepuestos_taller(id) ON DELETE SET NULL;
CREATE INDEX idx_trepuestos_orden_repuesto ON public.trepuestos_orden(repuesto_id);

-- Descuenta stock al pasar a 'instalado' y lo devuelve si deja de estarlo o se borra
CREATE OR REPLACE FUNCTION public.fn_repuesto_orden_stock()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF TG_OP IN ('UPDATE','DELETE') AND OLD.repuesto_id IS NOT NULL AND OLD.estado = 'instalado' THEN
    UPDATE trepuestos_taller SET stock_actual = stock_actual + OLD.cantidad
     WHERE id = OLD.repuesto_id AND empresa_id = OLD.empresa_id;
  END IF;
  IF TG_OP IN ('INSERT','UPDATE') AND NEW.repuesto_id IS NOT NULL AND NEW.estado = 'instalado' THEN
    UPDATE trepuestos_taller SET stock_actual = stock_actual - NEW.cantidad
     WHERE id = NEW.repuesto_id AND empresa_id = NEW.empresa_id;
  END IF;
  RETURN COALESCE(NEW, OLD);
END $$;
REVOKE ALL ON FUNCTION public.fn_repuesto_orden_stock() FROM public, anon, authenticated;
CREATE TRIGGER trg_repuesto_orden_stock
  AFTER INSERT OR DELETE OR UPDATE OF estado, cantidad, repuesto_id ON public.trepuestos_orden
  FOR EACH ROW EXECUTE FUNCTION fn_repuesto_orden_stock();

-- Datos: en producción se movieron aquí los 184 repuestos importados del inventario (PDF OCR)
-- que se habían cargado en productos con categoria REPUESTOS_TALLER, y se borraron de productos.
-- También se dieron de alta 10 prendas en stock_vestuario. Son datos de Barbate y no se repiten aquí.

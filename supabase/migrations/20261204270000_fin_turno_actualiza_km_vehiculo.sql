-- Al registrar el fin de turno, el km final pasa también al vehículo (solo si avanza),
-- para que el siguiente turno parta del kilometraje real.
CREATE OR REPLACE FUNCTION public.fn_registrar_fin_turno(p_inicio_id uuid, p_km_final numeric, p_foto_km_final_url text DEFAULT NULL::text, p_numeros_p10 text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_km_inicial numeric;
  v_vehiculo_id uuid;
BEGIN
  SELECT it.km_inicial, it.vehiculo_id INTO v_km_inicial, v_vehiculo_id
  FROM inicios_turno it
  JOIN tpersonal p ON p.id = it.personal_id
  WHERE it.id = p_inicio_id AND p.usuario_id = auth.uid();

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Inicio de turno no encontrado o no pertenece al usuario';
  END IF;

  IF p_km_final IS NULL OR p_km_final < 0 THEN
    RAISE EXCEPTION 'Km final no válido';
  END IF;

  IF v_km_inicial IS NOT NULL AND p_km_final < v_km_inicial THEN
    RAISE EXCEPTION 'El km final (%) no puede ser menor que el inicial (%)', p_km_final, v_km_inicial;
  END IF;

  UPDATE inicios_turno
  SET km_final = p_km_final,
      foto_km_final_url = COALESCE(p_foto_km_final_url, foto_km_final_url),
      numeros_p10 = NULLIF(btrim(p_numeros_p10), ''),
      fin_turno_at = now()
  WHERE id = p_inicio_id;

  -- Kilometraje del vehículo (solo si avanza)
  IF v_vehiculo_id IS NOT NULL THEN
    UPDATE tvehiculos SET km_actual = p_km_final, updated_at = now()
    WHERE id = v_vehiculo_id AND (km_actual IS NULL OR km_actual < p_km_final);
  END IF;
END;
$function$;

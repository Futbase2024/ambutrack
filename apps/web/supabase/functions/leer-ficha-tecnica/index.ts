// =====================================================
// EDGE FUNCTION: leer-ficha-tecnica
// Lee con Claude la tarjeta ITV (ficha técnica) de un vehículo, en PDF o foto,
// y devuelve sus datos para rellenar el formulario de vehículo.
//
// No escribe nada en la base de datos: la web enseña los datos en el
// formulario y el usuario los revisa antes de guardar.
//
// Quién puede usarla: quien puede dar de alta vehículos
// (admin, jefe_trafico, jefe_mantenimiento, administrativo).
// Secreto necesario: ANTHROPIC_API_KEY
//
// Deploy: supabase functions deploy leer-ficha-tecnica
// =====================================================

import Anthropic from 'npm:@anthropic-ai/sdk';
import { PDFDocument } from 'npm:pdf-lib@1.17.1';
import { createClient } from 'jsr:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const ROLES = ['admin', 'jefe_trafico', 'jefe_mantenimiento', 'administrativo'];
const TIPOS_IMAGEN = ['image/jpeg', 'image/png', 'image/webp'];
const TIPO_PDF = 'application/pdf';
const MAX_PAGINAS = 6;
// 10 MB de PDF / 5 MB por imagen (en base64 ocupa ~4/3)
const MAX_BASE64_PDF = Math.floor((10 * 1024 * 1024 * 4) / 3);
const MAX_BASE64_IMAGEN = Math.floor((5 * 1024 * 1024 * 4) / 3);

/** Campos de texto que devuelve la lectura (todos como texto; "" si no aparece) */
const CAMPOS = {
  matricula: 'Matrícula. Si la casilla "Matrícula" está vacía, la de la etiqueta con código de barras pegada después (p. ej. "2160NNY"). Sin espacios ni guiones.',
  matricula_origen: '"casilla" si salió de la casilla Matrícula, "etiqueta" si de la etiqueta con código de barras, "" si no hay.',
  etiqueta_sufijo: 'Los dígitos que acompañan a la matrícula en la etiqueta del código de barras (p. ej. "060365"), o "".',
  numero_bastidor: 'E. Número de identificación (VIN), 17 caracteres, sin espacios.',
  marca: 'D.1 Marca, tal cual.',
  modelo: 'D.3 Denominación comercial.',
  version: 'D.2 Tipo/Variante/Versión.',
  categoria: 'J. Categoría del vehículo (p. ej. "M1SC").',
  carroceria: 'J.1 Carrocería (p. ej. "SC AF").',
  color: 'R. Color.',
  potencia_kw: 'P.2 Potencia del motor en kW, solo el número entero.',
  cilindrada_cc: 'P.1 Cilindrada en cm³, solo el número.',
  combustible: 'P.3 Tipo de combustible tal cual (D = gasóleo, G = gasolina, E = eléctrico, M/D = mixto/gasóleo...).',
  nivel_emisiones: 'V.9 Nivel de emisiones (p. ej. "EURO 6EA").',
  medida_neumaticos: 'L.2 Dimensiones de los neumáticos: solo la medida principal (p. ej. "235/65 R16C 115R").',
  mma_kg: 'F.2 Masa máxima admisible en circulación (MMA), kg, solo el número.',
  longitud_mm: 'F.6 Longitud total, mm, solo el número.',
  anchura_mm: 'F.5 Anchura total, mm, solo el número.',
  altura_mm: 'F.4 Altura total, mm, solo el número.',
  plazas_sentado: 'S.1 Nº de plazas de asiento, solo el número (de "5 + CAMILLA" → "5").',
  plazas_camilla: 'Camillas que indica S.1 ("5 + CAMILLA" → "1"); "" si no menciona camilla.',
  contrasena_homologacion: 'K.1 Nº de homologación del vehículo completado (si no hay, K).',
  numero_serie_tarjeta: 'Nº de serie impreso de la tarjeta (arriba, junto a "N.º de Serie"), solo dígitos.',
  fecha_emision: 'Fecha de emisión de la tarjeta en formato AAAA-MM-DD.',
} as const;

type Campo = keyof typeof CAMPOS;

interface DocumentoEntrada {
  media_type: string;
  data: string;
}

interface Inspeccion {
  fecha: string;
  valida_hasta: string;
}

interface Lectura {
  campos: Record<Campo, string>;
  inspecciones: Inspeccion[];
  campos_dudosos: string[];
  avisos: string[];
}

class ErrorHttp extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}

function respuesta(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

const NOMBRES = Object.keys(CAMPOS) as Campo[];

const ESQUEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['campos', 'inspecciones', 'campos_dudosos', 'avisos'],
  properties: {
    campos: {
      type: 'object',
      additionalProperties: false,
      required: NOMBRES,
      properties: Object.fromEntries(NOMBRES.map((n) => [n, { type: 'string', description: CAMPOS[n] }])),
    },
    inspecciones: {
      type: 'array',
      description: 'Inspecciones técnicas anotadas en el reverso (casillas Fecha/Validez con sello). Vacía si no hay ninguna.',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['fecha', 'valida_hasta'],
        properties: {
          fecha: { type: 'string', description: 'AAAA-MM-DD' },
          valida_hasta: { type: 'string', description: 'AAAA-MM-DD, o "" si no se lee' },
        },
      },
    },
    campos_dudosos: {
      type: 'array',
      items: { type: 'string', enum: NOMBRES },
      description: 'Campos cuya lectura no es segura (borroso, tapado por un sello...).',
    },
    avisos: {
      type: 'array',
      items: { type: 'string' },
      description: 'Problemas generales en español (no es una tarjeta ITV, falta una cara...).',
    },
  },
} as const;

const INSTRUCCIONES = `Eres un asistente que transcribe tarjetas de inspección técnica (ficha técnica / tarjeta ITV) españolas de ambulancias.

La tarjeta usa los códigos armonizados (A.1, D.1, E, F.2, J, K, L.2, P.1, S.1, V.9...). A menudo la página está girada 90° o 180°: léela en la orientación correcta.

Reglas:
- Copia cada dato tal cual aparece. Si una casilla está vacía, tiene "-" o "-/-", devuelve "".
- En los campos numéricos devuelve solo el primer valor y solo dígitos (de "2100 / 2100 / - / -" → "2100"; de "2690" → "2690").
- La matrícula a veces no está en la casilla impresa, sino en una etiqueta con código de barras añadida al matricular (formato 4 números + 3 consonantes, a veces seguida del final del bastidor). Úsala en ese caso.
- Las fechas siempre en AAAA-MM-DD.
- No inventes: si no se lee, devuelve "" y márcalo como dudoso.
- Si el documento no es una tarjeta ITV, deja los campos vacíos y explícalo en avisos.`;

function validarEntrada(body: unknown): DocumentoEntrada {
  const { media_type, data } = ((body as { documento?: unknown })?.documento ?? {}) as Partial<DocumentoEntrada>;
  if (typeof media_type !== 'string' || (media_type !== TIPO_PDF && !TIPOS_IMAGEN.includes(media_type))) {
    throw new ErrorHttp(400, 'Formato no admitido: usa PDF, JPG, PNG o WEBP');
  }
  if (typeof data !== 'string' || data.length === 0) {
    throw new ErrorHttp(400, 'Archivo vacío');
  }
  const max = media_type === TIPO_PDF ? MAX_BASE64_PDF : MAX_BASE64_IMAGEN;
  if (data.length > max) {
    throw new ErrorHttp(413, media_type === TIPO_PDF ? 'El PDF pasa de 10 MB' : 'La imagen pasa de 5 MB');
  }
  return { media_type, data };
}

async function comprobarPermiso(token: string): Promise<void> {
  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: token } },
  });
  const { data: permitido, error } = await supabase.rpc('fn_rol_en', { p_roles: ROLES });
  if (error || permitido !== true) {
    throw new ErrorHttp(403, 'No tienes permiso para dar de alta vehículos');
  }
}

async function comprobarPdf(base64: string): Promise<void> {
  let pdf: PDFDocument;
  try {
    pdf = await PDFDocument.load(Uint8Array.from(atob(base64), (c) => c.charCodeAt(0)), { ignoreEncryption: true });
  } catch (_) {
    throw new ErrorHttp(422, 'No se pudo abrir el PDF: comprueba que no está dañado ni protegido');
  }
  const total = pdf.getPageCount();
  if (total === 0) {
    throw new ErrorHttp(422, 'El PDF no tiene páginas');
  }
  if (total > MAX_PAGINAS) {
    throw new ErrorHttp(413, `El PDF tiene ${total} páginas: una tarjeta ITV tiene 1 o 2`);
  }
}

/** Año de modelo según el carácter 10 del VIN (ciclo de 30 años, el más reciente que no sea futuro) */
function anioDesdeVin(vin: string): number | null {
  const codigos = 'ABCDEFGHJKLMNPRSTVWXY123456789';
  const c = vin.length === 17 ? vin.charAt(9).toUpperCase() : '';
  const i = codigos.indexOf(c);
  if (i < 0) {
    return null;
  }
  const maximo = new Date().getFullYear() + 1;
  let anio = 2010 + i;
  while (anio > maximo) {
    anio -= 30;
  }
  return anio;
}

function limpiar(campos: Record<string, unknown>): Record<Campo, string> {
  const salida = {} as Record<Campo, string>;
  for (const n of NOMBRES) {
    const v = campos?.[n];
    salida[n] = typeof v === 'string' ? v.trim() : '';
  }
  salida.matricula = salida.matricula.replace(/[\s-]/g, '').toUpperCase();
  salida.numero_bastidor = salida.numero_bastidor.replace(/\s/g, '').toUpperCase();
  return salida;
}

/** Comprobaciones que no dependen de la IA */
function avisosPropios(c: Record<Campo, string>): string[] {
  const avisos: string[] = [];
  if (c.numero_bastidor && c.numero_bastidor.length !== 17) {
    avisos.push(`El bastidor leído (${c.numero_bastidor}) no tiene 17 caracteres: revísalo.`);
  }
  if (c.matricula && !/^\d{4}[BCDFGHJKLMNPRSTVWXYZ]{3}$/.test(c.matricula)) {
    avisos.push(`La matrícula leída (${c.matricula}) no tiene el formato 1234 BCD: revísala.`);
  }
  if (c.matricula_origen === 'etiqueta' && c.etiqueta_sufijo && c.numero_bastidor) {
    if (!c.numero_bastidor.endsWith(c.etiqueta_sufijo)) {
      avisos.push(
        `La etiqueta de la matrícula acaba en ${c.etiqueta_sufijo} pero el bastidor acaba en ` +
          `${c.numero_bastidor.slice(-6)}: puede ser la etiqueta de otro vehículo.`,
      );
    }
  }
  return avisos;
}

async function leer(client: Anthropic, bloque: Anthropic.Beta.BetaContentBlockParam) {
  const stream = client.beta.messages.stream({
    model: 'claude-opus-5-5',
    max_tokens: 8000,
    betas: ['server-side-fallback-2026-07-01'],
    fallbacks: 'default',
    output_config: { effort: 'medium', format: { type: 'json_schema', schema: ESQUEMA } },
    system: INSTRUCCIONES,
    messages: [{ role: 'user', content: [bloque, { type: 'text', text: 'Transcribe la tarjeta ITV.' }] }],
  });
  const mensaje = await stream.finalMessage();
  if (mensaje.stop_reason === 'refusal') {
    throw new ErrorHttp(422, 'No se pudo leer el documento.');
  }
  const texto = mensaje.content.find((b) => b.type === 'text');
  if (!texto || texto.type !== 'text') {
    throw new ErrorHttp(502, 'La lectura vino vacía');
  }
  const lectura = JSON.parse(texto.text) as Lectura;
  if (typeof lectura?.campos !== 'object' || !Array.isArray(lectura?.avisos)) {
    throw new ErrorHttp(502, 'La lectura no tiene el formato esperado');
  }
  return { lectura, mensaje };
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  try {
    const token = req.headers.get('Authorization');
    if (!token) {
      throw new ErrorHttp(401, 'Sesión no válida');
    }
    if (!Deno.env.get('ANTHROPIC_API_KEY')) {
      throw new ErrorHttp(503, 'La lectura con IA no está configurada (falta ANTHROPIC_API_KEY)');
    }
    const documento = validarEntrada(await req.json());
    await comprobarPermiso(token);

    let bloque: Anthropic.Beta.BetaContentBlockParam;
    if (documento.media_type === TIPO_PDF) {
      await comprobarPdf(documento.data);
      bloque = { type: 'document', source: { type: 'base64', media_type: TIPO_PDF, data: documento.data } };
    } else {
      bloque = {
        type: 'image',
        source: { type: 'base64', media_type: documento.media_type as 'image/png', data: documento.data },
      };
    }

    const client = new Anthropic({ apiKey: Deno.env.get('ANTHROPIC_API_KEY'), maxRetries: 1 });
    const { lectura, mensaje } = await leer(client, bloque);

    const campos = limpiar(lectura.campos as unknown as Record<string, unknown>);
    const inspecciones = (Array.isArray(lectura.inspecciones) ? lectura.inspecciones : []).filter(
      (i) => typeof i?.fecha === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(i.fecha),
    );
    const dudosos = (lectura.campos_dudosos ?? []).filter((n) => NOMBRES.includes(n as Campo));
    const avisos = [...lectura.avisos, ...avisosPropios(campos)];

    console.log(
      `📄 leer-ficha-tecnica: ${campos.matricula || 'sin matrícula'} ${campos.numero_bastidor}, ` +
        `in=${mensaje.usage.input_tokens} out=${mensaje.usage.output_tokens}`,
    );
    return respuesta(200, {
      campos,
      anio_fabricacion: anioDesdeVin(campos.numero_bastidor),
      inspecciones,
      campos_dudosos: dudosos,
      avisos,
      modelo: mensaje.model,
    });
  } catch (e) {
    if (e instanceof ErrorHttp) {
      return respuesta(e.status, { error: e.message });
    }
    if (e instanceof Anthropic.RateLimitError) {
      return respuesta(429, { error: 'Servicio de lectura saturado: inténtalo en un minuto' });
    }
    if (e instanceof Anthropic.AuthenticationError) {
      console.error('❌ leer-ficha-tecnica: ANTHROPIC_API_KEY no válida');
      return respuesta(503, { error: 'La lectura con IA no está bien configurada' });
    }
    if (e instanceof Anthropic.APIError) {
      console.error(`❌ leer-ficha-tecnica: API ${e.status}: ${e.message}`);
      return respuesta(502, { error: 'No se pudo leer el documento ahora mismo' });
    }
    console.error('❌ leer-ficha-tecnica:', e);
    return respuesta(500, { error: 'Error inesperado leyendo el documento' });
  }
});

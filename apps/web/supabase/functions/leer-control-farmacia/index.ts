// =====================================================
// EDGE FUNCTION: leer-control-farmacia
// Lee con Claude la hoja "Control caducidad farmacia" (PDF o foto): por cada
// medicamento, su sección, hasta 3 caducidades (mes/año) y el total de unidades.
// Además empareja cada fila con el catálogo de productos (Dogmatil → sulpirida…).
//
// El PDF se parte en páginas que se leen en paralelo. Las páginas sin cabecera de
// sección heredan la última sección de la página anterior.
//
// No escribe nada en la base de datos: la web enseña la revisión y la grabación va
// por la RPC fn_registrar_revision_farmacia.
//
// Quién puede usarla: admin, responsable_farmacia.
// Secreto necesario: ANTHROPIC_API_KEY
// =====================================================

import Anthropic from 'npm:@anthropic-ai/sdk';
import { PDFDocument } from 'npm:pdf-lib@1.17.1';
import { createClient, SupabaseClient } from 'jsr:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const ROLES = ['admin', 'responsable_farmacia'];
const TIPOS_IMAGEN = ['image/jpeg', 'image/png', 'image/webp'];
const TIPO_PDF = 'application/pdf';
const MAX_PAGINAS = 20;
const PARALELO = 6;
const MAX_BASE64_PDF = Math.floor((20 * 1024 * 1024 * 4) / 3);
const MAX_BASE64_IMAGEN = Math.floor((5 * 1024 * 1024 * 4) / 3);
const SIN_CABECERA = /(sin|ninguna) cabecera|cabecera de secci[oó]n|secci[oó]n vac[ií]a/i;

interface DocumentoEntrada {
  media_type: string;
  data: string;
}

interface FilaLeida {
  seccion: string;
  nombre: string;
  caducidades: string[];
  total: number;
  producto: number;
  dudosa: boolean;
}

interface LecturaPagina {
  filas: FilaLeida[];
  avisos: string[];
}

interface Producto {
  id: string;
  nombre: string;
  nombre_comercial: string | null;
  principio_activo: string | null;
  categoria: string | null;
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

const ESQUEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['filas', 'avisos'],
  properties: {
    filas: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['seccion', 'nombre', 'caducidades', 'total', 'producto', 'dudosa'],
        properties: {
          seccion: { type: 'string', description: 'Sección vigente (VIALES, ORALES/BLISTER, SUEROS, NEVERA, POMADAS...) o "" si la página no la muestra.' },
          nombre: { type: 'string', description: 'Nombre tal cual en la hoja, en una línea.' },
          caducidades: { type: 'array', items: { type: 'string' }, description: 'Fechas "M/AA" en el orden de las columnas, sin vacías.' },
          total: { type: 'integer', description: 'Columna TOTAL. -1 si está vacía o ilegible.' },
          producto: { type: 'integer', description: 'Número del producto del catálogo que corresponde, o -1 si ninguno encaja.' },
          dudosa: { type: 'boolean', description: 'true si algún dato o el emparejamiento son dudosos.' },
        },
      },
    },
    avisos: {
      type: 'array',
      items: { type: 'string' },
      description: 'Problemas generales (página cortada, borrosa, no es una hoja de control...). En español.',
    },
  },
} as const;

const INSTRUCCIONES = `Eres un asistente que transcribe la hoja de control de caducidades de la farmacia de una empresa de ambulancias española.

La hoja es una tabla con columnas: nombre del medicamento, CADUCIDAD, CADUCIDAD, CADUCIDAD y TOTAL.
Las filas de cabecera (VIALES, ORALES/BLISTER, SUEROS, NEVERA, POMADAS...) marcan la sección de las filas siguientes.

Reglas:
- Una fila por medicamento. El nombre partido en varias líneas ("ADRENALINA-" / "EPINEFRINA") es UN nombre: "ADRENALINA-EPINEFRINA".
- Si una celda de nombre tiene dos productos distintos en líneas separadas con sus propios totales (p. ej. "AAS" 180 y "ADIRO" 115), son dos filas.
- Si un mismo medicamento tiene varias sub-filas con fechas y totales distintos (p. ej. VENTOLIN con 29 y con 2), devuelve una fila por sub-fila con el mismo nombre.
- Caducidades: copia cada fecha como "M/AA" (mes/año), en el orden de las columnas, saltando las vacías.
- Total: el número de la columna TOTAL (0 si pone 0). -1 si está vacío o no se lee.
- Ignora las filas totalmente vacías, la cabecera "REVISADO POR / FECHA REVISION" y los números de página.
- Sección: la cabecera de sección vigente para esa fila, en MAYÚSCULAS. Si la página empieza sin cabecera, usa "" hasta la primera cabecera que veas.
  NO lo menciones en "avisos": es normal que una página continúe la sección de la anterior y el sistema ya lo resuelve.
- "avisos" es solo para problemas reales: página cortada o borrosa, filas o fechas ilegibles, o un documento que no es la hoja.

Emparejamiento con el catálogo:
- Tras la hoja tienes el catálogo de productos numerado: "número|nombre|nombre comercial|principio activo|categoría".
- En "producto" pon el número del producto que es ese mismo medicamento (marca o principio activo: "DOGMATIL-SULPIRIDE" = sulpirida; "NOLOTIL" = metamizol).
- Respeta la presentación: dosis (20 MG / 40 MG / 1G), volumen (100ML / 500ML) y forma (vial, comprimido, supositorio, pomada) deben encajar. Los viales no son comprimidos.
- Si hay varios candidatos igual de buenos o ninguno encaja con seguridad, elige el más probable y marca "dudosa", o pon -1 si ninguno sirve.
- Si el documento no es una hoja de control de farmacia, devuelve filas vacías y explícalo en avisos.`;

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
    throw new ErrorHttp(413, media_type === TIPO_PDF ? 'El PDF pasa de 20 MB' : 'La imagen pasa de 5 MB');
  }
  return { media_type, data };
}

async function comprobarPermiso(supabase: SupabaseClient): Promise<void> {
  const { data: permitido, error } = await supabase.rpc('fn_rol_en', { p_roles: ROLES });
  if (error || permitido !== true) {
    throw new ErrorHttp(403, 'No tienes permiso para importar el control de farmacia');
  }
}

async function cargarCatalogo(supabase: SupabaseClient): Promise<Producto[]> {
  const { data, error } = await supabase
    .from('productos')
    .select('id, nombre, nombre_comercial, principio_activo, categoria')
    .eq('activo', true)
    .order('nombre');
  if (error) {
    throw new ErrorHttp(502, 'No se pudo cargar el catálogo de productos');
  }
  return (data ?? []) as Producto[];
}

function textoCatalogo(catalogo: Producto[]): string {
  return catalogo
    .map((p, i) => [i, p.nombre, p.nombre_comercial ?? '', p.principio_activo ?? '', p.categoria ?? ''].join('|'))
    .join('\n');
}

async function paginasPdf(base64: string): Promise<string[]> {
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
    throw new ErrorHttp(413, `El PDF tiene ${total} páginas: el máximo es ${MAX_PAGINAS}`);
  }
  const paginas: string[] = [];
  for (let i = 0; i < total; i++) {
    const una = await PDFDocument.create();
    const [copia] = await una.copyPages(pdf, [i]);
    una.addPage(copia);
    paginas.push(await una.saveAsBase64());
  }
  return paginas;
}

async function leerParte(client: Anthropic, bloque: Anthropic.Beta.BetaContentBlockParam, catalogo: string) {
  const stream = client.beta.messages.stream({
    model: 'claude-opus-5-5',
    max_tokens: 32000,
    betas: ['server-side-fallback-2026-07-01'],
    fallbacks: 'default',
    output_config: { effort: 'low', format: { type: 'json_schema', schema: ESQUEMA } },
    system: [
      { type: 'text', text: INSTRUCCIONES },
      { type: 'text', text: `Catálogo de productos:\n${catalogo}`, cache_control: { type: 'ephemeral' } },
    ],
    messages: [{ role: 'user', content: [bloque, { type: 'text', text: 'Transcribe la hoja y empareja cada fila.' }] }],
  });
  const mensaje = await stream.finalMessage();
  if (mensaje.stop_reason === 'refusal') {
    throw new ErrorHttp(422, 'No se pudo leer el documento.');
  }
  if (mensaje.stop_reason === 'max_tokens') {
    throw new ErrorHttp(422, 'Una página tiene demasiadas filas para leerla de una vez.');
  }
  const texto = mensaje.content.find((b) => b.type === 'text');
  if (!texto || texto.type !== 'text') {
    throw new ErrorHttp(502, 'La lectura vino vacía');
  }
  const lectura = JSON.parse(texto.text) as LecturaPagina;
  if (!Array.isArray(lectura?.filas) || !Array.isArray(lectura?.avisos)) {
    throw new ErrorHttp(502, 'La lectura no tiene el formato esperado');
  }
  return { lectura, mensaje };
}

async function enParalelo<T>(tareas: (() => Promise<T>)[]): Promise<T[]> {
  const resultados: T[] = new Array(tareas.length);
  let siguiente = 0;
  const trabajador = async () => {
    while (siguiente < tareas.length) {
      const i = siguiente++;
      resultados[i] = await tareas[i]();
    }
  };
  await Promise.all(Array.from({ length: Math.min(PARALELO, tareas.length) }, trabajador));
  return resultados;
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
    const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, {
      global: { headers: { Authorization: token } },
    });
    await comprobarPermiso(supabase);
    const catalogo = await cargarCatalogo(supabase);
    const textoCat = textoCatalogo(catalogo);

    const bloques: Anthropic.Beta.BetaContentBlockParam[] =
      documento.media_type === TIPO_PDF
        ? (await paginasPdf(documento.data)).map((data) => ({
            type: 'document' as const,
            source: { type: 'base64' as const, media_type: TIPO_PDF, data },
          }))
        : [
            {
              type: 'image' as const,
              source: { type: 'base64' as const, media_type: documento.media_type as 'image/png', data: documento.data },
            },
          ];

    const client = new Anthropic({ apiKey: Deno.env.get('ANTHROPIC_API_KEY'), maxRetries: 1 });
    const partes = await enParalelo(bloques.map((b) => () => leerParte(client, b, textoCat)));

    const filas: Record<string, unknown>[] = [];
    const avisos: string[] = [];
    let seccion = '';
    let entrada = 0;
    let salida = 0;
    partes.forEach(({ lectura, mensaje }, p) => {
      for (const f of lectura.filas) {
        const nombre = typeof f?.nombre === 'string' ? f.nombre.trim() : '';
        if (!nombre) {
          continue;
        }
        if (typeof f.seccion === 'string' && f.seccion.trim()) {
          seccion = f.seccion.trim().toUpperCase();
        }
        const prod = Number.isInteger(f.producto) ? catalogo[f.producto] : undefined;
        filas.push({
          pagina: p + 1,
          seccion: seccion || 'OTROS',
          nombre: nombre.toUpperCase(),
          caducidades: Array.isArray(f.caducidades) ? f.caducidades.filter((c) => typeof c === 'string') : [],
          total: Number.isInteger(f.total) && f.total >= 0 ? f.total : null,
          producto_id: prod?.id ?? null,
          dudosa: f.dudosa === true || (f.producto >= 0 && !prod),
        });
      }
      const prefijo = partes.length > 1 ? `Página ${p + 1}: ` : '';
      // La sección de las páginas sin cabecera se hereda arriba: ese aviso no aporta nada
      avisos.push(...lectura.avisos.filter((a) => !SIN_CABECERA.test(a)).map((a) => prefijo + a));
      entrada += mensaje.usage.input_tokens;
      salida += mensaje.usage.output_tokens;
    });
    console.log(`💊 leer-control-farmacia: ${bloques.length} parte(s), ${filas.length} filas, in=${entrada} out=${salida}`);
    return respuesta(200, { filas, avisos, paginas: bloques.length, modelo: partes[0]?.mensaje.model ?? '' });
  } catch (e) {
    if (e instanceof ErrorHttp) {
      return respuesta(e.status, { error: e.message });
    }
    if (e instanceof Anthropic.RateLimitError) {
      return respuesta(429, { error: 'Servicio de lectura saturado: inténtalo en un minuto' });
    }
    if (e instanceof Anthropic.AuthenticationError) {
      console.error('❌ leer-control-farmacia: ANTHROPIC_API_KEY no válida');
      return respuesta(503, { error: 'La lectura con IA no está bien configurada' });
    }
    if (e instanceof Anthropic.APIError) {
      console.error(`❌ leer-control-farmacia: API ${e.status}: ${e.message}`);
      return respuesta(502, { error: 'No se pudo leer el documento ahora mismo' });
    }
    console.error('❌ leer-control-farmacia:', e);
    return respuesta(500, { error: 'Error inesperado leyendo el documento' });
  }
});

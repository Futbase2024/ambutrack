// Genera EmerTrack_Ambulancias_Barbate.pptx a partir de contenido.js.
// Uso (desde esta carpeta):  npm install pptxgenjs  &&  node generar_pptx.js
// Si existe una captura en capturas/, se inserta; si no, se deja un hueco marcado.

const fs = require('fs');
const path = require('path');
const PptxGenJS = require('pptxgenjs');
const P = require('./contenido.js');

const C = P.colores;
const DIR = __dirname;
const LOGO = path.join(DIR, '../../../web/icons/Icon-512.png');
const FUENTE = 'Arial';
const W = 13.333;
const MX = 0.75;
const total = P.diapositivas.length;

const pptx = new PptxGenJS();
pptx.layout = 'LAYOUT_WIDE';
pptx.title = `${P.marca} · ${P.cliente}`;

const fondoOscuro = { color: C.primarioOscuro };

function pie(s, i, oscuro) {
  const color = oscuro ? 'C7D2FE' : C.textoSuave;
  s.addText(`${P.marca} · ${P.cliente}`, { x: MX, y: 7.0, w: 8, h: 0.3, fontSize: 10, color, fontFace: FUENTE });
  s.addText(`${i + 1} / ${total}`, { x: W - MX - 2, y: 7.0, w: 2, h: 0.3, fontSize: 10, color, align: 'right', fontFace: FUENTE });
}

function cabecera(s, d) {
  s.addText(d.etiqueta.toUpperCase(), {
    x: MX, y: 0.55, w: 3.2, h: 0.36, fontSize: 11, bold: true, color: C.primario, fontFace: FUENTE,
    fill: { color: C.primarioSuave }, align: 'center', charSpacing: 2,
  });
  s.addText(d.titulo, { x: MX, y: 1.0, w: W - 2 * MX, h: 0.8, fontSize: 32, bold: true, color: C.texto, fontFace: FUENTE });
  if (d.intro) {
    s.addText(d.intro, { x: MX, y: 1.8, w: 9.5, h: 0.7, fontSize: 15, color: C.textoSuave, fontFace: FUENTE });
  }
}

function captura(s, c, y) {
  const w = c.movil ? 2.9 : 5.4;
  const h = 7.0 - y - 0.3;
  const x = W - MX - w;
  const archivo = path.join(DIR, c.archivo);
  if (fs.existsSync(archivo)) {
    s.addImage({ path: archivo, x, y, w, h, sizing: { type: 'cover', w, h } });
    s.addShape(pptx.ShapeType.roundRect, { x, y, w, h, rectRadius: 0.1, line: { color: C.borde, width: 1 } });
  } else {
    s.addText(`${c.texto}\n${c.archivo}`, {
      x, y, w, h, fontSize: 12, color: C.textoSuave, align: 'center', fontFace: FUENTE,
      fill: { color: C.fondo }, line: { color: C.borde, width: 1.5, dashType: 'dash' },
    });
  }
  return w;
}

const plantillas = {
  portada(s, d) {
    s.background = fondoOscuro;
    s.addImage({ path: LOGO, x: MX + 0.2, y: 2.0, w: 3.3, h: 3.3 });
    const x = 4.9;
    s.addText(d.titulo, { x, y: 1.6, w: 8, h: 1.0, fontSize: 56, bold: true, color: 'FFFFFF', fontFace: FUENTE });
    s.addText(d.subtitulo, { x, y: 2.6, w: 8, h: 0.6, fontSize: 24, bold: true, color: 'FFFFFF', fontFace: FUENTE });
    s.addText(d.lema, { x, y: 3.2, w: 8, h: 0.5, fontSize: 16, color: 'C7D2FE', fontFace: FUENTE });
    s.addText('PRESENTACIÓN PARA', { x, y: 4.3, w: 8, h: 0.35, fontSize: 12, color: 'C7D2FE', charSpacing: 2, fontFace: FUENTE });
    s.addText(P.cliente, { x, y: 4.65, w: 8, h: 0.55, fontSize: 22, bold: true, color: 'FFFFFF', fontFace: FUENTE });
    s.addText(P.fecha, { x, y: 5.2, w: 8, h: 0.4, fontSize: 14, color: 'C7D2FE', fontFace: FUENTE });
  },
  puntos(s, d) {
    cabecera(s, d);
    const y = d.intro ? 2.6 : 2.0;
    const anchoCaptura = d.captura ? captura(s, d.captura, y) + 0.5 : 0;
    const w = W - 2 * MX - anchoCaptura;
    const alto = (6.8 - y) / d.puntos.length;
    d.puntos.forEach((p, n) => {
      const py = y + n * alto;
      s.addText(String(n + 1), {
        x: MX, y: py, w: 0.4, h: 0.4, fontSize: 13, bold: true, color: C.primario, align: 'center',
        fill: { color: C.primarioSuave }, fontFace: FUENTE,
      });
      s.addText([
        { text: p.t, options: { fontSize: 16, bold: true, color: C.texto, breakLine: true } },
        { text: p.d, options: { fontSize: 13, color: C.textoSuave } },
      ], { x: MX + 0.6, y: py - 0.05, w: w - 0.6, h: alto - 0.05, valign: 'top', fontFace: FUENTE });
    });
  },
  dos(s, d) {
    cabecera(s, d);
    const w = (W - 2 * MX - 0.4) / 2;
    d.columnas.forEach((c, n) => {
      const x = MX + n * (w + 0.4);
      const verde = n === 1;
      s.addShape(pptx.ShapeType.roundRect, {
        x, y: 2.7, w, h: 4.0, rectRadius: 0.15,
        fill: { color: verde ? C.secundarioSuave : C.fondo }, line: { color: verde ? 'A7F3D0' : C.borde, width: 1 },
      });
      s.addText(c.t, { x: x + 0.35, y: 2.9, w: w - 0.7, h: 0.5, fontSize: 22, bold: true,
        color: verde ? C.secundario : C.primario, fontFace: FUENTE });
      s.addText(c.sub, { x: x + 0.35, y: 3.4, w: w - 0.7, h: 0.35, fontSize: 12, color: C.textoSuave, fontFace: FUENTE });
      s.addText(c.puntos.map((p) => ({ text: `✓  ${p}`, options: { breakLine: true } })), {
        x: x + 0.35, y: 3.9, w: w - 0.7, h: 2.6, fontSize: 15, color: C.texto, valign: 'top',
        paraSpaceAfter: 8, fontFace: FUENTE,
      });
    });
  },
  flujo(s, d) {
    cabecera(s, d);
    const hueco = 0.3;
    const w = (W - 2 * MX - hueco * (d.pasos.length - 1)) / d.pasos.length;
    d.pasos.forEach((p, n) => {
      const x = MX + n * (w + hueco);
      s.addShape(pptx.ShapeType.roundRect, { x, y: 2.5, w, h: 3.6, rectRadius: 0.15, fill: { color: 'FFFFFF' },
        line: { color: C.borde, width: 1 } });
      s.addShape(pptx.ShapeType.ellipse, { x: x + 0.25, y: 2.75, w: 0.5, h: 0.5, fill: { color: C.primario } });
      s.addText(String(n + 1), { x: x + 0.25, y: 2.75, w: 0.5, h: 0.5, fontSize: 15, bold: true, color: 'FFFFFF',
        align: 'center', fontFace: FUENTE });
      s.addText(p.t, { x: x + 0.2, y: 3.4, w: w - 0.4, h: 0.45, fontSize: 16, bold: true, color: C.texto, fontFace: FUENTE });
      s.addText(p.d, { x: x + 0.2, y: 3.85, w: w - 0.4, h: 1.5, fontSize: 12, color: C.textoSuave, valign: 'top',
        fontFace: FUENTE });
      s.addText(p.donde, { x: x + 0.2, y: 5.5, w: 1.3, h: 0.32, fontSize: 10, bold: true, color: C.secundario,
        fill: { color: C.secundarioSuave }, align: 'center', fontFace: FUENTE });
      if (n < d.pasos.length - 1) {
        s.addText('→', { x: x + w - 0.05, y: 2.75, w: 0.4, h: 0.4, fontSize: 18, bold: true, color: C.primario,
          align: 'center', fontFace: FUENTE });
      }
    });
  },
  separador(s, d) {
    s.background = fondoOscuro;
    s.addText(d.titulo, { x: MX, y: 2.6, w: W - 2 * MX, h: 1.1, fontSize: 54, bold: true, color: 'FFFFFF', fontFace: FUENTE });
    s.addText(d.subtitulo, { x: MX, y: 3.7, w: W - 2 * MX, h: 0.6, fontSize: 22, color: 'C7D2FE', fontFace: FUENTE });
  },
  cierre(s, d) {
    s.background = fondoOscuro;
    s.addText(d.titulo, { x: MX, y: 0.9, w: W - 2 * MX, h: 0.9, fontSize: 40, bold: true, color: 'FFFFFF', fontFace: FUENTE });
    d.puntos.forEach((p, n) => {
      const y = 2.2 + n * 0.85;
      s.addShape(pptx.ShapeType.ellipse, { x: MX, y, w: 0.5, h: 0.5, fill: { color: C.primario }, line: { color: 'C7D2FE' } });
      s.addText(String(n + 1), { x: MX, y, w: 0.5, h: 0.5, fontSize: 15, bold: true, color: 'FFFFFF', align: 'center',
        fontFace: FUENTE });
      s.addText(p, { x: MX + 0.75, y, w: 11, h: 0.5, fontSize: 20, color: 'FFFFFF', fontFace: FUENTE });
    });
    s.addText(`${P.marca} · ${d.contacto}`, { x: MX, y: 5.9, w: 8, h: 0.4, fontSize: 16, color: 'C7D2FE', fontFace: FUENTE });
  },
};

P.diapositivas.forEach((d, i) => {
  const s = pptx.addSlide();
  plantillas[d.tipo](s, d);
  pie(s, i, ['portada', 'separador', 'cierre'].includes(d.tipo));
  if (d.notas) s.addNotes(d.notas);
});

pptx.writeFile({ fileName: path.join(DIR, 'EmerTrack_Ambulancias_Barbate.pptx') })
  .then((f) => console.log(`✅ Generado: ${f}`));

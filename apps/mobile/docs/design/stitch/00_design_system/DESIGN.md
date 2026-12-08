---
name: "AmbuTrack"
description: "Sistema de diseño médico profesional, de alto contraste y lectura rápida para personal de ambulancias en España (iOS y Android)."
---

> Exportado de Google Stitch el 08/12/2026. Fuente de verdad de los tokens del rediseño móvil.

## Overview

**AmbuTrack** está diseñada para conductores y técnicos sanitarios que operan en la calle, con prisa, a menudo de pie junto a la ambulancia o con guantes. La interfaz prioriza la claridad inmediata, el contraste elevado y los objetivos táctiles amplios (mínimo 48px de alto), evitando cualquier elemento decorativo que compita con la acción principal de cada pantalla.

El estilo visual es **Médico Profesional y Limpio**: superficies blancas y gris muy claro (`#F8FAFC`), esquinas redondeadas suaves (12–16px), sombras sutiles y jerarquía tipográfica directa con **Inter** como familia principal.

## Colors

```yaml
colors:
  primary: "#1E40AF"
  on-primary: "#FFFFFF"
  primary-soft: "#EFEFFF"
  on-primary-soft: "#001453"
  secondary: "#059669"
  on-secondary: "#002114"
  secondary-soft: "#ECFDF5"
  success: "#0B835C"
  warning: "#A06707"
  error: "#D23C3C"
  info: "#3370D5"
  emergency: "#DC2626"
  surface: "#F8FAFC"
  surface-card: "#FFFFFF"
  surface-subtle: "#F1F5F9"
  on-surface: "#111827"
  on-surface-muted: "#6B7280"
  outline: "#E5E7EB"
```

## Typography

Inter en toda la app; JetBrains Mono para matrículas, DNI e identificadores técnicos.

```yaml
typography:
  headline-lg: { fontFamily: Inter, fontSize: 24px, fontWeight: 700, lineHeight: 30px, letterSpacing: -0.3px }
  headline-md: { fontFamily: Inter, fontSize: 20px, fontWeight: 700, lineHeight: 26px, letterSpacing: -0.2px }
  body-lg:     { fontFamily: Inter, fontSize: 16px, fontWeight: 400, lineHeight: 24px }
  body-md:     { fontFamily: Inter, fontSize: 15px, fontWeight: 400, lineHeight: 22px }
  label-lg:    { fontFamily: Inter, fontSize: 16px, fontWeight: 600, lineHeight: 20px }
  label-md:    { fontFamily: Inter, fontSize: 13px, fontWeight: 500, lineHeight: 18px }
  label-sm:    { fontFamily: Inter, fontSize: 12px, fontWeight: 500, lineHeight: 16px, letterSpacing: 0.1px }
  mono-md:     { fontFamily: JetBrains Mono, fontSize: 14px, fontWeight: 500, lineHeight: 20px }
```

## Layout & Spacing

Base 390×844. Márgenes de 24px en acceso/formularios y 16px en listados densos. Controles interactivos de 48px de alto mínimo. Zonas seguras siempre respetadas.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 24px
```

## Elevation & Depth

Contraste tonal fondo (`#F8FAFC`) / tarjeta (`#FFFFFF`), borde `1px solid #E5E7EB` y sombra `0 2px 8px rgba(17, 24, 39, 0.04)`. Sin sombras pesadas ni desenfoques.

## Shapes

Tarjetas 12–16px, botones e inputs 10–12px, badges pill (9999px) ajustados al ancho del texto.

```yaml
rounded:
  sm: 8px
  DEFAULT: 10px
  md: 12px
  lg: 16px
  xl: 20px
  full: 9999px
```

## Motion

```yaml
motion:
  state-change:  { duration: 120ms, timingFunction: ease-out }
  surface-enter: { duration: 220ms, timingFunction: "cubic-bezier(0.2, 0, 0, 1)" }
```

## Voice & Content

- Español de España, directo, profesional y calmado.
- Tipo oración en títulos, etiquetas y botones; nombres de personas SIEMPRE EN MAYÚSCULAS.
- Botones con verbos de acción (`Entrar`, `Iniciar servicio`, `Registrar incidencia`).
- Datos realistas: hospitales españoles, matrículas `1234-ABC`, DNI con letra.

## Components (sticker sheets de Stitch)

- **Badge**: `badge-numeric`, `badge-dot`
- **Button**: `button-primary`, `button-tertiary`, `button-icon`, `button-with-icon`
- **Input Field**: `input-field-text`, `input-field-password`, `input-field-icon`
- **Typography**: `typography-display`, `typography-body`, `typography-label`

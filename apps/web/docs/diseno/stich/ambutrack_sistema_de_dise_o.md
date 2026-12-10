---
name: "AmbuTrack Design System"
description: "Sistema de diseño profesional y de alto contraste para la gestión integral de transporte sanitario en España."
---

## Overview

AmbuTrack es una plataforma SaaS de escritorio diseñada para coordinadores, despachadores, gestores de flota y administradores de empresas de ambulancias en España. La interfaz prioriza la densidad informativa sin ruido visual, ofreciendo una lectura rápida y tranquila durante jornadas prolongadas en monitores de 1440–1920 px.

El estilo combina la precisión clínica de un entorno médico con la limpieza estructural de herramientas SaaS modernas como Linear o Vercel Dashboard: superficies blancas nítidas sobre un fondo gris muy suave, bordes finos de 1 px, sombras casi imperceptibles y color reservado exclusivamente para acciones principales, jerarquía de marca y semántica de estado.

## Colors

La paleta parte del azul médico institucional (`#1E40AF`) como color primario para acciones principales, navegación activa e identidad de marca, acompañado del verde salud (`#059669`) como color secundario para confirmaciones positivas y acciones de edición.

- **Superficies neutras:** Fondo de página en gris pizarra muy claro (`#F8FAFC`), tarjetas en blanco puro (`#FFFFFF`) y superficies sutiles (`#F1F5F9`) para cabeceras de tabla, hover y agrupaciones secundarias.
- **Texto y bordes:** Texto principal en gris carbón profundo (`#111827`) para máximo contraste, texto secundario en gris neutro (`#6B7280`) y bordes de 1 px en `#E5E7EB`.
- **Semántica y prioridades:** Colores diferenciados y de alto contraste para estados operativos (éxito, aviso, error, información, emergencia) y niveles de prioridad (alta, media, baja), además de fondos suaves al 10% de opacidad para badges en píldora.

```yaml
colors:
  primary: "#1E40AF"
  on-primary: "#FFFFFF"
  primary-soft: "#EFEFFF"
  on-primary-soft: "#1E40AF"
  secondary: "#059669"
  secondary-soft: "#ECFDF5"
  success: "#0B835C"
  success-soft: "#F4FBF8"
  warning: "#A06707"
  warning-soft: "#FEF9F0"
  error: "#D23C3C"
  error-soft: "#FFF9F9"
  info: "#3370D5"
  info-soft: "#F8FBFF"
  emergency: "#DC2626"
  emergency-soft: "#FEE2E2"
  priority-high: "#EA580C"
  priority-medium: "#D97706"
  priority-low: "#059669"
  inactive: "#6B7280"
  surface-page: "#F8FAFC"
  surface: "#FFFFFF"
  on-surface: "#111827"
  on-surface-muted: "#6B7280"
  surface-subtle: "#F1F5F9"
  surface-erp-bar: "#F9FAFB"
  surface-erp-header: "#F0F2F5"
  surface-erp-hover: "#F3F4F6"
  surface-erp-selected: "#F0F4FF"
  outline: "#E5E7EB"
  outline-strong: "#D1D5DB"
  on-surface-header: "#333333"
  on-surface-status: "#4B5563"
  disabled: "#9CA3AF"
```

## Typography

Se utiliza **Inter** para toda la interfaz por su legibilidad en tablas densas y **JetBrains Mono** para matrículas (`1234-ABC`), DNI con letra, códigos de servicio e identificadores técnicos. Todas las cifras métricas, horas y contadores aplican `tabular-nums` para mantener la alineación vertical.

Icons: Material Symbols Rounded

```yaml
typography:
  kpi-value:
    fontFamily: "Inter"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.5px
  page-title:
    fontFamily: "Inter"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 32px
    letterSpacing: -0.3px
  section-title:
    fontFamily: "Inter"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 26px
    letterSpacing: -0.2px
  body-semibold:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
  body-medium:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
  body:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
  table-cell:
    fontFamily: "Inter"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 18px
  erp-status:
    fontFamily: "Inter"
    fontSize: 12.5px
    fontWeight: 500
    lineHeight: 16px
  table-header:
    fontFamily: "Inter"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
  label:
    fontFamily: "Inter"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
  erp-header:
    fontFamily: "Inter"
    fontSize: 11.5px
    fontWeight: 700
    lineHeight: 16px
    letterSpacing: 0.3px
  erp-section:
    fontFamily: "Inter"
    fontSize: 11px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.4px
  mono-code:
    fontFamily: "JetBrains Mono"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
  mono-sm:
    fontFamily: "JetBrains Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
```

## Layout & Spacing

El espacio de trabajo sigue una **rejilla estricta de 8 px** con un margen de página de **24 px**. La estructura común se compone de una barra lateral izquierda fija de **264 px** (plegable a **72 px** con solo iconos) y una barra superior fija de **64 px**. Todos los controles interactivos estándar (botones, inputs, selectores) tienen una altura de **40 px**, y las filas de las tablas de datos miden **48 px** para equilibrar densidad y comodidad de clic.

```yaml
spacing:
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
  page-margin: 24px
  control-h: 40px
  sidebar-w: 264px
  sidebar-collapsed-w: 72px
  topbar-h: 64px
```

## Elevation & Depth

La jerarquía visual se construye mediante separación tonal (`#F8FAFC` frente a tarjetas `#FFFFFF`) y bordes nítidos de **1 px** en `#E5E7EB`, acompañados de una sombra muy sutil (`0 2px 8px rgba(17, 24, 39, 0.04)`). Quedan estrictamente prohibidos los degradados fuertes y el efecto glassmorphism (`backdrop-blur`), garantizando nitidez total en pantallas de escritorio.

## Shapes

Las esquinas redondeadas mantienen un lenguaje técnico y amable: **12 px** para tarjetas y contenedores principales, **10 px** para botones, campos de texto y selectores, y **píldora completa (`9999px`)** para badges de estado ajustados siempre al ancho del texto (nunca estirados al ancho de la celda).

```yaml
rounded:
  sm: 6px
  DEFAULT: 10px
  control: 10px
  card: 12px
  full: 9999px
```

## Motion & Micro-interaction

Las transiciones son breves y funcionales para no ralentizar la operativa diaria de despacho. Los cambios de estado en botones, filas de tabla y badges responden en `120ms`, mientras que la apertura de diálogos modales o menús desplegables se suaviza en `200ms`. Se respeta `prefers-reduced-motion` y no se animan propiedades de geometría.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Idioma y tono:** Español de España, directo, claro y profesional. Sin florituras ni tecnicismos innecesarios.
- **Mayúsculas y formato:** Títulos de página, cabeceras de sección y botones en tipo oración (`Nuevo servicio`, `Exportar listado`). Los nombres propios de personas (conductores, técnicos TES, coordinadores, pacientes) se escriben **SIEMPRE EN MAYÚSCULAS** (ej. `CARLOS MENDOZA RUIZ`).
- **Datos realistas:** Hospitales españoles reales (`Hospital Universitario Virgen del Rocío`, `Hospital Clínico San Carlos`, `Hospital Universitario Reina Sofía`), matrículas españolas (`1234-ABC`), DNI con letra (`48291034-K`), localidades andaluzas (`Sevilla`, `Dos Hermanas`, `Alcalá de Guadaíra`, `Málaga`, `Córdoba`) y tipologías reales (`Diálisis`, `Rehabilitación`, `Alta hospitalaria`, `Consulta externa`).
- **Confirmaciones y errores:** Toda acción destructiva o resultado crítico se presenta en un diálogo modal centrado con icono de 48 px en círculo suave, título, descripción clara y botón a todo el ancho. Nunca se usan snackbars para errores ni borrados.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **Table** → `@components/table.html` — `table-standard`, `table-interactive`, `table-selectable`

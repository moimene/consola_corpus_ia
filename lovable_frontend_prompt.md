# Prompt para Lovable / AI Agent

**Objetivo:** Levantar el Frontend de "EUDI Knowledge Console" implementando el **Garrigues UX Blueprint** v1.0. 
El sistema debe ser **Compliance-by-Design** respecto a la accesibilidad (WCAG AA) y la identidad corporativa.

**Instrucciones Generales:**
1.  Genera la estructura de carpetas exacta definida abajo.
2.  Crea los archivos de configuración (`tokens.json`, `DESIGN_CONTRACT.json`, `CONTRAST_POLICY.md`) tal cual se especifican.
3.  Implementa el script de validación (`ux_contrast_check.py`) y el workflow de GitHub.
4.  Configura el CSS global para usar *exclusivamente* las variables definidas.
5.  **Regla de Oro:** No inventes colores. Usa solo los tokens semánticos definidos.

---

## 1. Estructura de Carpetas Requerida

```text
/
├── .github/
│   └── workflows/
│       └── ux-contrast-check.yml
├── ops/
│   └── ux_contrast_check.py
├── spec/
│   └── ux-blueprint/
│       ├── accessibility/
│       │   └── CONTRAST_POLICY.md
│       ├── contracts/
│       │   └── DESIGN_CONTRACT.json
│       └── tokens/
│           ├── tokens.json
│           └── tokens.css
└── src/
    └── index.css (Importar tokens.css aquí)
```

---

## 2. Definición del Design System (Source of Truth)

Has de crear los siguientes archivos con el contenido exacto:

### A. Política de Contraste (`spec/ux-blueprint/accessibility/CONTRAST_POLICY.md`)
```markdown
# Contrast Policy — Garrigues UX Blueprint
**Versión:** 1.0
**Objetivo:** Impedir combinaciones ilegibles (p. ej. blanco sobre casi blanco o verde sobre verde).

## 1) Regla innegociable
En UI, **todo texto** debe tener contraste suficiente con su fondo (WCAG AA):
- Texto normal: **≥ 4.5:1**
- Texto grande (≥ 24px regular o ≥ 18.66px bold): **≥ 3:1**

## 2) Política de tokens para texto
El texto SOLO puede usar estos tokens semánticos:
- `--g-text-primary`
- `--g-text-secondary`
- `--g-text-inverse`
- `--g-link` / `--g-link-hover`

**Prohibido** usar colores de marca (verdes) directamente en `color:` para texto.

## 3) Reglas de combinación
### Fondos claros (Page, Card, Subtle)
✅ `--g-text-primary`, `--g-text-secondary`, `--g-link`
🚫 `--g-text-inverse`

### Fondos oscuros (Brand BG, Gray 900)
✅ `--g-text-inverse`
🚫 `--g-text-primary`, `--g-text-secondary`
```

### B. Tokens JSON (`spec/ux-blueprint/tokens/tokens.json`)
*(Copia este JSON exacto para garantizar los valores Pantone 3308 C)*
```json
{
  "meta": { "name": "garrigues-ux-blueprint-tokens", "version": "1.0.1", "source": "Manual Identidad Corporativa Ago 2022" },
  "brand": {
    "color": {
      "primary_3308": { "hex": "#004438", "pantone": "3308 C" },
      "bright_green": { "hex": "#009a77" },
      "secondary": { "green_700": { "hex": "#007362" }, "green_300": { "hex": "#6dc1b0" }, "green_100": { "hex": "#d8ece7" }, "gray_900": { "hex": "#4a4a49" }, "gray_600": { "hex": "#878989" }, "gray_400": { "hex": "#b9babb" } },
      "tertiary": { "gray_800": { "hex": "#50564f" }, "gray_300": { "hex": "#B7BFB0" }, "gray_050": { "hex": "#f0f0f0" }, "bluegray_700": { "hex": "#596F7B" }, "bluegray_400": { "hex": "#8da29f" }, "aqua_200": { "hex": "#B9DBD9" } }
    },
    "typography": { "ui": ["Montserrat", "Arial", "system-ui", "sans-serif"], "weights": { "regular": 400, "medium": 500, "bold": 700 } }
  },
  "ui": {
    "text": { "primary": "#4a4a49", "secondary": "#50564f", "inverse": "#ffffff", "link": "#004438", "link_hover": "#007362" },
    "surface": { "page": "#f0f0f0", "card": "#ffffff", "subtle": "#d8ece7" },
    "border": { "default": "#B7BFB0", "subtle": "#b9babb" },
    "action": { "primary_bg": "#004438", "primary_bg_hover": "#007362", "primary_text": "#ffffff" },
    "status": { "info": "#596F7B", "success": "#009a77", "warning": "#878989", "critical": "#4a4a49" },
    "layout": { "grid_base": 4, "radius": { "sm": 6, "md": 10, "lg": 16 }, "space": { "1": 4, "2": 8, "3": 12, "4": 16, "5": 24, "6": 32, "7": 40, "8": 48 } }
  }
}
```

### C. Variables CSS (`spec/ux-blueprint/tokens/tokens.css`)
```css
:root {
  /* Brand */
  --g-brand-3308: #004438;
  --g-brand-bright: #009a77;
  --g-sec-700: #007362;
  --g-sec-300: #6dc1b0;
  --g-sec-100: #d8ece7;
  --g-gray-900: #4a4a49;
  --g-gray-600: #878989;
  --g-gray-400: #b9babb;
  
  /* Text (SOLO estos para color:) */
  --g-text-primary: #4a4a49;
  --g-text-secondary: #50564f;
  --g-text-inverse: #ffffff;
  --g-link: #004438;
  --g-link-hover: #007362;
  
  /* Surfaces */
  --g-surface-page: #f0f0f0;
  --g-surface-card: #ffffff;
  --g-surface-subtle: #d8ece7;
  
  /* Actions */
  --g-action-primary-bg: #004438;
  --g-action-primary-bg-hover: #007362;
  --g-action-primary-text: #ffffff;
  
  /* Typography */
  --g-font-ui: "Montserrat", Arial, system-ui, -apple-system, sans-serif;
}
```

---

## 3. Gobernanza Automática (Quality Gates)

Estos archivos son OBLIGATORIOS para prevenir regresiones en accesibilidad.

### A. Design Contract (`spec/ux-blueprint/contracts/DESIGN_CONTRACT.json`)
Define las reglas que el script de Python validará.
```json
{
  "version": "1.0.0",
  "tokensFile": "spec/ux-blueprint/tokens/tokens.json",
  "contrast": {
    "thresholds": { "normalText": 4.5, "largeText": 3.0 },
    "checks": [
      { "name": "Primary text on page", "fg": "ui.text.primary", "bg": "ui.surface.page", "min": "normalText" },
      { "name": "Primary text on card", "fg": "ui.text.primary", "bg": "ui.surface.card", "min": "normalText" },
      { "name": "Inverse text on primary action", "fg": "ui.text.inverse", "bg": "ui.action.primary_bg", "min": "normalText" }
    ]
  },
  "lint": {
    "scanGlobs": ["src/**/*.*"],
    "ignoreGlobs": ["**/node_modules/**"],
    "forbidRawHexColors": true,
    "forbidNamedColors": ["white", "green", "black"],
    "textColorRules": {
      "allowedCssVars": ["--g-text-primary", "--g-text-secondary", "--g-text-inverse", "--g-link", "--g-link-hover"]
    }
  }
}
```

### B. Contrast Guard Script (`ops/ux_contrast_check.py`)
Crea este script Python en `ops/`. Debe incluir:
1.  Parser de JSON para leer tokens y contrato.
2.  Calculadora de Luminosidad Relativa (fórmula WCAG).
3.  Linter que escanee `src/` buscando `color: #hex` o `color: white` y falle si los encuentra.
*(Usa el código Python completo proporcionado en las especificaciones).*

### C. GitHub Workflow (`.github/workflows/ux-contrast-check.yml`)
```yaml
name: UX Contrast Guard
on: [pull_request]
jobs:
  contrast_guard:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with: { python-version: "3.11" }
      - run: python ops/ux_contrast_check.py
```

---

## 4. Instrucciones de Implementación para React

Al crear componentes (Botones, Tarjetas, Layouts):
1.  Usa siempre clases utilitarias que mapeen a las variables CSS (ej: `text-[var(--g-text-primary)]` o configura Tailwind con estos tokens).
2.  **Botones Primarios**: Fondo `--g-action-primary-bg`, Texto `--g-text-inverse`.
3.  **Tarjetas**: Fondo `--g-surface-card`, Borde `--g-border-subtle`.
4.  **Tipografía**: Usa `--g-font-ui` (Montserrat) para todo.
5.  Asegúrate de que ningún texto use un color "hardcoded". El script `ux_contrast_check.py` fallará el CI si detecta `color: #000`.

**Resultado Esperado:**
Un repositorio React + Vite listo para producción, donde el diseño visual es 100% fiel a Garrigues y es imposible introducir errores de contraste sin romper el build.

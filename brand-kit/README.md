# Sema Agent brand kit

Everything a product team needs to apply the Sema Agent identity: the mark, the wordmark, colour tokens, a terminal theme, and the rules for using them.

Start with [`SPEC.md`](./SPEC.md) and [`sheet.png`](./sheet.png). [`BRAND.md`](./BRAND.md) is the short public summary, including how to write the name.

| File | What it is |
|---|---|
| `mark.svg`, `mark-16.svg`, `mark-32.svg`, `mark-blue.svg` | The σ mark. The lamp is a separate element with class `lamp`, so its colour can follow state. |
| `wordmark.svg`, `lockup.svg`, `lockup-compact.svg`, `lockup-stacked.svg` | The Sema Agent wordmark and three lockups. |
| `favicon.svg`, `icon.svg`, `icon-light.svg`, `og.svg` | Favicon, app icons (512, radius 112) and a share-card base. |
| `tokens.css`, `tokens.json` | Colour tokens for dark and light themes, with contrast ratios. |
| `terminal-theme.json`, `terminal-glyphs.json` | Terminal colours (truecolor, 256-colour and 16-colour fallbacks) and glyphs for the start banner and spinner. |
| `activity.html`, `states.html` | The three-dot activity indicator, and the mark's lamp in its four states. |
| `sheet.html`, `sheet.png`, `sheet-light.png` | The full specification sheet. |

The name is **Sema Agent**. The command `sema`, the `SEMA_` prefix, the `.sema` directory and package names don't change.

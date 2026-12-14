# OneWallet Design Direction (Orwal Matte Carbon + One UI Sans)

## Product Identity
- **Name:** OneWallet
- **Visual Language:** True matte obsidian-black surfaces (`#0B0C0E`, `#141517`, `#1B1D20`) with a soft volumetric diagonal dark-blue silk light canvas on the hero sheet (matching Orwal's exact atmospheric style, with selectable per-book mood tints), pure **Samsung One UI Sans** typography (no fallback fonts), and the Blue Star mascot reserved for the Floating Bubble, PIN Lock, and Empty States.
- **Dial:** `ENERGY 1 / RHYTHM 2 / MOTION 2`

## Design Read
> Reading this as: personal mobile expense tracker for Indonesian smartphone users, in an Orwal-inspired matte carbon obsidian style with soft diagonal midnight-blue ambient light and Samsung One UI Sans typography, dial ENERGY 1 / RHYTHM 2 / MOTION 2.

## Palette (WCAG AA Verified)
- `bgPitch`: `#050506` (bottom `+` dock)
- `bgObsidian`: `#0B0C0E` (primary screen canvas)
- `bgCard`: `#141517` (matte graphite card surface, no colored outlines)
- `bgCardInner`: `#1B1D20` (elevated pills and secondary rows)
- `bgEditorWell`: `#0C0D0F` (recessed plain-text note editor)
- `hairline`: `rgba(255,255,255,0.06)` (subtle separation only)
- `textPrimary`: `#F4F5F7` (>17:1 on `#0B0C0E`)
- `textSecondary`: `#8E939C` (>6.2:1 on `#0B0C0E`)
- `textDim`: `#5E636C` (inline editor wallet tags only)
- Semantic micro-signals only:
  - `walletCash`: `#34C759` (Cash 2x2 dot glyph, Cash dot-matrix bar, valid line check)
  - `walletDigital`: `#3B82F6` (Digital 2x2 dot glyph, Digital dot-matrix bar, editor caret)
  - `statusWarn`: `#EAB308` (amber warning triangle & `@shop` pipe `|`)
  - `statusError`: `#EF4444` (blocked line `No price` squircle)

## Typography
- **Font Family:** `OneUISans` (genuine Samsung One UI Sans static weights 400, 500, 600, 700, zero fallback).
- Tabular figures enabled on all currency amounts and counters.

## Purpose-Gate Decisions (R-31)
- **No colored borders:** Hierarchy comes from tonal stepping (`#050506` -> `#0B0C0E` -> `#141517` -> `#1B1D20`), eliminating noisy colored outlines.
- **Diagonal Volumetric Ambient Canvas:** Subtle diagonal silk-like midnight-blue light folds wash softly over obsidian black on the Home hero card (matching the uploaded Orwal phone reference), separating the balance sheet from the pitch-black `+` dock.
- **Frosted Graphite `+` Button:** Single centered matte-metallic dark circular button with top specular rim sheen on the pitch-black dock, keeping visual focus on the balance numeral.
- **2-Row Micro-Dot Matrix Bar:** CustomPainter renders crisp 2-row micro-dots for Cash/Digital budget remaining and the Split-by-Payment slider.

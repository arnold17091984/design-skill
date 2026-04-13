---
name: clone-website
description: Reverse-engineer any website into a pixel-perfect Next.js + shadcn/ui + Tailwind v4 clone using Chrome MCP automation and parallel builder agents.
trigger: /clone-website <url>
trigger_phrases: ["clone website", "replicate site", "rebuild site", "reverse-engineer", "copy this site", "pixel-perfect clone", "サイトをクローン", "サイトを複製"]
requires: ["Chrome MCP (claude --chrome)", "Node.js 20+"]
---

# Website Cloner Skill

Clone any website into a production-ready Next.js application with pixel-perfect fidelity.

**Stack:** Next.js 16 + React 19 + shadcn/ui + Tailwind CSS v4 + TypeScript strict

## Quick Start

```bash
# 1. Create project from template
npx create-next-app@latest my-clone --typescript --tailwind --eslint --app --src-dir
cd my-clone
npx shadcn@latest init

# 2. Launch Claude with Chrome MCP
claude --chrome

# 3. Run the skill
/clone-website https://example.com
```

## Pre-Flight Checks

Before starting, verify:
1. Chrome MCP is available (test with a screenshot command)
2. `npm run build` passes on the clean template
3. Required directories exist:
   - `docs/research/components/`
   - `docs/design-references/`
   - `public/images/`, `public/videos/`, `public/seo/`
   - `src/components/`, `src/types/`, `src/hooks/`

## Phase 1: Reconnaissance

### Screenshots
Capture full-page screenshots at **3 breakpoints**:
- Desktop: 1440×900
- Tablet: 768×1024
- Mobile: 390×844

Save to `docs/design-references/`.

### Global Extraction (Chrome MCP)
Execute in browser to extract design tokens:
```javascript
{
  fonts: [...new Set([...document.querySelectorAll('*')].map(el => getComputedStyle(el).fontFamily))],
  colors: /* extract all unique color values */,
  images: [...document.querySelectorAll('img')].map(img => ({ src: img.src, alt: img.alt, w: img.naturalWidth, h: img.naturalHeight })),
  videos: [...document.querySelectorAll('video')].map(v => ({ src: v.src, poster: v.poster })),
  svgCount: document.querySelectorAll('svg').length,
  favicons: [...document.querySelectorAll('link[rel*="icon"]')].map(l => l.href),
  smoothScroll: !!window.Lenis || !!window.LocomotiveScroll
}
```

### Mandatory Interaction Sweep
Test EVERY interaction — order matters:
1. **Scroll first** — detect scroll-driven animations, parallax, snap, sticky navs
2. **Hover** — button states, card lifts, tooltip triggers
3. **Click** — tabs, dropdowns, modals, accordions, carousels
4. **Responsive** — resize through breakpoints, check layout shifts

**CRITICAL:** Determine interaction model (scroll-driven vs click-driven) BEFORE building.

### Output Artifacts
- `docs/research/PAGE_TOPOLOGY.md` — section order, layout grid, z-index layers
- `docs/research/BEHAVIORS.md` — all interactions with triggers, transitions, durations

## Phase 2: Foundation Build

**Do this manually (not parallelizable) — components depend on these globals.**

1. **Fonts** → Update `src/app/layout.tsx` with extracted font families (Google Fonts or local)
2. **Colors/Spacing** → Update `src/app/globals.css` with oklch design tokens
3. **TypeScript Interfaces** → Create in `src/types/`
4. **SVG Icons** → Extract inline SVGs → `src/components/icons.tsx` as React components
5. **Assets** → Generate `scripts/download-assets.mjs` to batch-download images/videos:
   ```bash
   node scripts/download-assets.mjs
   ```
6. **Verify:** `npm run build` must pass before proceeding

## Phase 3: Component Spec & Parallel Dispatch

**Foreman Pattern:** Extract → Write Spec → Dispatch Builder → Move to next section immediately.

### For Each Section:

#### 3a. Extract with Chrome MCP
Run recursive CSS extraction on each section:
- All `getComputedStyle()` values (exact, not approximated)
- DOM tree with hierarchy
- Text content (verbatim)
- Image metadata (src, alt, dimensions, z-index, position)
- State changes (hover, active, scroll-triggered)

#### 3b. Write Component Spec
Save to `docs/research/components/[ComponentName].spec.md`:

```markdown
# [ComponentName] Specification

## Overview
- Target file: src/components/[ComponentName].tsx
- Screenshot: docs/design-references/[name].png
- Interaction model: static | click-driven | scroll-driven | time-driven

## DOM Structure
(element tree with classes and roles)

## Computed Styles
(exact getComputedStyle values — NOT approximations)

## States & Behaviors
(triggers, before/after styles, transition properties and durations)

## Content
(verbatim text, image paths, video sources)

## Responsive Behavior
(desktop 1440px, tablet 768px, mobile 390px differences)
```

**Complexity budget:** If spec exceeds ~150 lines → split into smaller sub-components.

#### 3c. Dispatch Builder Agent
Launch a builder agent **in an isolated git worktree**:
- Input: the spec file + screenshots + global CSS
- Output: working component that compiles
- Merge back when complete, fix any TypeScript conflicts

### Parallel Execution
Multiple builders run simultaneously. As each completes:
1. Merge worktree to main branch
2. Run `npm run build` — must pass
3. Fix conflicts if any

## Phase 4: Page Assembly

1. Import all components into `src/app/page.tsx`
2. Wire section order per `PAGE_TOPOLOGY.md`
3. Implement page-level behaviors:
   - Scroll animations (IntersectionObserver or scroll libraries)
   - Section transitions
   - Smooth scroll (Lenis if detected in Phase 1)
4. Run `npm run build` — must pass

## Phase 5: Visual QA

### Side-by-Side Comparison
Take screenshots of the clone at all 3 breakpoints. Compare against Phase 1 originals.

### Interaction Testing
Verify every behavior documented in `BEHAVIORS.md`:
- [ ] Navbar scroll behavior (shrink, color change, sticky)
- [ ] Scroll-triggered animations (fade-in, slide, stagger)
- [ ] Hover states on all interactive elements
- [ ] Tab/accordion/modal open/close with transitions
- [ ] Carousel/slider navigation
- [ ] Responsive layout at all breakpoints
- [ ] Smooth scroll feel (if Lenis/Locomotive detected)

### Fix Loop
For each discrepancy:
1. Compare spec vs rendered component
2. Fix in source
3. Re-verify with screenshot
4. Commit atomically

## Common Pitfalls — DO NOT

- **Build click UI when original is scroll-driven** — most expensive mistake
- **Extract only default state** — capture ALL states (tabs, scroll positions, hover)
- **Miss layered images** — check DOM tree for overlays and composition layers
- **Build mockups for videos** — detect `<video>`, Lottie, canvas before building HTML
- **Approximate CSS** — extract exact computed values, not "looks like text-lg"
- **Skip responsive extraction** — test all 3 breakpoints
- **Forget smooth scroll libraries** — Lenis/Locomotive change scroll feel entirely
- **Dispatch builders without spec files** — spec is the contract

## Behaviors to Watch For

- Navbar shrink/color on scroll
- Elements animating into view (fade-up, slide-in, stagger)
- Scroll-snap sections
- Parallax layers
- Hover animations (not just color changes)
- Dropdowns/modals with enter/exit transitions
- Scroll-driven progress indicators
- Auto-playing carousels
- Theme transitions across sections (dark→light)
- Scroll-driven tab switching (IntersectionObserver)

## Code Standards

- TypeScript strict — no `any`, no `as` casts without justification
- PascalCase components, camelCase utilities, kebab-case files
- Tailwind utility classes only — no inline styles
- 2-space indentation, mobile-first responsive
- `npm run build` must pass after every merge
- Pixel-perfect emulation first, customize later

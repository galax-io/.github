<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/SVG/profile-hero-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="./assets/SVG/profile-hero-light.svg" />
    <img src="./assets/SVG/profile-hero-dark.svg" alt="Galaxio Team — One ecosystem. Many moving parts." width="100%" />
  </picture>
</p>

# galax-io/.github

Organization-wide defaults for **Galaxio Team**: the GitHub profile showcase ([`profile/README.md`](profile/README.md)), the static site at [galaxio.org](https://galaxio.org), brand assets, community health files, and reusable CI workflows.

## What Lives Here

| Path | Purpose |
| :-- | :-- |
| [`profile/README.md`](profile/README.md) | Organization showcase rendered on [`github.com/galax-io`](https://github.com/galax-io). |
| [`src/`](src/), [`public/`](public/) | Static [Astro](https://astro.build) site deployed to [`galaxio.org`](https://galaxio.org) in `en`, `ru`, `es-es`, and `es-ar`. |
| [`assets/`](assets/) | Brand kit: vector marks, dark/light profile SVGs, avatars, and PDF logo guide. |
| [`.github/workflows/`](.github/workflows/) | Site CI/deploy/release workflows plus org-wide reusable workflows (`reusable-*.yml`). |
| [`.github/ISSUE_TEMPLATE/`](.github/ISSUE_TEMPLATE/), [`SECURITY.md`](SECURITY.md) | Default issue templates and security policy shared across repositories. |

> **One catalog, two surfaces:** `profile/README.md` and [`src/data/site.ts`](src/data/site.ts) (with all four locales in [`src/i18n/`](src/i18n/)) must list the same public repositories, groups, and statuses. See [`.specify/memory/constitution.md`](.specify/memory/constitution.md).

## Brand Kit — Deep Space Instrument (2026)

Source of truth for site CSS tokens lives in [`src/styles/global.css`](src/styles/global.css). Existing files in `assets/` are public URLs referenced by `profile/README.md` and should not be moved or renamed without updating every reference.

| Token | Dark (default) | Light | Role |
| :-- | :-- | :-- | :-- |
| Background | `#06070C` | `#FAFAFB` | Primary canvas |
| Elevated surface | `#0B0D16` | `#F2F4F8` | Cards, panels, badge label background |
| Hairline / border | `#2E344B` | `#E4E4E7` | Dividers, orbits, pill outlines |
| Primary text | `#ECECEC` | `#0D0D12` | Headings and primary copy |
| Muted text | `#9499AD` | `#52525B` | Subtitles, metadata, captions |
| Accent / ring | `#5B7CFF` | `#0019FF` | Brand mark ring, cobalt highlights |
| Accent fill | `#2643FF` | `#0019FF` | Buttons, release badges, active states |
| Status / string | `#7EE7A4` | `#116329` | Code strings, positive indicators |

- **Typography:** `Onest` (UI & display) + `JetBrains Mono` (code & eyebrows) on `galaxio.org`; system sans & monospace fallbacks inside standalone SVGs for GitHub camo compatibility.
- **Profile SVGs:** [`profile-hero-dark.svg`](assets/SVG/profile-hero-dark.svg) · [`profile-hero-light.svg`](assets/SVG/profile-hero-light.svg) · [`profile-ecosystem-dark.svg`](assets/SVG/profile-ecosystem-dark.svg) · [`profile-ecosystem-light.svg`](assets/SVG/profile-ecosystem-light.svg)
- **Legacy brandbook & avatars:** [`GLX_Team_Logo&style.pdf`](assets/GLX_Team_Logo&style.pdf) · [`brand-colors.svg`](assets/brand-colors.svg) · [`assets/PNG/`](assets/PNG/)

## Local Development & Validation

Requires Node.js >= 24 (`.node-version`) and [Bun](https://bun.sh).

```bash
bun install --frozen-lockfile
bun run dev
```

Before opening a pull request, run the same checks as CI:

```bash
bun run validate
rc=0; for t in scripts/*_test.sh; do bash "$t" || rc=1; done; [ "$rc" = 0 ]
```

Enable local git hooks (Biome formatting and Conventional Commits) once per clone:

```bash
scripts/install-hooks.sh
```

# .github Constitution

## Core Principles

### I. Public and True

This repository is public and is the organization's face: `profile/README.md` on github.com/galax-io and the site at https://galaxio.org.

- Both surfaces MUST describe only public repositories of galax-io, with links to `github.com/galax-io/<repo>`, and MUST state a repository's real status (pre-1.0, research & design, archived) as its own README does.
- They MUST NOT name, link or describe private repositories or the private orchestration (the backlog, the engine, their runs), and MUST NOT announce a capability a repository has not released.
- One exception: a hosted service of the organization that the maintainer has decided to announce. Both surfaces MAY name it, state what it is in one line, say "coming soon" and link its address. They MUST NOT promise dates, prices or features, call its code open, or name the private repositories behind it.
- No secret, token or credential is committed; the site build needs none.

Rationale: whatever is merged is published to every visitor within one deploy; an overclaim or a leak is public at once.

### II. One Catalog, Two Surfaces

The profile tables and the site list the same repositories in the same groups (plugins, AI, platform, method, tooling) and the same archived ones.

- A hosted service is not a repository: it comes first on both surfaces, outside the repository groups.
- Adding, removing, renaming or archiving a repository MUST change `profile/README.md` and `src/data/site.ts` (with the locale strings) in the same pull request.
- The profile references brand files by raw URL on `main` (`assets/SVG/...`); a file in `assets/` MUST NOT be moved or renamed without updating every reference.
- A spec that touches this repository states which surfaces it changes (profile, site, both) and which locales it updates.

Rationale: the two surfaces are read by different audiences and drift silently; `assets/` paths are a public interface of the profile.

### III. Every Locale Complete

The site ships in `en` (default, at `/`), `ru`, `es-es` and `es-ar` (at `/<locale>/`), with canonical and `hreflang` links.

- Every piece of translatable prose MUST live in the locale files under `src/i18n/`, typed by `Strings`, so that a missing translation fails `astro check`. Components MUST NOT hard-code prose; only brand marks and language-neutral labels stay in code.
- Repository names, URLs, code snippets and version lines MUST live once, in `src/data/site.ts`, never in a locale file.
- A new locale MUST be added to every map in `src/i18n/locales.ts` and to `src/i18n/ui.ts`.
- Controls MUST keep an accessible name (`aria-label`), translated where it is prose; decorative graphics stay `aria-hidden`.

Rationale: a page that is complete in one language and stale in another misinforms the readers of that language.

### IV. A Static Site at a Stable Address

- The site MUST stay a static Astro build with no server runtime, served by GitHub Pages from `main` (`.github/workflows/deploy.yml`) at `https://galaxio.org` (`site` in `astro.config.mjs`, `public/CNAME`).
- Changing the domain, the deploy workflow or the URL scheme of the locales is a deliberate change that the maintainer approves first.
- The site MUST NOT add analytics, tracking or third-party scripts without the maintainer's decision. Today its only third-party request is Google Fonts and its only stored state is the theme (`galaxio-theme` in `localStorage`).
- `catalog-info.yaml` (component `github`, type `website`) is changed deliberately, never as a side effect.

Rationale: every push to `main` deploys; links to galaxio.org from other repositories and search engines depend on the address and the locale paths.

### V. The Gate Stays Green (NON-NEGOTIABLE)

For process scripts (`scripts/*_test.sh`) and any added behavioral logic in this repository:

- Every behavior change is driven by a test that failed first, run via the verified commands in `.specify/memory/tdd-profile.md`: a test exists and has been observed failing, for the right reason, before the code that makes it pass; failure output is recorded in `specs/<feature>/tdd/cycle-log.md`.
- Test tasks are not optional: `tasks.md` places each behavior's test task before its implementation task, and the implementation task is not started until the test is red.
- Tests are never weakened, skipped, deleted, or filtered out to reach green. When a test and the code disagree, `spec.md` decides which is wrong.
- Every acceptance criterion in `spec.md` has at least one acceptance test that exercises the real entry point.
- Refactoring happens only on a green suite while keeping behavior tests intact.
- Test strength is verified, not assumed: mutation testing on the changed files where a mutation tool exists, and a deliberate-mutant spot check where it does not.

For every change:

- Every pull request MUST pass `bun run validate`: `biome check`, `astro check` and `astro build`, as `.github/workflows/ci.yml` runs them.
- Files excluded from Biome (`biome.json`) stay excluded on purpose: Markdown, including `README.md`, `profile/` and `AGENTS.md`/`CLAUDE.md`, and the Spec Kit kit (rendered from spec-kit-galaxio-bootstrap).
- TypeScript MUST stay below major 7 until `astro check` supports it (`.github/dependabot.yml` explains why).
- **Documentation-only comments:** Code comments MUST be used strictly for documentation attached to packages or declarations (public API docs, docstrings, generated or contract documentation) and mandatory tool directives (`// Deprecated:`, `//nolint:` with reason, `//go:`, `# shellcheck disable=`, action SHA version pins, or compiler-warning suppressions). Explanatory comments inside function, method, or test bodies — whether explaining what or why, or excusing hacks, workarounds, or unclear code — are FORBIDDEN: fix the underlying code or design so it is self-explanatory. Where code you change holds such a comment, remove it and rework the code it excuses.

Rationale: there are no unit tests for the static Astro markup itself (`bun run validate` catches broken locales and builds); any scripts or behavioral code added here stay verified test-first.

## Governance

- This constitution supersedes every other practice document in the repository; `AGENTS.md` MUST agree with it, and where the two conflict this document wins.
- It is changed by a pull request that the maintainer merges.
- Versioning: MAJOR — a principle is removed or redefined incompatibly; MINOR — a principle is added or materially expanded; PATCH — wording with no change of meaning.
- A plan's Constitution Check names only the principles the change touches.

**Version**: 3.0.0 | **Ratified**: 2026-10-20 | **Last Amended**: 2026-12-29

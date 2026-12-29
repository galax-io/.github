# .github — Agent Guide

Galaxio GitHub organization defaults: the organization profile (`profile/README.md`), the site at https://galaxio.org (Astro) and community health files.

## Role

Maintainer of the galax-io organization's public face: keep what the GitHub profile and the site say about the organization's repositories true and in step with each other.

The principles of this repository are in `.specify/memory/constitution.md`.

## Stack

Astro 7 static site in TypeScript (`astro/tsconfigs/strict`), Node.js >= 24 (`.node-version`, CI uses 26), Bun with `bun.lock` (Node runs Astro); Biome (format and lint; its Astro support is experimental); `@astrojs/check` for type checking; `overrides` in `package.json` pins `@emnapi/runtime`, whose 2.0 beta breaks `astro check`. Deployed to GitHub Pages with the custom domain `galaxio.org` (`public/CNAME`). No runtime server and no test framework; `scripts/theme-check.mjs` is a headless-Chrome browser check over CDP (needs an installed Chrome, not part of `bun run validate`).

## Commands

```bash
# hooks         scripts/install-hooks.sh once per clone (brew install lefthook); the hook runs lefthook.yml, CI checks the same
# install       bun install
# test          bun run typecheck && bun run build
# test          bun run build && bash scripts/check-site.sh
# test          bun run build && node scripts/theme-check.mjs
# test          rc=0; for t in scripts/*_test.sh; do bash "$t" || rc=1; done; [ "$rc" = 0 ]
# dev           bun run dev
```

A change is done when the tests above pass and the jobs of `lefthook.yml`, the formatters and linters, find nothing; run them by hand where the hook does not run. The `# release-check` lines are what the release checks besides: run one when the change touches what it checks.

## Structure

`profile/README.md` -> the organization profile shown on github.com/galax-io (hand-authored, not formatted by Biome); `src/pages/[...locale].astro` -> the single page, generated once per locale; `src/data/site.ts` -> structure of the site: product groups, repository URLs, code snippets, archived repositories; `src/i18n/` -> locales (`locales.ts`) and one `Strings` file per locale (`en`, `ru`, `es-es`, `es-ar`); `src/components/`, `src/layouts/BaseLayout.astro`, `src/styles/global.css` -> UI; `public/` -> served as is (`CNAME`, `favicon.svg`); `assets/` -> brand files referenced by raw GitHub URL from the profile; `.github/workflows/reusable-*.yml` -> reusable CI workflows (`workflow_call`) shared across organization repositories; `renovate/config.cjs` -> what Renovate does in every repository it updates, run by `.github/workflows/version-updates.yml` through `.github/actions/update-versions`; `scripts/verified-demo.sh`, `scripts/check-version-holds.sh` -> the conditions of that run; `scripts/theme-check.mjs` -> headless-Chrome browser check of the theme menu against `dist/`; `scripts/` -> the checks of the rules files and of the Spec Kit kit, and the hook installer; `catalog-info.yaml` -> catalog entry; `SECURITY.md` -> security policy.

## Architecture

One static page rendered per locale: the default locale (`en`) at `/`, the others at `/<locale>/`, with canonical and `hreflang` links in `BaseLayout.astro`. Structure (repositories, URLs, snippets) lives in `src/data/site.ts`; every user-visible string lives in the locale files, typed by `Strings` so a missing translation fails `astro check`. `.github/workflows/deploy.yml` builds with `withastro/action` and deploys every push to `main`; the site's address is set by `site` in `astro.config.mjs` and `public/CNAME`.

## Test Model

There is no unit test runner and there are no unit tests of the site's TypeScript; `bun run validate` runs formatting/lint, type check and build, and does not include the browser check (which needs an installed Chrome and runs as its own step in CI). How each layer runs:

| Layer | What it covers | Run |
|---|---|---|
| type check | every `.astro` and `.ts` file, a translation in every locale | `bun run typecheck` |
| build | the static pages of every locale | `bun run build` |
| site check | the built pages, the profile and the hero images; a version line changes in `src/data/site.ts` and `scripts/check-site.sh` together | `bun run build && bash scripts/check-site.sh` |
| browser | the theme menu across locales, viewports and storage modes against `dist/` | `bun run build && node scripts/theme-check.mjs` |
| script | hermetic bash suites of `scripts/` | `bash scripts/<name>_test.sh` |

## Boundaries

**Always:** preserve backward compat for published public APIs and any downstream consumers. `package.json` + `bun.lock` = dependency truth, `.github/workflows/` = CI/release truth.

**Ask first**, when the task or its spec does not already say so: a new or upgraded dependency, a breaking change of a published API or a serialized format, a change of how a release is built or published, a licence change; here also a change of the domain, the deploy workflow or the URL paths of the locales, a moved or renamed file of `assets/`, and analytics, tracking or a third-party script on the site. Others depend on these, and a published version cannot be taken back. With no one to answer, leave that part undone and say so in the answer.

**Never:** write explanatory comments inside function, method, or test bodies (comments are strictly for package/declaration documentation and mandatory tool directives); when changing code that holds such a comment, remove it and rework the code it excuses.

## Release

The maintainer releases from `galax-io/galaxio-sdlc-backlog` (BCKLG-1297): `scripts/release-build.sh <milestone>` for the
release of a business milestone, the next minor `vX.Y.0`, or `scripts/release.sh .github [vX.Y.Z]` for this repository alone;
a patch is tagged on `release/X.Y.0` after a cherry-pick. Both require the checks of CI green on the commit they tag and
then push the tag. The pushed `vX.Y.Z` tag starts `release.yml`: it refuses a tag that is not on `main` or `release/X.Y.0`
and makes the GitHub Release with git-cliff's notes. A tag starts the `release.yml` of the commit it names, so a
`release/X.Y.0` cut before this workflow had its tag trigger gets `release.yml` and `cliff.toml` cherry-picked first. A
publication that did not finish is started again by hand: `release.yml` with the existing tag.

What a release publishes: a tag and a GitHub Release, no package; its notes come from `git-cliff`. A tag only marks a version: the site is deployed by every push to `main` (`.github/workflows/deploy.yml`), not by a tag.

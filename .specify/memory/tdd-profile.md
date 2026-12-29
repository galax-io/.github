---
detected_at: 78d8ac8
ecosystems: [shell, typescript]
default: shell
stacks:
  shell:
    cwd: .
    runner: bash
    single: null
    file: "bash {file}"
    suite: "bash scripts/check-speckit_test.sh"
    watch: null
    coverage: null
    mutation: null
    acceptance: null
    property: null
    contract: null
    approval: null
    test_glob: "{scripts,.githooks}/*_test.sh"
    exemplar:
      unit: scripts/check-speckit_test.sh
    helpers: []
  typescript:
    cwd: .
    runner: null
    single: null
    file: null
    suite: null
    watch: null
    coverage: null
    mutation: null
    acceptance: "bun run build && node scripts/theme-check.mjs"
    property: null
    contract: null
    approval: null
    test_glob: "src/**/*.test.ts"
    exemplar:
      acceptance: scripts/theme-check.mjs
    helpers: []
verified: [file, suite, acceptance]
suite_baseline: green
suite_seconds: 10
---

# TDD Stack Profile

## Conventions to match

### Shell (`cwd: .`)

- Process scripts under `scripts/` are tested with hermetic bash suites using temporary git repositories and `sha256` verification (`scripts/check-speckit_test.sh`).
- Exemplar: `scripts/check-speckit_test.sh`.

### TypeScript / Astro Static Site (`cwd: .`)

- Static Astro 7.4 site (`src/data/site.ts`, `src/i18n/`, `src/pages/[...locale].astro`) checked on every PR by `bun run validate` (`biome check`, `astro check`, `astro build`), which does not include the browser acceptance check.
- No unit test runner is configured (`runner: null`, no `*.test.*` files in the repository). Typed i18n maps and `.astro` templates are checked at build time by `astro check` (`tsc`), and client-side theme-menu behavior is verified by the headless-Chrome CDP acceptance check (`bun run build && node scripts/theme-check.mjs`, which needs an installed Chrome).
- Exemplar: `scripts/theme-check.mjs`.

## Notes and constraints

- **Observed baselines (green):**
  - `shell` (`1s`): `bash scripts/check-speckit_test.sh` passed (`25 passed, 0 failed`).
  - `typescript` / static gate (`9s` after `bun install --frozen-lockfile --ignore-scripts`): `bun run validate` passed (`biome check`: 23 files clean; `astro check`: 18 files, 0 errors/warnings/hints; `astro build`: 4 static locale pages built).
- **Shell `single: null`:** Bash suites execute whole files via `file: bash {file}`.
- **No unit test runner on `typescript` (`runner: null`):** If behavioral TypeScript helpers are introduced in a future feature, propose adding `bun test` (bundled with `bun@1.4.5`) or `vitest` in that feature's plan rather than scaffolding a runner implicitly. Until then, verify behavioral scripts through `shell`, static site changes through `bun run validate`, and browser behavior through `acceptance`.
- **Missing capabilities (`null`):** No coverage, mutation, property-based, contract, or approval runner is installed (and `acceptance` is null on `shell`); use deliberate-mutant spot checks on shell suites when verifying test strength.

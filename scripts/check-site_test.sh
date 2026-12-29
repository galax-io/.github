#!/usr/bin/env bash
#
# check-site_test.sh — hermetic tests for scripts/check-site.sh.
#
# Contract of scripts/check-site.sh [root]:
# - root defaults to the repository root; reads <root>/src/data/site.ts and <root>/src,
#   <root>/dist/{index.html,ru/index.html,es-es/index.html,es-ar/index.html},
#   <root>/profile/README.md, and <root>/assets/SVG/profile-hero-{dark,light}.svg.
# - uses only bash and standard POSIX tools (no node, bun, or python).
# - prints every failure on its own named line (naming the file/scope and failed check),
#   exits 0 when all checks pass and 1 when one or more fail.

set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
script="$here/check-site.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin"
for forbidden in node bun python python3; do
  printf '#!/usr/bin/env bash\necho "forbidden tool: %s" >&2\nexit 127\n' "$forbidden" >"$tmp/bin/$forbidden"
  chmod +x "$tmp/bin/$forbidden"
done

pass=0
fail=0
d=""
out=""
rc=0
setup_err=""

ok() {
  printf '  ✓ %s\n' "$1"
  pass=$((pass + 1))
}

bad() {
  printf '  ✗ %s\n     %s\n' "$1" "$2"
  fail=$((fail + 1))
}

# replace_first <file> <old> <new> — replaces the first literal match; records setup_err if missing.
replace_first() {
  local file="$1" old="$2" new="$3"
  if ! OLD="$old" NEW="$new" awk '
    BEGIN { old = ENVIRON["OLD"]; new = ENVIRON["NEW"]; done = 0 }
    {
      if (!done && (i = index($0, old)) > 0) {
        $0 = substr($0, 1, i - 1) new substr($0, i + length(old))
        done = 1
      }
      print
    }
    END { if (!done) exit 2 }
  ' "$file" >"$file.tmp"; then
    rm -f "$file.tmp"
    setup_err="replace_first did not find '$old' in $file"
    return 1
  fi
  mv "$file.tmp" "$file"
}

# append_text <file> <line> — appends one line to <file>.
append_text() {
  printf '%s\n' "$2" >>"$1"
}

# flatten_html <file> — collapses an HTML file onto a single line without inter-tag indentation.
flatten_html() {
  local file="$1"
  awk '
    {
      sub(/^[[:space:]]+/, "")
      sub(/[[:space:]]+$/, "")
      printf "%s", $0
    }
    END { printf "\n" }
  ' "$file" >"$file.tmp" && mv "$file.tmp" "$file"
}

write_site_ts() {
  cat >"$1/src/data/site.ts" <<'TS'
export const cloud = {
  name: 'Trantor Cloud',
  url: 'https://trantor.galaxio.org/',
} as const;

export const productNames = [
  'gatling-kafka-plugin',
  'gatling-jdbc-plugin',
  'gatling-amqp-plugin',
  'gatling-picatinny',
  'ai-plugins',
  'galaxio-cli',
  'templates-gatling',
  'galaxio-template-registry',
  'demo-repository',
  'spec-kit-performance',
  'opennfr',
  'sbt-schema-registry-plugin',
  'docker-images',
  'parsec',
  'galaxio-evals',
] as const;

export const archivedNames = ['galaxio-gatling-pro', 'gatling-template.g8'] as const;
TS
}

write_other_src() {
  cat >"$1/src/i18n/en.ts" <<'TS'
export const en = {
  cloud: {
    pill: 'coming soon',
    desc: 'Galaxio cloud service.',
    note: 'Flagship product',
  },
};
TS
  cat >"$1/src/pages/[...locale].astro" <<'ASTRO'
---
import { cloud } from '../data/site';
---
<a href={cloud.url}>{cloud.name}</a>
ASTRO
}

# write_locale_html <file> <locale> — writes a minimal passing built HTML page for <locale>.
write_locale_html() {
  local file="$1" locale="$2"
  local lang all_label pill_suffix cloud_desc cloud_note sbt_text opennfr_exec bs='\'
  case "$locale" in
  en)
    lang="en"
    all_label="All"
    pill_suffix="coming soon"
    cloud_desc="Galaxio cloud service."
    cloud_note="Flagship product"
    sbt_text="Confluent Schema Registry — download, register, and check compatibility of Avro, Protobuf, and JSON Schema on sbt 1 and sbt 2."
    opennfr_exec="Nothing renders or evaluates a document yet."
    ;;
  ru)
    lang="ru"
    all_label="Все"
    pill_suffix="скоро"
    cloud_desc="Облачный сервис Galaxio."
    cloud_note="Главный продукт"
    sbt_text="Confluent Schema Registry — скачивание, регистрация и проверка совместимости схем Avro, Protobuf и JSON Schema для sbt 1 и sbt 2."
    opennfr_exec="Документы пока никто не исполняет."
    ;;
  es-es)
    lang="es-ES"
    all_label="Todos"
    pill_suffix="muy pronto"
    cloud_desc="Servicio en la nube de Galaxio."
    cloud_note="Producto principal"
    sbt_text="Confluent Schema Registry (el registro) — descarga, registra y comprueba la compatibilidad de esquemas Avro, Protobuf y JSON Schema en sbt 1 y sbt 2."
    opennfr_exec="Todavía nada ejecuta un documento."
    ;;
  es-ar)
    lang="es-AR"
    all_label="Todos"
    pill_suffix="muy pronto"
    cloud_desc="Servicio en la nube de Galaxio."
    cloud_note="Producto principal"
    sbt_text="Confluent Schema Registry (el registro) — descarga, registra y comprueba la compatibilidad de esquemas Avro, Protobuf y JSON Schema en sbt 1 y sbt 2."
    opennfr_exec="Todavía nada ejecuta un documento."
    ;;
  esac

  cat >"$file" <<HTML
<!doctype html>
<html lang="${lang}" data-theme="dark">
  <body>
    <main>
      <section class="hero">
        <div class="hero-eyebrows">
          <div class="hero-eyebrow"><span class="eyebrow-dot" aria-hidden="true"></span>Open-source</div>
          <a class="hero-eyebrow hero-eyebrow-cloud" href="https://trantor.galaxio.org/"><span class="eyebrow-dot" aria-hidden="true"></span>Trantor Cloud · ${pill_suffix}</a>
        </div>
        <a class="btn btn-ghost" href="https://github.com/galax-io">GitHub</a>
      </section>
      <section class="block" id="products">
        <div class="bento-block">
          <div class="bento-grid">
            <a class="bento-card bento-card-cloud" href="https://trantor.galaxio.org/">
              <div class="bento-top"><span class="status-pill status-cloud">${pill_suffix}</span></div>
              <div class="bento-title"><span>Trantor Cloud</span><span class="bento-arrow" aria-hidden="true">↗</span></div>
              <p class="bento-desc">${cloud_desc}</p>
            </a>
            <a class="bento-card" href="#product-galaxio-cli" data-open-product="galaxio-cli">
              <div class="bento-title"><span>galaxio-cli</span></div>
            </a>
          </div>
        </div>
        <fieldset class="filter-bar" aria-label="Filter">
          <button type="button" class="filter-pill active" data-filter="all" aria-pressed="true"><span>${all_label}</span><span class="filter-count">16</span></button>
          <button type="button" class="filter-pill" data-filter="cloud" aria-pressed="false"><span>Cloud</span><span class="filter-count">01</span></button>
          <button type="button" class="filter-pill" data-filter="plugins" aria-pressed="false"><span>Plugins</span><span class="filter-count">04</span></button>
          <button type="button" class="filter-pill" data-filter="ai" aria-pressed="false"><span>AI</span><span class="filter-count">01</span></button>
          <button type="button" class="filter-pill" data-filter="platform" aria-pressed="false"><span>Platform</span><span class="filter-count">04</span></button>
          <button type="button" class="filter-pill" data-filter="method" aria-pressed="false"><span>Method</span><span class="filter-count">02</span></button>
          <button type="button" class="filter-pill" data-filter="tooling" aria-pressed="false"><span>Tooling</span><span class="filter-count">04</span></button>
        </fieldset>
        <div class="products-wrap" id="productsList">
          <section class="product-group" id="group-cloud" data-group-id="cloud">
            <header class="product-group-head">
              <h3 class="product-group-label">Cloud<span class="product-group-count">01</span></h3>
              <span class="product-group-note">${cloud_note}</span>
            </header>
            <div class="products">
              <article class="product product-cloud">
                <a class="product-row" href="https://trantor.galaxio.org/"><span class="product-idx">R / 01</span><span class="product-main"><span class="product-name">Trantor Cloud</span><span class="status-pill status-cloud">${pill_suffix}</span><span class="product-summary">${cloud_desc}</span></span><span class="product-arrow" aria-hidden="true">↗</span></a>
              </article>
            </div>
          </section>
          <section class="product-group" id="group-plugins" data-group-id="plugins">
            <div class="products">
              <article class="product" id="product-gatling-kafka-plugin" data-idx="1" open>
                <button type="button" class="product-row" aria-expanded="true"><span class="product-idx">R / 02</span><span class="product-name">gatling-kafka-plugin</span></button>
                <div class="product-body"><ul><li>Avro4s + Schema Registry</li><li>Gatling 3.13.5 · Scala 2.13.18 · Java 17+</li></ul><a href="https://github.com/galax-io/gatling-kafka-plugin#readme">README</a><a href="https://github.com/galax-io/gatling-kafka-plugin">Repository</a></div>
              </article>
              <article class="product" id="product-gatling-jdbc-plugin" data-idx="2">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 03</span><span class="product-name">gatling-jdbc-plugin</span></button>
                <div class="product-body" inert><ul><li>Gatling 3.13.x · Scala 2.13 · Java 17+</li></ul><a href="https://github.com/galax-io/gatling-jdbc-plugin">Repository</a></div>
              </article>
              <article class="product" id="product-gatling-amqp-plugin" data-idx="3">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 04</span><span class="product-name">gatling-amqp-plugin</span></button>
                <div class="product-body" inert><ul><li>Gatling 3.13.x · Scala 2.13 · Java 17+</li></ul><a href="https://github.com/galax-io/gatling-amqp-plugin">Repository</a></div>
              </article>
              <article class="product" id="product-gatling-picatinny" data-idx="4">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 05</span><span class="product-name">gatling-picatinny</span></button>
                <div class="product-body" inert><ul><li>Gatling 3.13.x since 1.12.0 · Scala 2.13 · Java 17+</li></ul><a href="https://github.com/galax-io/gatling-picatinny">Repository</a></div>
              </article>
            </div>
          </section>
          <section class="product-group" id="group-ai" data-group-id="ai">
            <div class="products">
              <article class="product" id="product-ai-plugins" data-idx="5">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 06</span><span class="product-name">ai-plugins</span></button>
                <div class="product-body" inert><ul><li>claude plugin marketplace add galax-io/ai-plugins</li></ul><a href="https://github.com/galax-io/ai-plugins">Repository</a></div>
              </article>
            </div>
          </section>
          <section class="product-group" id="group-platform" data-group-id="platform">
            <div class="products">
              <article class="product" id="product-galaxio-cli" data-idx="6">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 07</span><span class="product-name">galaxio-cli</span></button>
                <div class="product-body" inert><ul><li>report gatling — prints a summary or writes JSON</li></ul><pre><code>curl -fsSL https://raw.githubusercontent.com/galax-io/${bs} galaxio-cli/main/scripts/install.sh | sh</code></pre><a href="https://github.com/galax-io/galaxio-cli">Repository</a></div>
              </article>
              <article class="product" id="product-templates-gatling" data-idx="7">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 08</span><span class="product-name">templates-gatling</span></button>
                <div class="product-body" inert><ul><li>Pack 0.17.1 · Gatling 3.13.5 · Picatinny 1.31.0</li></ul><a href="https://github.com/galax-io/templates-gatling">Repository</a></div>
              </article>
              <article class="product" id="product-galaxio-template-registry" data-idx="8">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 09</span><span class="product-name">galaxio-template-registry</span></button>
                <div class="product-body" inert><ul><li>github:galax-io/galaxio-template-registry</li></ul><a href="https://github.com/galax-io/galaxio-template-registry">Repository</a></div>
              </article>
              <article class="product" id="product-demo-repository" data-idx="9">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 10</span><span class="product-name">demo-repository</span></button>
                <div class="product-body" inert><ul><li>Debug, Stability, MaxPerformance and MixedLoad</li><li>galaxio report gatling</li></ul><pre><code>git clone https://github.com/galax-io/demo-repository.git</code></pre><a href="https://github.com/galax-io/demo-repository">Repository</a></div>
              </article>
            </div>
          </section>
          <section class="product-group" id="group-method" data-group-id="method">
            <div class="products">
              <article class="product" id="product-spec-kit-performance" data-idx="10">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 11</span><span class="product-name">spec-kit-performance</span></button>
                <div class="product-body" inert><ul><li>Spec-driven methodology</li></ul><a href="https://github.com/galax-io/spec-kit-performance">Repository</a></div>
              </article>
              <article class="product" id="product-opennfr" data-idx="11">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 12</span><span class="product-name">opennfr</span></button>
                <div class="product-body" inert><p>Schemas: RequirementSet and EvaluationReport. ${opennfr_exec}</p><ul><li>Apache-2.0 · JSON Schema Draft 2020-12 · v0.19.0</li></ul><a href="https://github.com/galax-io/opennfr">Repository</a></div>
              </article>
            </div>
          </section>
          <section class="product-group" id="group-tooling" data-group-id="tooling">
            <div class="products">
              <article class="product" id="product-sbt-schema-registry-plugin" data-idx="12">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 13</span><span class="product-name">sbt-schema-registry-plugin</span></button>
                <div class="product-body" inert><ul><li>${sbt_text}</li></ul><a href="https://github.com/galax-io/sbt-schema-registry-plugin">Repository</a></div>
              </article>
              <article class="product" id="product-docker-images" data-idx="13">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 14</span><span class="product-name">docker-images</span></button>
                <div class="product-body" inert><ul><li>Docker images</li></ul><a href="https://github.com/galax-io/docker-images">Repository</a></div>
              </article>
              <article class="product" id="product-parsec" data-idx="14">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 15</span><span class="product-name">parsec</span></button>
                <div class="product-body" inert><ul><li>Go 1.25+</li></ul><a href="https://github.com/galax-io/parsec">Repository</a></div>
              </article>
              <article class="product" id="product-galaxio-evals" data-idx="15">
                <button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 16</span><span class="product-name">galaxio-evals</span></button>
                <div class="product-body" inert><ul><li>Behavioral evals</li></ul><a href="https://github.com/galax-io/galaxio-evals">Repository</a></div>
              </article>
            </div>
          </section>
          <div class="archived-note">
            <ul>
              <li><a href="https://github.com/galax-io/galaxio-gatling-pro">galaxio-gatling-pro</a></li>
              <li><a href="https://github.com/galax-io/gatling-template.g8">gatling-template.g8</a></li>
            </ul>
          </div>
        </div>
      </section>
    </main>
    <footer>
      <a href="https://github.com/galax-io">GitHub org</a>
    </footer>
  </body>
</html>
HTML
}

write_profile() {
  cat >"$1/profile/README.md" <<'MD'
<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/galax-io/.github/main/assets/SVG/profile-hero-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/galax-io/.github/main/assets/SVG/profile-hero-light.svg" />
    <img src="https://raw.githubusercontent.com/galax-io/.github/main/assets/SVG/profile-hero-dark.svg" alt="Galaxio Team" width="100%" />
  </picture>
</p>

<p align="center">
  <a href="https://github.com/galax-io">GitHub</a>
</p>

### Cloud

**[Trantor Cloud](https://trantor.galaxio.org/)** — Galaxio cloud service *(coming soon)*.

---

### Start Here

<table width="100%">
  <tr>
    <td width="50%" valign="top">
      <strong><a href="https://github.com/galax-io/galaxio-cli">galaxio-cli</a></strong> · <code>Go</code><br/>
      Scaffold Gatling projects, generate simulations, and print a summary or write JSON with <code>report gatling</code>.<br/><br/>
      <a href="https://github.com/galax-io/galaxio-cli/releases"><img src="https://img.shields.io/github/v/release/galax-io/galaxio-cli" alt="galaxio-cli release" /></a>
    </td>
    <td width="50%" valign="top">
      <strong><a href="https://github.com/galax-io/demo-repository">demo-repository</a></strong> · <code>Docker Compose</code><br/>
      Self-contained multi-protocol E2E stand.<br/><br/>
      <a href="https://github.com/galax-io/demo-repository/releases"><img src="https://img.shields.io/github/v/release/galax-io/demo-repository" alt="demo-repository release" /></a>
    </td>
  </tr>
</table>

### Quickstart

```bash
git clone https://github.com/galax-io/demo-repository.git
```

### Core / Platform

| Repository | Stack | Version | Description |
| :-- | :-- | :-- | :-- |
| [galaxio-cli](https://github.com/galax-io/galaxio-cli) | Go | [![Release](https://img.shields.io/github/v/release/galax-io/galaxio-cli)](https://github.com/galax-io/galaxio-cli/releases) | CLI — scaffolding, generators, and `report gatling` summaries and JSON output. |
| [demo-repository](https://github.com/galax-io/demo-repository) | Scala / Docker | [![Release](https://img.shields.io/github/v/release/galax-io/demo-repository)](https://github.com/galax-io/demo-repository/releases) | Multi-protocol E2E stand with Debug, Stability, MaxPerformance, and `MixedLoad` plus `galaxio report gatling`. |
| [opennfr](https://github.com/galax-io/opennfr) | JSON Schema | [![Release](https://img.shields.io/github/v/release/galax-io/opennfr)](https://github.com/galax-io/opennfr/releases) | Tool-agnostic format with `RequirementSet` and `EvaluationReport` JSON Schema Draft 2020-12; nothing executes a document yet. |
| [sbt-schema-registry-plugin](https://github.com/galax-io/sbt-schema-registry-plugin) | Scala / sbt | [![Release](https://img.shields.io/github/v/release/galax-io/sbt-schema-registry-plugin)](https://github.com/galax-io/sbt-schema-registry-plugin/releases) | SBT plugin for Confluent Schema Registry — download, register, and check compatibility of Avro, Protobuf, and JSON Schema on sbt 1 and sbt 2. |
| [galaxio-evals](https://github.com/galax-io/galaxio-evals) | Node / Docker | [![eval](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2Fgalax-io%2Fgalaxio-evals%2Fmain%2Flatest.json)](https://github.com/galax-io/galaxio-evals) | Behavioral evals. |
| [galaxio-gatling-pro](https://github.com/galax-io/galaxio-gatling-pro) | Archived | - | Moved to `ai-plugins`. |
| [gatling-template.g8](https://github.com/galax-io/gatling-template.g8) | Archived | - | Superseded by `templates-gatling`. |
MD
}

write_hero_svg() {
  local file="$1" stroke="$2" outer="$3"
  cat >"$file" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 320" width="1200" height="320">
  <g transform="rotate(-22 948 162)">
    <ellipse cx="948" cy="162" rx="108" ry="48" fill="none" stroke="${stroke}"/>
    <ellipse cx="948" cy="162" rx="154" ry="70" fill="none" stroke="${stroke}" stroke-dasharray="4 5"/>
    <ellipse cx="948" cy="162" rx="206" ry="96" fill="none" stroke="${stroke}"/>
    <ellipse cx="948" cy="162" rx="252" ry="120" fill="none" stroke="${outer}"/>
  </g>
</svg>
SVG
}

# new_fixture <name> — builds a complete passing repository fixture in $tmp/<name> and sets $d.
new_fixture() {
  d="$tmp/$1"
  setup_err=""
  mkdir -p "$d/src/data" "$d/src/i18n" "$d/src/pages" "$d/dist/ru" "$d/dist/es-es" "$d/dist/es-ar" "$d/profile" "$d/assets/SVG"
  write_site_ts "$d"
  write_other_src "$d"
  write_locale_html "$d/dist/index.html" en
  write_locale_html "$d/dist/ru/index.html" ru
  write_locale_html "$d/dist/es-es/index.html" es-es
  write_locale_html "$d/dist/es-ar/index.html" es-ar
  write_profile "$d"
  write_hero_svg "$d/assets/SVG/profile-hero-dark.svg" "#5B7CFF" "#2E344B"
  write_hero_svg "$d/assets/SVG/profile-hero-light.svg" "#0019FF" "#D4D4D8"
}

run_check() {
  if [ "$#" -gt 0 ]; then
    out="$(PATH="$tmp/bin:$PATH" bash "$script" "$1" 2>&1)"
  else
    out="$(PATH="$tmp/bin:$PATH" bash "$script" 2>&1)"
  fi
  rc=$?
}

# line_has <text> <substr>... — succeeds if one line of <text> contains every fixed substring.
line_has() {
  local haystack="$1" line matched needle
  shift
  [ "$#" -gt 0 ] || return 1
  while IFS= read -r line; do
    matched=1
    for needle in "$@"; do
      if ! grep -qiF -- "$needle" <<<"$line"; then
        matched=0
        break
      fi
    done
    if [ "$matched" -eq 1 ]; then
      return 0
    fi
  done <<<"$haystack"
  return 1
}

# line_has_re <text> <regex> <substr>... — succeeds if one line matches <regex> and every <substr>.
line_has_re() {
  local haystack="$1" pattern="$2" line matched needle
  shift 2
  while IFS= read -r line; do
    grep -qiE -- "$pattern" <<<"$line" || continue
    matched=1
    for needle in "$@"; do
      if ! grep -qiF -- "$needle" <<<"$line"; then
        matched=0
        break
      fi
    done
    if [ "$matched" -eq 1 ]; then
      return 0
    fi
  done <<<"$haystack"
  return 1
}

passes() {
  local name="$1"
  if [ -n "$setup_err" ]; then
    bad "$name" "$setup_err"
    return
  fi
  run_check "$d"
  if [ "$rc" = 0 ]; then
    ok "$name"
  else
    bad "$name" "rc=$rc: $out"
  fi
}

fails() {
  local name="$1"
  shift
  if [ -n "$setup_err" ]; then
    bad "$name" "$setup_err"
    return
  fi
  run_check "$d"
  if [ "$rc" != 1 ]; then
    bad "$name" "rc=$rc, wanted 1: $out"
  elif ! line_has "$out" "$@"; then
    bad "$name" "no failure line matching [$*]: $out"
  else
    ok "$name"
  fi
}

fails_re() {
  local name="$1" pattern="$2"
  shift 2
  if [ -n "$setup_err" ]; then
    bad "$name" "$setup_err"
    return
  fi
  run_check "$d"
  if [ "$rc" != 1 ]; then
    bad "$name" "rc=$rc, wanted 1: $out"
  elif ! line_has_re "$out" "$pattern" "$@"; then
    bad "$name" "no failure line matching /$pattern/ and [$*]: $out"
  else
    ok "$name"
  fi
}

echo "check-site.sh"

echo "passing fixtures"

new_fixture passing-multiline
passes "a passing multiline fixture passes without node, bun, or python"

new_fixture passing-oneline
for f in "$d/dist/index.html" "$d/dist/ru/index.html" "$d/dist/es-es/index.html" "$d/dist/es-ar/index.html"; do
  flatten_html "$f"
done
replace_first "$d/dist/index.html" \
  '<a class="bento-card bento-card-cloud" href="https://trantor.galaxio.org/">' \
  '<a href="https://trantor.galaxio.org/" class="bento-card bento-card-cloud">'
passes "a passing single-line HTML fixture with reordered attributes passes"

new_fixture default-root
if [ ! -f "$script" ]; then
  bad "default root (no argument) checks the repository root" "missing $script"
else
  mkdir -p "$d/scripts"
  cp "$script" "$d/scripts/check-site.sh"
  git init -q "$d"
  out="$(cd "$d" && PATH="$tmp/bin:$PATH" bash scripts/check-site.sh 2>&1)"
  rc=$?
  if [ "$rc" = 0 ]; then
    ok "default root (no argument) checks the repository root"
  else
    bad "default root (no argument) checks the repository root" "rc=$rc: $out"
  fi
fi

new_fixture dynamic-whitelist-add
replace_first "$d/src/data/site.ts" "'gatling-template.g8']" "'gatling-template.g8', 'extra-public-repo']"
append_text "$d/profile/README.md" 'See [extra-public-repo](https://github.com/galax-io/extra-public-repo).'
passes "a repository added to archivedNames in src/data/site.ts is whitelisted"

echo "sources (FR-007)"

new_fixture src-missing-name
replace_first "$d/src/data/site.ts" "Trantor Cloud" "Other Cloud"
fails "missing Trantor Cloud in src/data/site.ts fails" "src/data/site.ts" "Trantor Cloud"

new_fixture src-dup-name-site-ts
append_text "$d/src/data/site.ts" "export const dupName = 'Trantor Cloud';"
fails "Trantor Cloud defined twice in src/data/site.ts fails" "src" "Trantor Cloud"

new_fixture src-dup-name-same-line
replace_first "$d/src/data/site.ts" "name: 'Trantor Cloud'," "name: 'Trantor Cloud', alt: 'Trantor Cloud',"
fails "Trantor Cloud defined twice on one line in src/data/site.ts fails" "src" "Trantor Cloud"

new_fixture src-dup-name-other-file
append_text "$d/src/i18n/en.ts" "export const extra = 'Trantor Cloud';"
fails "Trantor Cloud repeated in another src file fails" "src" "Trantor Cloud"

new_fixture src-missing-url
replace_first "$d/src/data/site.ts" "https://trantor.galaxio.org/" "https://example.invalid/"
fails "missing console URL in src/data/site.ts fails" "src/data/site.ts" "trantor.galaxio.org"

new_fixture src-dup-url-site-ts
append_text "$d/src/data/site.ts" "export const dupUrl = 'https://trantor.galaxio.org/';"
fails "console URL defined twice in src/data/site.ts fails" "src" "trantor.galaxio.org"

new_fixture src-dup-url-same-line
replace_first "$d/src/data/site.ts" "url: 'https://trantor.galaxio.org/'," "url: 'https://trantor.galaxio.org/', alt: 'https://trantor.galaxio.org/',"
fails "console URL defined twice on one line in src/data/site.ts fails" "src" "trantor.galaxio.org"

new_fixture src-dup-url-other-file
append_text "$d/src/pages/[...locale].astro" '<a href="https://trantor.galaxio.org/">cloud</a>'
fails "console URL repeated in another src file fails" "src" "trantor.galaxio.org"

new_fixture src-dup-host-other-file
append_text "$d/src/pages/[...locale].astro" '<span>trantor.galaxio.org</span>'
fails "bare console host repeated in another src file fails" "src" "trantor.galaxio.org"

echo "missing files"

new_fixture missing-dist-es-ar
rm "$d/dist/es-ar/index.html"
fails "missing dist/es-ar/index.html fails" "dist/es-ar/index.html"

new_fixture missing-profile
rm "$d/profile/README.md"
fails "missing profile/README.md fails" "profile/README.md"

new_fixture missing-svg-light
rm "$d/assets/SVG/profile-hero-light.svg"
fails "missing profile-hero-light.svg fails" "profile-hero-light.svg"

echo "built HTML: Trantor Cloud places, copy, order, counters, numbers (US2)"

new_fixture hero-pill-missing-url
replace_first "$d/dist/index.html" \
  '<a class="hero-eyebrow hero-eyebrow-cloud" href="https://trantor.galaxio.org/">' \
  '<a class="hero-eyebrow hero-eyebrow-cloud" href="#products">'
fails "hero pill missing console link fails" "dist/index.html" "hero"

new_fixture hero-pill-missing-name
replace_first "$d/dist/index.html" 'Trantor Cloud · coming soon' 'Cloud · coming soon'
fails "hero pill missing Trantor Cloud fails even when present elsewhere" "dist/index.html" "hero" "Trantor Cloud"

new_fixture hero-pill-missing-en-suffix
replace_first "$d/dist/index.html" 'Trantor Cloud · coming soon' 'Trantor Cloud · preview'
fails "hero pill missing coming soon in en fails even when present elsewhere" "dist/index.html" "coming soon"

new_fixture hero-pill-missing-ru-suffix
replace_first "$d/dist/ru/index.html" 'Trantor Cloud · скоро' 'Trantor Cloud · coming soon'
fails "hero pill missing скоро in ru fails" "dist/ru/index.html" "скоро"

new_fixture hero-pill-missing-es-es-suffix
replace_first "$d/dist/es-es/index.html" 'Trantor Cloud · muy pronto' 'Trantor Cloud · coming soon'
fails "hero pill missing muy pronto in es-es fails" "dist/es-es/index.html" "muy pronto"

new_fixture card-missing-url
replace_first "$d/dist/index.html" \
  '<a class="bento-card bento-card-cloud" href="https://trantor.galaxio.org/">' \
  '<a class="bento-card bento-card-cloud" href="#group-cloud">'
fails "bento-card-cloud missing console link fails" "dist/index.html" "bento-card-cloud"

new_fixture card-has-data-open
replace_first "$d/dist/index.html" \
  '<a class="bento-card bento-card-cloud" href="https://trantor.galaxio.org/">' \
  '<a class="bento-card bento-card-cloud" href="https://trantor.galaxio.org/" data-open-group="cloud">'
fails "bento-card-cloud with data-open-group fails" "dist/index.html" "bento-card-cloud" "data-open"

new_fixture card-not-first
replace_first "$d/dist/index.html" \
  '<div class="bento-grid">' \
  '<div class="bento-grid"><a class="bento-card" href="#product-ai-plugins" data-open-product="ai-plugins"><div class="bento-title"><span>ai-plugins</span></div></a>'
fails "bento-card-cloud not first in bento-grid fails" "dist/index.html" "bento-card-cloud"

new_fixture card-missing-en-desc
replace_first "$d/dist/index.html" '<p class="bento-desc">Galaxio cloud service.</p>' '<p class="bento-desc">Other service.</p>'
fails "bento-card-cloud missing en description fails even when present in row" "dist/index.html" "Galaxio cloud service."

new_fixture card-missing-ru-desc
replace_first "$d/dist/ru/index.html" '<p class="bento-desc">Облачный сервис Galaxio.</p>' '<p class="bento-desc">Galaxio cloud service.</p>'
fails "bento-card-cloud missing ru description fails" "dist/ru/index.html" "Облачный сервис Galaxio."

new_fixture card-missing-es-es-desc
replace_first "$d/dist/es-es/index.html" '<p class="bento-desc">Servicio en la nube de Galaxio.</p>' '<p class="bento-desc">Galaxio cloud service.</p>'
fails "bento-card-cloud missing es-es description fails" "dist/es-es/index.html" "Servicio en la nube de Galaxio."

new_fixture row-missing-url
replace_first "$d/dist/index.html" \
  '<a class="product-row" href="https://trantor.galaxio.org/">' \
  '<a class="product-row" href="#group-cloud">'
fails "cloud product-row missing console link fails" "dist/index.html" "group-cloud"

new_fixture row-not-anchor
replace_first "$d/dist/index.html" \
  '<a class="product-row" href="https://trantor.galaxio.org/"><span class="product-idx">R / 01</span><span class="product-main"><span class="product-name">Trantor Cloud</span><span class="status-pill status-cloud">coming soon</span><span class="product-summary">Galaxio cloud service.</span></span><span class="product-arrow" aria-hidden="true">↗</span></a>' \
  '<button type="button" class="product-row"><span class="product-idx">R / 01</span><span class="product-main"><span class="product-name">Trantor Cloud</span><span class="status-pill status-cloud">coming soon</span><span class="product-summary">Galaxio cloud service.</span></span></button>'
fails "cloud row rendered as button instead of anchor fails" "dist/index.html" "group-cloud"

new_fixture group-cloud-missing-en-note
replace_first "$d/dist/index.html" '<span class="product-group-note">Flagship product</span>' '<span class="product-group-note">Other</span>'
fails "group-cloud missing en note fails" "dist/index.html" "Flagship product"

new_fixture group-cloud-missing-ru-note
replace_first "$d/dist/ru/index.html" '<span class="product-group-note">Главный продукт</span>' '<span class="product-group-note">Flagship product</span>'
fails "group-cloud missing ru note fails" "dist/ru/index.html" "Главный продукт"

new_fixture group-cloud-missing-es-ar-note
replace_first "$d/dist/es-ar/index.html" '<span class="product-group-note">Producto principal</span>' '<span class="product-group-note">Flagship product</span>'
fails "group-cloud missing es-ar note fails" "dist/es-ar/index.html" "Producto principal"

new_fixture filter-cloud-translated-ru
replace_first "$d/dist/ru/index.html" \
  'data-filter="cloud" aria-pressed="false"><span>Cloud</span>' \
  'data-filter="cloud" aria-pressed="false"><span>Облако</span>'
fails "translated Cloud filter label in ru fails" "dist/ru/index.html" "Cloud"

new_fixture group-cloud-translated-ru
replace_first "$d/dist/ru/index.html" \
  '<h3 class="product-group-label">Cloud<span class="product-group-count">01</span></h3>' \
  '<h3 class="product-group-label">Облако<span class="product-group-count">01</span></h3>'
fails "translated Cloud group heading in ru fails" "dist/ru/index.html" "Cloud"

new_fixture filter-cloud-missing
replace_first "$d/dist/ru/index.html" \
  '<button type="button" class="filter-pill" data-filter="cloud" aria-pressed="false"><span>Cloud</span><span class="filter-count">01</span></button>' \
  ''
fails "missing cloud filter button in ru fails" "dist/ru/index.html" "filter" "cloud"

new_fixture filter-cloud-not-first
replace_first "$d/dist/index.html" \
  '<button type="button" class="filter-pill" data-filter="cloud" aria-pressed="false"><span>Cloud</span><span class="filter-count">01</span></button>' \
  '__SWAP_PLUGINS__'
replace_first "$d/dist/index.html" \
  '<button type="button" class="filter-pill" data-filter="plugins" aria-pressed="false"><span>Plugins</span><span class="filter-count">04</span></button>' \
  '<button type="button" class="filter-pill" data-filter="cloud" aria-pressed="false"><span>Cloud</span><span class="filter-count">01</span></button>'
replace_first "$d/dist/index.html" \
  '__SWAP_PLUGINS__' \
  '<button type="button" class="filter-pill" data-filter="plugins" aria-pressed="false"><span>Plugins</span><span class="filter-count">04</span></button>'
fails "cloud filter not immediately after all filter fails" "dist/index.html" "filter" "cloud"

new_fixture group-cloud-not-first
replace_first "$d/dist/index.html" \
  '<div class="products-wrap" id="productsList">' \
  '<div class="products-wrap" id="productsList"><section class="product-group" id="group-other" data-group-id="other"></section>'
fails "group-cloud not first product-group fails" "dist/index.html" "group-cloud"

new_fixture counter-not-16
replace_first "$d/dist/index.html" \
  'data-filter="all" aria-pressed="true"><span>All</span><span class="filter-count">16</span>' \
  'data-filter="all" aria-pressed="true"><span>All</span><span class="filter-count">15</span>'
fails "all-filter counter not 16 fails even though R / 16 exists on page" "dist/index.html" "16"

new_fixture number-r01-missing
replace_first "$d/dist/index.html" '<span class="product-idx">R / 01</span>' '<span class="product-idx">R / 00</span>'
fails "missing R / 01 fails" "dist/index.html" "R / 01"

new_fixture number-r16-missing
replace_first "$d/dist/index.html" '<span class="product-idx">R / 16</span>' '<span class="product-idx">R / 15</span>'
fails "missing R / 16 fails" "dist/index.html" "R / 16"

new_fixture numbers-swapped
replace_first "$d/dist/index.html" '<span class="product-idx">R / 01</span>' '<span class="product-idx">__R02__</span>'
replace_first "$d/dist/index.html" '<span class="product-idx">R / 02</span>' '<span class="product-idx">R / 01</span>'
replace_first "$d/dist/index.html" '<span class="product-idx">__R02__</span>' '<span class="product-idx">R / 02</span>'
fails "R / 01 swapped out of group-cloud fails" "dist/index.html" "R / 01"

new_fixture cloud-row-has-aria-expanded
replace_first "$d/dist/index.html" \
  '<a class="product-row" href="https://trantor.galaxio.org/">' \
  '<a class="product-row" href="https://trantor.galaxio.org/" aria-expanded="false">'
fails "cloud row with aria-expanded fails" "dist/index.html" "aria-expanded"

new_fixture cloud-group-has-product-body
replace_first "$d/dist/index.html" \
  '<span class="product-arrow" aria-hidden="true">↗</span></a>' \
  '<span class="product-arrow" aria-hidden="true">↗</span></a><div class="product-body" inert></div>'
fails "group-cloud with .product-body fails" "dist/index.html" "product-body"

new_fixture kafka-not-open
replace_first "$d/dist/index.html" \
  '<article class="product" id="product-gatling-kafka-plugin" data-idx="1" open>' \
  '<article class="product" id="product-gatling-kafka-plugin" data-idx="1">'
replace_first "$d/dist/index.html" \
  '<button type="button" class="product-row" aria-expanded="true"><span class="product-idx">R / 02</span>' \
  '<button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 02</span>'
replace_first "$d/dist/index.html" \
  '<article class="product" id="product-gatling-jdbc-plugin" data-idx="2">' \
  '<article class="product" id="product-gatling-jdbc-plugin" data-idx="2" open>'
replace_first "$d/dist/index.html" \
  '<button type="button" class="product-row" aria-expanded="false"><span class="product-idx">R / 03</span>' \
  '<button type="button" class="product-row" aria-expanded="true"><span class="product-idx">R / 03</span>'
fails "gatling-kafka-plugin closed by default fails even when another product is open" "dist/index.html" "gatling-kafka-plugin"

echo "built HTML: product-scoped versions and facts (US3)"

new_fixture kafka-missing-scala-version
replace_first "$d/dist/index.html" 'Scala 2.13.18' 'Scala 2.13'
replace_first "$d/dist/index.html" '</footer>' '<span>Scala 2.13.18</span></footer>'
fails "kafka missing Scala 2.13.18 fails even when present elsewhere" "dist/index.html" "gatling-kafka-plugin" "Scala 2.13.18"

new_fixture jdbc-missing-java-version
replace_first "$d/dist/index.html" 'Gatling 3.13.x · Scala 2.13 · Java 17+' 'Gatling 3.13.x · Scala 2.13'
fails "jdbc missing Java 17+ fails even though kafka has Java 17+" "dist/index.html" "gatling-jdbc-plugin" "Java 17+"

new_fixture templates-missing-versions
replace_first "$d/dist/index.html" 'Pack 0.17.1 · Gatling 3.13.5 · Picatinny 1.31.0' 'Templates'
replace_first "$d/dist/index.html" '</footer>' '<span>Pack 0.17.1 · Gatling 3.13.5 · Picatinny 1.31.0</span></footer>'
fails "templates-gatling missing version line fails even when present elsewhere" "dist/index.html" "templates-gatling" "Pack 0.17.1"

new_fixture templates-wrong-picatinny
replace_first "$d/dist/index.html" 'Picatinny 1.31.0' 'Picatinny 1.30.0'
fails "templates-gatling wrong Picatinny version fails" "dist/index.html" "templates-gatling" "Picatinny 1.31.0"

new_fixture opennfr-missing-version
replace_first "$d/dist/index.html" 'v0.19.0' 'v0.18.0'
replace_first "$d/dist/index.html" '</footer>' '<span>v0.19.0</span></footer>'
fails "opennfr missing v0.19.0 fails even when present elsewhere" "dist/index.html" "opennfr" "v0.19.0"

new_fixture opennfr-missing-requirementset
replace_first "$d/dist/index.html" 'RequirementSet' 'SpecDoc'
replace_first "$d/dist/index.html" '</footer>' '<span>RequirementSet</span></footer>'
fails "opennfr missing RequirementSet fails even when present elsewhere" "dist/index.html" "opennfr" "RequirementSet"

new_fixture opennfr-missing-evaluationreport
replace_first "$d/dist/index.html" 'EvaluationReport' 'ResultDoc'
replace_first "$d/dist/index.html" '</footer>' '<span>EvaluationReport</span></footer>'
fails "opennfr missing EvaluationReport fails even when present elsewhere" "dist/index.html" "opennfr" "EvaluationReport"

new_fixture opennfr-missing-nothing-executes-en
replace_first "$d/dist/index.html" ' Nothing renders or evaluates a document yet.' ''
replace_first "$d/dist/index.html" '</footer>' '<span>Nothing renders or evaluates</span></footer>'
fails "opennfr missing Nothing renders or evaluates in en fails even when present elsewhere" "dist/index.html" "opennfr" "Nothing renders or evaluates"

new_fixture opennfr-missing-nothing-executes-ru
replace_first "$d/dist/ru/index.html" ' Документы пока никто не исполняет.' ''
replace_first "$d/dist/ru/index.html" '</footer>' '<span>никто не исполняет</span></footer>'
fails "opennfr missing никто не исполняет in ru fails even when present elsewhere" "dist/ru/index.html" "opennfr" "никто не исполняет"

new_fixture opennfr-missing-nothing-executes-es-es
replace_first "$d/dist/es-es/index.html" ' Todavía nada ejecuta un documento.' ''
replace_first "$d/dist/es-es/index.html" '</footer>' '<span>Todavía nada ejecuta</span></footer>'
fails "opennfr missing Todavía nada ejecuta in es-es fails even when present elsewhere" "dist/es-es/index.html" "opennfr" "Todavía nada ejecuta"

new_fixture opennfr-missing-nothing-executes-es-ar
replace_first "$d/dist/es-ar/index.html" ' Todavía nada ejecuta un documento.' ''
replace_first "$d/dist/es-ar/index.html" '</footer>' '<span>Todavía nada ejecuta</span></footer>'
fails "opennfr missing Todavía nada ejecuta in es-ar fails even when present elsewhere" "dist/es-ar/index.html" "opennfr" "Todavía nada ejecuta"

new_fixture cli-missing-report-gatling
replace_first "$d/dist/index.html" 'report gatling — prints a summary or writes JSON' 'prints a summary or writes JSON'
fails "galaxio-cli missing report gatling fails even though demo-repository has it" "dist/index.html" "galaxio-cli" "report gatling"

new_fixture oneline-cli-missing-report-gatling
for f in "$d/dist/index.html" "$d/dist/ru/index.html" "$d/dist/es-es/index.html" "$d/dist/es-ar/index.html"; do
  flatten_html "$f"
done
replace_first "$d/dist/index.html" 'report gatling — prints a summary or writes JSON' 'prints a summary or writes JSON'
fails "single-line HTML catches galaxio-cli missing report gatling" "dist/index.html" "galaxio-cli" "report gatling"

new_fixture cli-html-en
replace_first "$d/dist/index.html" 'report gatling — prints a summary or writes JSON' 'report gatling — HTML reports'
fails "galaxio-cli mentioning HTML in en fails" "dist/index.html" "galaxio-cli" "HTML"

new_fixture cli-html-ru
replace_first "$d/dist/ru/index.html" 'report gatling — prints a summary or writes JSON' 'report gatling — HTML-отчёты'
fails "galaxio-cli mentioning HTML in ru fails" "dist/ru/index.html" "galaxio-cli" "HTML"

new_fixture cli-html-es-es
replace_first "$d/dist/es-es/index.html" 'report gatling — prints a summary or writes JSON' 'report gatling — informes HTML'
fails "galaxio-cli mentioning HTML in es-es fails" "dist/es-es/index.html" "galaxio-cli" "HTML"

new_fixture cli-html-es-ar
replace_first "$d/dist/es-ar/index.html" 'report gatling — prints a summary or writes JSON' 'report gatling — informes HTML'
fails "galaxio-cli mentioning HTML in es-ar fails" "dist/es-ar/index.html" "galaxio-cli" "HTML"

new_fixture sbt-missing-registration-en
replace_first "$d/dist/index.html" 'download, register, and check compatibility' 'download and check compatibility'
replace_first "$d/dist/index.html" '</footer>' '<span>register</span></footer>'
fails_re "sbt-schema-registry-plugin missing registration in en fails despite Schema Registry" 'register|registration' "dist/index.html" "sbt-schema-registry-plugin"

new_fixture sbt-missing-registration-ru
replace_first "$d/dist/ru/index.html" 'скачивание, регистрация и проверка совместимости' 'скачивание и проверка совместимости'
replace_first "$d/dist/ru/index.html" '</footer>' '<span>регистрация</span></footer>'
fails_re "sbt-schema-registry-plugin missing registration in ru fails" 'register|registration|регистр' "dist/ru/index.html" "sbt-schema-registry-plugin"

new_fixture sbt-missing-registration-es-es
replace_first "$d/dist/es-es/index.html" 'descarga, registra y comprueba la compatibilidad' 'descarga y comprueba la compatibilidad'
replace_first "$d/dist/es-es/index.html" '</footer>' '<span>registra</span></footer>'
fails_re "sbt-schema-registry-plugin missing registration in es-es fails despite el registro" 'register|registration|registra' "dist/es-es/index.html" "sbt-schema-registry-plugin"

new_fixture sbt-missing-compat-en
replace_first "$d/dist/index.html" 'and check compatibility of' 'of'
replace_first "$d/dist/index.html" '</footer>' '<span>compatibility</span></footer>'
fails "sbt-schema-registry-plugin missing compatibility in en fails" "dist/index.html" "sbt-schema-registry-plugin" "compatib"

new_fixture sbt-missing-compat-ru
replace_first "$d/dist/ru/index.html" 'и проверка совместимости ' ''
replace_first "$d/dist/ru/index.html" '</footer>' '<span>совместимости</span></footer>'
fails_re "sbt-schema-registry-plugin missing compatibility in ru fails" 'compatib|совместим' "dist/ru/index.html" "sbt-schema-registry-plugin"

new_fixture sbt-missing-json-schema
replace_first "$d/dist/index.html" 'Protobuf, and JSON Schema' 'and Protobuf'
fails "sbt-schema-registry-plugin missing JSON Schema fails even though opennfr has it" "dist/index.html" "sbt-schema-registry-plugin" "JSON Schema"

new_fixture sbt-missing-sbt2
replace_first "$d/dist/index.html" 'on sbt 1 and sbt 2' 'on sbt 1'
replace_first "$d/dist/index.html" '</footer>' '<span>sbt 2</span></footer>'
fails "sbt-schema-registry-plugin missing sbt 2 fails even when present elsewhere" "dist/index.html" "sbt-schema-registry-plugin" "sbt 2"

new_fixture demo-missing-mixedload-en
replace_first "$d/dist/index.html" 'MaxPerformance and MixedLoad' 'and MaxPerformance'
replace_first "$d/dist/index.html" '</footer>' '<span>MixedLoad</span></footer>'
fails "demo-repository missing MixedLoad fails even when present elsewhere" "dist/index.html" "demo-repository" "MixedLoad"

new_fixture demo-missing-mixedload-es-ar
replace_first "$d/dist/es-ar/index.html" 'MaxPerformance and MixedLoad' 'and MaxPerformance'
replace_first "$d/dist/es-ar/index.html" '</footer>' '<span>MixedLoad</span></footer>'
fails "demo-repository missing MixedLoad only in es-ar fails" "dist/es-ar/index.html" "demo-repository" "MixedLoad"

echo "built HTML: stale version strings forbidden anywhere (US3)"

new_fixture stale-scala
replace_first "$d/dist/index.html" '</footer>' '<span>Scala 2.13.16</span></footer>'
fails "stale Scala 2.13.16 left in footer fails" "dist/index.html" "Scala 2.13.16"

new_fixture stale-java
replace_first "$d/dist/ru/index.html" '</footer>' '<span>Java 11+</span></footer>'
fails "stale Java 11+ left in ru footer fails" "dist/ru/index.html" "Java 11+"

new_fixture stale-pack
replace_first "$d/dist/es-es/index.html" '</footer>' '<span>Pack 0.15.0</span></footer>'
fails "stale Pack 0.15.0 left in es-es footer fails" "dist/es-es/index.html" "Pack 0.15.0"

new_fixture stale-picatinny
replace_first "$d/dist/es-ar/index.html" '</footer>' '<span>Picatinny 1.17.1</span></footer>'
fails "stale Picatinny 1.17.1 left in es-ar footer fails" "dist/es-ar/index.html" "Picatinny 1.17.1"

new_fixture stale-opennfr
replace_first "$d/dist/index.html" '</footer>' '<span>v0.9.0</span></footer>'
fails "stale v0.9.0 left in footer fails" "dist/index.html" "v0.9.0"

echo "galax-io/<repo> whitelist (FR-008, FR-010)"

new_fixture unlisted-repo-dist-en
replace_first "$d/dist/index.html" '</footer>' '<a href="https://github.com/galax-io/unlisted-repo">x</a></footer>'
fails "unlisted galax-io/unlisted-repo link in dist/index.html fails" "dist/index.html" "galax-io/unlisted-repo"

new_fixture unlisted-repo-dist-ru
replace_first "$d/dist/ru/index.html" '</footer>' '<span>galax-io/unlisted-repo</span></footer>'
fails "unlisted galax-io/unlisted-repo mention in dist/ru/index.html fails" "dist/ru/index.html" "galax-io/unlisted-repo"

new_fixture dynamic-whitelist-remove
replace_first "$d/src/data/site.ts" "'galaxio-gatling-pro', " ""
fails "removing an archived repo from src/data/site.ts makes its link fail" "dist/index.html" "galax-io/galaxio-gatling-pro"

new_fixture unlisted-repo-profile
append_text "$d/profile/README.md" 'See [x](https://github.com/galax-io/unlisted-repo).'
fails "unlisted galax-io/unlisted-repo in profile/README.md fails" "profile/README.md" "galax-io/unlisted-repo"

new_fixture unlisted-repo-profile-encoded
append_text "$d/profile/README.md" '![b](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2Fgalax-io%2Funlisted-repo%2Fmain%2Fstatus.json)'
fails "URL-encoded unlisted galax-io/unlisted-repo in profile/README.md fails" "profile/README.md" "unlisted-repo"

echo "profile/README.md (US3, US4)"

new_fixture profile-cloud-after-start-here
replace_first "$d/profile/README.md" '**[Trantor Cloud](https://trantor.galaxio.org/)** — Galaxio cloud service *(coming soon)*.' ''
append_text "$d/profile/README.md" '**[Trantor Cloud](https://trantor.galaxio.org/)** — Galaxio cloud service *(coming soon)*.'
fails "Trantor Cloud placed after Start Here in profile fails" "profile/README.md" "Trantor Cloud"

new_fixture profile-coming-soon-after-start-here
replace_first "$d/profile/README.md" ' *(coming soon)*' ''
append_text "$d/profile/README.md" 'Note: coming soon.'
fails "coming soon missing before Start Here in profile fails" "profile/README.md" "coming soon"

new_fixture profile-url-after-start-here
replace_first "$d/profile/README.md" 'https://trantor.galaxio.org/' 'https://galaxio.org/'
append_text "$d/profile/README.md" 'Later: https://trantor.galaxio.org/'
fails "console URL missing before Start Here in profile fails" "profile/README.md" "trantor.galaxio.org"

new_fixture profile-cli-missing-report-gatling
replace_first "$d/profile/README.md" ', and `report gatling` summaries and JSON output' ''
fails "profile galaxio-cli row missing report gatling fails even though demo-repository row has it" "profile/README.md" "galaxio-cli" "report gatling"

new_fixture profile-cli-row-html
replace_first "$d/profile/README.md" '`report gatling` summaries and JSON output' '`report gatling` HTML reports'
fails "profile galaxio-cli row mentioning HTML fails" "profile/README.md" "galaxio-cli" "HTML"

new_fixture profile-cli-start-here-html
replace_first "$d/profile/README.md" 'print a summary or write JSON with <code>report gatling</code>' 'build HTML reports with <code>report gatling</code>'
fails "profile galaxio-cli Start Here card mentioning HTML fails" "profile/README.md" "galaxio-cli" "HTML"

new_fixture profile-sbt-missing-registration
replace_first "$d/profile/README.md" 'download, register, and check compatibility' 'download and check compatibility'
append_text "$d/profile/README.md" 'Other line: register.'
fails_re "profile sbt-schema-registry-plugin row missing registration fails despite Schema Registry" 'register|registration' "profile/README.md" "sbt-schema-registry-plugin"

new_fixture profile-sbt-missing-compat
replace_first "$d/profile/README.md" 'and check compatibility of' 'of'
append_text "$d/profile/README.md" 'Other line: compatibility.'
fails "profile sbt-schema-registry-plugin row missing compatibility fails" "profile/README.md" "sbt-schema-registry-plugin" "compatib"

new_fixture profile-sbt-missing-json-schema
replace_first "$d/profile/README.md" 'Protobuf, and JSON Schema' 'and Protobuf'
fails "profile sbt-schema-registry-plugin row missing JSON Schema fails even though opennfr row has it" "profile/README.md" "sbt-schema-registry-plugin" "JSON Schema"

new_fixture profile-sbt-missing-sbt2
replace_first "$d/profile/README.md" 'on sbt 1 and sbt 2' 'on sbt 1'
append_text "$d/profile/README.md" 'Other line: sbt 2.'
fails "profile sbt-schema-registry-plugin row missing sbt 2 fails" "profile/README.md" "sbt-schema-registry-plugin" "sbt 2"

new_fixture profile-opennfr-missing-requirementset
replace_first "$d/profile/README.md" '`RequirementSet` and ' ''
append_text "$d/profile/README.md" 'Other line: RequirementSet.'
fails "profile opennfr row missing RequirementSet fails" "profile/README.md" "opennfr" "RequirementSet"

new_fixture profile-opennfr-missing-evaluationreport
replace_first "$d/profile/README.md" ' and `EvaluationReport`' ''
append_text "$d/profile/README.md" 'Other line: EvaluationReport.'
fails "profile opennfr row missing EvaluationReport fails" "profile/README.md" "opennfr" "EvaluationReport"

new_fixture profile-opennfr-missing-nothing-executes
replace_first "$d/profile/README.md" '; nothing executes a document yet' ''
append_text "$d/profile/README.md" 'Other line: nothing executes.'
fails "profile opennfr row missing nothing executes fails" "profile/README.md" "opennfr" "nothing executes"

new_fixture profile-demo-missing-mixedload
replace_first "$d/profile/README.md" ', and `MixedLoad`' ''
append_text "$d/profile/README.md" 'Other line: MixedLoad.'
fails "profile demo-repository row missing MixedLoad fails" "profile/README.md" "demo-repository" "MixedLoad"

echo "hero SVGs (US4)"

new_fixture svg-dark-wrong-rotation
replace_first "$d/assets/SVG/profile-hero-dark.svg" 'rotate(-22' 'rotate(-18'
fails "profile-hero-dark.svg without rotate(-22 fails" "profile-hero-dark.svg" "rotate(-22"

new_fixture svg-dark-three-ellipses-in-group
replace_first "$d/assets/SVG/profile-hero-dark.svg" \
  '<ellipse cx="948" cy="162" rx="252" ry="120" fill="none" stroke="#2E344B"/>' \
  ''
replace_first "$d/assets/SVG/profile-hero-dark.svg" \
  '</svg>' \
  '<ellipse cx="100" cy="100" rx="50" ry="20" fill="none" stroke="#2E344B"/></svg>'
fails "profile-hero-dark.svg with only 3 ellipses inside rotate(-22 group fails" "profile-hero-dark.svg" "ellipse"

new_fixture svg-light-wrong-rotation
replace_first "$d/assets/SVG/profile-hero-light.svg" 'rotate(-22' 'rotate(-18'
fails "profile-hero-light.svg without rotate(-22 fails" "profile-hero-light.svg" "rotate(-22"

new_fixture svg-light-three-ellipses
replace_first "$d/assets/SVG/profile-hero-light.svg" \
  '<ellipse cx="948" cy="162" rx="252" ry="120" fill="none" stroke="#D4D4D8"/>' \
  ''
fails "profile-hero-light.svg with only 3 ellipses fails" "profile-hero-light.svg" "ellipse"

echo "multiple failures reported in one run"

new_fixture multiple-failures
append_text "$d/src/i18n/en.ts" "export const extra = 'Trantor Cloud';"
replace_first "$d/dist/index.html" '</footer>' '<span>Pack 0.15.0</span></footer>'
replace_first "$d/dist/ru/index.html" '</footer>' '<span>galax-io/unlisted-repo</span></footer>'
replace_first "$d/profile/README.md" ', and `MixedLoad`' ''
replace_first "$d/assets/SVG/profile-hero-light.svg" 'rotate(-22' 'rotate(-18'
if [ -n "$setup_err" ]; then
  bad "all failures across all surfaces are printed in one run" "$setup_err"
else
  run_check "$d"
  if [ "$rc" = 1 ] &&
    [ "$(printf '%s\n' "$out" | grep -c '[^[:space:]]')" -ge 5 ] &&
    line_has "$out" "src" "Trantor Cloud" &&
    line_has "$out" "dist/index.html" "Pack 0.15.0" &&
    line_has "$out" "dist/ru/index.html" "galax-io/unlisted-repo" &&
    line_has "$out" "profile/README.md" "demo-repository" "MixedLoad" &&
    line_has "$out" "profile-hero-light.svg" "rotate(-22"; then
    ok "all failures across all surfaces are printed in one run"
  else
    bad "all failures across all surfaces are printed in one run" "rc=$rc: $out"
  fi
fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]

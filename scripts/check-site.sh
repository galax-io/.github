#!/usr/bin/env bash
#
# check-site.sh [root] — verify site sources, built locale pages, profile README,
# and profile hero SVGs for the Trantor Cloud announcement and repo catalog.
#
# Usage: bash scripts/check-site.sh [repo-root]
# Exits 0 when all checks pass and 1 when one or more checks fail.

set -euo pipefail

if [ "$#" -gt 0 ] && [ -n "$1" ]; then
  root="$1"
else
  root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi
[ "$root" = "/" ] || root="${root%/}"

failed=0
whitelist=""

fail() {
  printf '%s: %s\n' "$1" "$2" >&2
  failed=1
}

awk_fail='
function fail(scope, msg) {
  print scope ": " msg
  bad = 1
}
'

awk_xml='
function single_line(text,    s) {
  s = text
  gsub(/[\r\n]/, " ", s)
  return s
}

function tag_name(tok) {
  if (match(tok, /^[A-Za-z][A-Za-z0-9:-]*/)) {
    return tolower(substr(tok, 1, RLENGTH))
  }
  return ""
}

function head_of(tok,    gt) {
  gt = index(tok, ">")
  if (gt == 0) return tok
  return substr(tok, 1, gt - 1)
}

function attr_val(head, name,    re, rest, q, p, val) {
  re = "[ \t\r\n]" name "[ \t\r\n]*="
  if (!match(head, re)) return ""
  rest = substr(head, RSTART + RLENGTH)
  sub(/^[ \t\r\n]+/, "", rest)
  q = substr(rest, 1, 1)
  if (q == "\"" || q == sq) {
    rest = substr(rest, 2)
    p = index(rest, q)
    if (p > 0) return substr(rest, 1, p - 1)
    return ""
  }
  if (match(rest, /^[^ \t\r\n]+/)) {
    val = substr(rest, 1, RLENGTH)
    sub(/\/$/, "", val)
    return val
  }
  return ""
}

function has_class(head, cls,    c) {
  c = " " attr_val(head, "class") " "
  gsub(/[ \t\r\n]+/, " ", c)
  return index(c, " " cls " ") > 0
}

function has_attr(head, name) {
  return head ~ ("[ \t\r\n]" name "([ \t\r\n=/]|$)")
}

function elem_end(toks, n, start, tag,    i, depth, t, h) {
  h = head_of(toks[start])
  if (h ~ /\/[ \t\r\n]*$/) return start
  depth = 1
  for (i = start + 1; i <= n; i++) {
    t = toks[i]
    if (substr(t, 1, 1) == "/") {
      if (tag_name(substr(t, 2)) == tag) {
        depth--
        if (depth == 0) return i
      }
    } else if (tag_name(t) == tag) {
      h = head_of(t)
      if (h !~ /\/[ \t\r\n]*$/) depth++
    }
  }
  return n
}

function elem_text(toks, start, end,    i, gt, part, out) {
  out = ""
  for (i = start; i < end; i++) {
    gt = index(toks[i], ">")
    if (gt > 0) {
      part = substr(toks[i], gt + 1)
      gsub(/[ \t\r\n]+/, " ", part)
      sub(/^ /, "", part)
      sub(/ $/, "", part)
      if (part != "") {
        out = (out == "" ? part : out " " part)
      }
    }
  }
  return out
}
'

awk_whitelist='
function load_whitelist(raw, allowed,    arr, n, i) {
  split("", allowed)
  n = split(raw, arr, " ")
  for (i = 1; i <= n; i++) {
    if (arr[i] != "") allowed[arr[i]] = 1
  }
}

function check_whitelist(text, scope, allowed,    s, pos, len, prev, repo, seen) {
  split("", seen)
  s = text
  gsub(/%2[Ff]/, "/", s)
  gsub(/%2[Ee]/, ".", s)
  gsub(/%2[Dd]/, "-", s)
  gsub(/%5[Ff]/, "_", s)
  gsub(/[Gg][Aa][Ll][Aa][Xx]-[Ii][Oo]\/\\[ \t\r\n]+/, "galax-io/", s)
  while (match(s, /[Gg][Aa][Ll][Aa][Xx]-[Ii][Oo]\/[A-Za-z0-9._-]+/)) {
    pos = RSTART
    len = RLENGTH
    prev = (pos > 1 ? substr(s, pos - 1, 1) : "")
    if (prev == "" || prev !~ /[A-Za-z0-9_-]/) {
      repo = substr(s, pos + 9, len - 9)
      sub(/\.+$/, "", repo)
      sub(/\.git$/, "", repo)
      if (repo != "" && !(repo in allowed) && !(repo in seen)) {
        seen[repo] = 1
        fail(scope, "unlisted repository galax-io/" repo)
      }
    }
    s = substr(s, pos + len)
  }
}
'

check_sources() {
  local site_ts="$root/src/data/site.ts"
  local site_out dup_out line

  if [ ! -f "$site_ts" ]; then
    fail "src/data/site.ts" "missing file"
  else
    site_out="$(awk '
      function count_lit(text, needle,    n, pos, len) {
        n = 0
        len = length(needle)
        while ((pos = index(text, needle)) > 0) {
          n++
          text = substr(text, pos + len)
        }
        return n
      }
      function extract_array(txt, name,    re, rest, lb, rb, block, qre, s, out) {
        re = "export[ \t\r\n]+const[ \t\r\n]+" name "[ \t\r\n]*="
        if (!match(txt, re)) return ""
        rest = substr(txt, RSTART + RLENGTH)
        lb = index(rest, "[")
        if (lb == 0) return ""
        rest = substr(rest, lb + 1)
        rb = index(rest, "]")
        if (rb == 0) return ""
        block = substr(rest, 1, rb - 1)
        qre = sq "[^" sq "]+" sq "|\"[^\"]+\""
        out = ""
        while (match(block, qre)) {
          s = substr(block, RSTART + 1, RLENGTH - 2)
          out = (out == "" ? s : out " " s)
          block = substr(block, RSTART + RLENGTH)
        }
        return out
      }
      BEGIN {
        sq = sprintf("%c", 39)
        txt = ""
      }
      { txt = (NR == 1 ? $0 : txt "\n" $0) }
      END {
        name_n = count_lit(txt, "Trantor Cloud")
        if (name_n == 0) print "ERR:src/data/site.ts: missing Trantor Cloud"
        else if (name_n > 1) print "ERR:src/data/site.ts: Trantor Cloud defined " name_n " times (expected 1)"

        url_n = count_lit(txt, "https://trantor.galaxio.org/")
        host_n = count_lit(tolower(txt), "trantor.galaxio.org")
        if (url_n == 0) print "ERR:src/data/site.ts: missing https://trantor.galaxio.org/"
        if (host_n > 1) print "ERR:src/data/site.ts: trantor.galaxio.org defined " host_n " times (expected 1)"

        pnames = extract_array(txt, "productNames")
        anames = extract_array(txt, "archivedNames")
        if (pnames == "") print "ERR:src/data/site.ts: missing productNames"
        if (anames == "") print "ERR:src/data/site.ts: missing archivedNames"
        wl = ".github"
        if (pnames != "") wl = wl " " pnames
        if (anames != "") wl = wl " " anames
        print "WL:" wl
      }
    ' "$site_ts")"

    while IFS= read -r line || [ -n "$line" ]; do
      case "$line" in
        WL:*) whitelist="${line#WL:}" ;;
        ERR:*)
          printf '%s\n' "${line#ERR:}" >&2
          failed=1
          ;;
      esac
    done <<<"$site_out"
  fi

  if [ -d "$root/src" ]; then
    dup_out="$(ROOT="$root" find "$root/src" -type f -exec awk '
      BEGIN {
        prefix = (ENVIRON["ROOT"] == "/" ? "/" : ENVIRON["ROOT"] "/")
        split("", seen_name)
        split("", seen_host)
      }
      {
        rel = FILENAME
        if (index(rel, prefix) == 1) rel = substr(rel, length(prefix) + 1)
        if (rel == "src/data/site.ts") next
        if (index($0, "Trantor Cloud") > 0) seen_name[rel] = 1
        if (index(tolower($0), "trantor.galaxio.org") > 0) seen_host[rel] = 1
      }
      END {
        for (f in seen_name) print f ": repeats Trantor Cloud (must live only in src/data/site.ts)"
        for (f in seen_host) print f ": repeats trantor.galaxio.org (must live only in src/data/site.ts)"
      }
    ' {} +)"
    if [ -n "$dup_out" ]; then
      printf '%s\n' "$dup_out" >&2
      failed=1
    fi
  fi
}

check_html() {
  local rel="$1" locale="$2" pill="$3" desc="$4" note="$5"
  local file="$root/$rel"

  if [ ! -f "$file" ]; then
    fail "$rel" "missing file"
    return
  fi

  REL="$rel" LOCALE="$locale" PILL="$pill" DESC="$desc" NOTE="$note" WHITELIST="$whitelist" \
    awk "$awk_fail$awk_xml$awk_whitelist"'
      function check_prod_lit(pname, needle) {
        if (!(pname in prod_text)) {
          fail(rel, "missing #product-" pname " (need " needle ")")
        } else if (index(prod_text[pname], needle) == 0) {
          fail(rel, pname " missing " needle)
        }
      }

      BEGIN {
        sq = sprintf("%c", 39)
        bad = 0
        rel = ENVIRON["REL"]
        locale = ENVIRON["LOCALE"]
        pill = ENVIRON["PILL"]
        desc = ENVIRON["DESC"]
        note = ENVIRON["NOTE"]
        wl = ENVIRON["WHITELIST"]
        console_url = "https://trantor.galaxio.org/"
        if (wl != "") load_whitelist(wl, allowed)
        split("", prod_start)
        split("", prod_end)
        split("", prod_text)
        html = ""
      }
      { html = (NR == 1 ? $0 : html "\n" $0) }
      END {
        n = split(single_line(html), toks, "<")

        hero_pill = 0
        for (i = 2; i <= n; i++) {
          if (tag_name(toks[i]) == "a" && has_class(head_of(toks[i]), "hero-eyebrow-cloud")) {
            hero_pill = i
            break
          }
        }
        if (hero_pill == 0) {
          fail(rel, "hero pill (.hero-eyebrow-cloud) missing")
        } else {
          h = head_of(toks[hero_pill])
          if (attr_val(h, "href") != console_url) {
            fail(rel, "hero pill (.hero-eyebrow-cloud) missing console link " console_url)
          }
          end = elem_end(toks, n, hero_pill, "a")
          txt = elem_text(toks, hero_pill, end)
          if (index(txt, "Trantor Cloud") == 0) {
            fail(rel, "hero pill (.hero-eyebrow-cloud) missing Trantor Cloud")
          }
          if (index(txt, pill) == 0) {
            fail(rel, "hero pill (.hero-eyebrow-cloud) missing " pill)
          }
        }

        grid_start = 0
        for (i = 2; i <= n; i++) {
          t = tag_name(toks[i])
          if (t != "" && has_class(head_of(toks[i]), "bento-grid")) {
            grid_start = i
            grid_end = elem_end(toks, n, i, t)
            break
          }
        }
        if (grid_start == 0) {
          fail(rel, "missing .bento-grid with .bento-card-cloud")
        } else {
          first_card = 0
          cloud_card = 0
          for (i = grid_start + 1; i < grid_end; i++) {
            t = tag_name(toks[i])
            if (t == "") continue
            h = head_of(toks[i])
            if (first_card == 0 && has_class(h, "bento-card")) first_card = i
            if (cloud_card == 0 && t == "a" && has_class(h, "bento-card-cloud")) cloud_card = i
          }
          if (cloud_card == 0) {
            fail(rel, "missing .bento-card-cloud link in .bento-grid")
          } else {
            if (first_card != cloud_card) {
              fail(rel, "bento-card-cloud must be the first card in .bento-grid")
            }
            h = head_of(toks[cloud_card])
            if (attr_val(h, "href") != console_url) {
              fail(rel, "bento-card-cloud missing console link " console_url)
            }
            if (h ~ /[ \t\r\n]data-open-/) {
              fail(rel, "bento-card-cloud must not have data-open-* attribute")
            }
            end = elem_end(toks, n, cloud_card, "a")
            txt = elem_text(toks, cloud_card, end)
            if (index(txt, "Trantor Cloud") == 0) {
              fail(rel, "bento-card-cloud missing Trantor Cloud")
            }
            if (index(txt, pill) == 0) {
              fail(rel, "bento-card-cloud missing " pill)
            }
            if (index(txt, desc) == 0) {
              fail(rel, "bento-card-cloud missing " desc)
            }
          }
        }

        fbar_start = 0
        for (i = 2; i <= n; i++) {
          t = tag_name(toks[i])
          if (t != "" && has_class(head_of(toks[i]), "filter-bar")) {
            fbar_start = i
            fbar_end = elem_end(toks, n, i, t)
            break
          }
        }
        if (fbar_start == 0) {
          fail(rel, "missing .filter-bar")
        } else {
          fcnt = 0
          all_pos = 0
          cloud_pos = 0
          for (i = fbar_start + 1; i < fbar_end; i++) {
            if (tag_name(toks[i]) == "button") {
              h = head_of(toks[i])
              df = attr_val(h, "data-filter")
              if (df != "") {
                fcnt++
                f_start[fcnt] = i
                f_end[fcnt] = elem_end(toks, n, i, "button")
                if (df == "all") all_pos = fcnt
                if (df == "cloud") cloud_pos = fcnt
              }
            }
          }
          if (all_pos == 0) {
            fail(rel, "missing all filter button")
          } else {
            all_cnt = ""
            for (j = f_start[all_pos] + 1; j < f_end[all_pos]; j++) {
              if (tag_name(toks[j]) == "span" && has_class(head_of(toks[j]), "filter-count")) {
                all_cnt = elem_text(toks, j, elem_end(toks, n, j, "span"))
                break
              }
            }
            if (all_cnt != "16") {
              fail(rel, "all filter counter is " (all_cnt == "" ? "<missing>" : all_cnt) " (expected 16)")
            }
          }
          if (cloud_pos == 0) {
            fail(rel, "missing cloud filter button")
          } else {
            if (all_pos != 1 || cloud_pos != 2) {
              fail(rel, "cloud filter must immediately follow all filter")
            }
            c_txt = elem_text(toks, f_start[cloud_pos], f_end[cloud_pos])
            if (c_txt != "Cloud 01") {
              fail(rel, "cloud filter label must be Cloud 01 (got " c_txt ")")
            }
          }
        }

        list_start = 0
        for (i = 2; i <= n; i++) {
          t = tag_name(toks[i])
          if (t != "" && attr_val(head_of(toks[i]), "id") == "productsList") {
            list_start = i
            list_end = elem_end(toks, n, i, t)
            break
          }
        }
        if (list_start == 0) {
          fail(rel, "missing #productsList")
        } else {
          first_group = 0
          cloud_group = 0
          idx_n = 0
          for (i = list_start + 1; i < list_end; i++) {
            t = tag_name(toks[i])
            if (t == "") continue
            h = head_of(toks[i])
            if (t == "section" && has_class(h, "product-group")) {
              if (first_group == 0) first_group = i
              if (cloud_group == 0 && attr_val(h, "id") == "group-cloud") cloud_group = i
            }
            if (t == "span" && has_class(h, "product-idx")) {
              idx_n++
              idx_vals[idx_n] = elem_text(toks, i, elem_end(toks, n, i, "span"))
            }
          }
          if (cloud_group == 0) {
            fail(rel, "missing group-cloud section")
          } else {
            cg_h = head_of(toks[cloud_group])
            if (first_group != cloud_group) {
              fail(rel, "group-cloud must be the first product-group")
            }
            if (attr_val(cg_h, "data-group-id") != "cloud") {
              fail(rel, "group-cloud missing data-group-id=cloud")
            }
            cg_end = elem_end(toks, n, cloud_group, "section")

            cg_label = 0
            cg_note = 0
            cg_row = 0
            cg_has_expanded = 0
            cg_has_body = 0
            for (i = cloud_group + 1; i < cg_end; i++) {
              t = tag_name(toks[i])
              if (t == "") continue
              h = head_of(toks[i])
              if (has_attr(h, "aria-expanded")) cg_has_expanded = 1
              if (has_class(h, "product-body")) cg_has_body = 1
              if (cg_label == 0 && t == "h3" && has_class(h, "product-group-label")) cg_label = i
              if (cg_note == 0 && has_class(h, "product-group-note")) cg_note = i
              if (cg_row == 0 && has_class(h, "product-row")) cg_row = i
            }
            if (cg_has_expanded) {
              fail(rel, "group-cloud must not have aria-expanded")
            }
            if (cg_has_body) {
              fail(rel, "group-cloud must not have .product-body")
            }
            if (cg_label == 0) {
              fail(rel, "group-cloud missing Cloud heading")
            } else {
              lbl_txt = elem_text(toks, cg_label, elem_end(toks, n, cg_label, "h3"))
              if (lbl_txt != "Cloud 01") {
                fail(rel, "group-cloud heading must be Cloud 01 (got " lbl_txt ")")
              }
            }
            if (cg_note == 0) {
              fail(rel, "group-cloud missing note " note)
            } else {
              nt_tag = tag_name(toks[cg_note])
              nt_txt = elem_text(toks, cg_note, elem_end(toks, n, cg_note, nt_tag))
              if (index(nt_txt, note) == 0) {
                fail(rel, "group-cloud missing note " note)
              }
            }
            if (cg_row == 0) {
              fail(rel, "group-cloud missing product-row")
            } else if (tag_name(toks[cg_row]) != "a") {
              fail(rel, "group-cloud product-row must be an <a> link")
            } else {
              rh = head_of(toks[cg_row])
              if (attr_val(rh, "href") != console_url) {
                fail(rel, "group-cloud product-row missing console link " console_url)
              }
              row_txt = elem_text(toks, cg_row, elem_end(toks, n, cg_row, "a"))
              if (index(row_txt, "R / 01") == 0) {
                fail(rel, "group-cloud row missing R / 01")
              }
              if (index(row_txt, "Trantor Cloud") == 0) {
                fail(rel, "group-cloud row missing Trantor Cloud")
              }
              if (index(row_txt, pill) == 0) {
                fail(rel, "group-cloud row missing " pill)
              }
              if (index(row_txt, desc) == 0) {
                fail(rel, "group-cloud row missing " desc)
              }
            }
          }

          if (idx_n != 16) {
            fail(rel, "expected 16 product numbers R / 01..R / 16 (found " idx_n ")")
          }
          for (k = 1; k <= 16; k++) {
            want = sprintf("R / %02d", k)
            got = (k <= idx_n ? idx_vals[k] : "<missing>")
            if (got != want) {
              fail(rel, "product index #" k " is " got " (expected " want ")")
            }
          }
        }

        for (i = 2; i <= n; i++) {
          if (tag_name(toks[i]) == "article") {
            h = head_of(toks[i])
            pid = attr_val(h, "id")
            if (index(pid, "product-") == 1) {
              pname = substr(pid, 9)
              pend = elem_end(toks, n, i, "article")
              prod_start[pname] = i
              prod_end[pname] = pend
              prod_text[pname] = elem_text(toks, i, pend)
              if (pname != "gatling-kafka-plugin" && has_attr(h, "open")) {
                fail(rel, "product " pname " must not be open by default")
              }
            }
          }
        }

        if (!("gatling-kafka-plugin" in prod_start)) {
          fail(rel, "missing #product-gatling-kafka-plugin")
        } else {
          ks = prod_start["gatling-kafka-plugin"]
          ke = prod_end["gatling-kafka-plugin"]
          k_open = has_attr(head_of(toks[ks]), "open")
          k_expanded = 0
          k_inert = 0
          for (i = ks + 1; i < ke; i++) {
            t = tag_name(toks[i])
            if (t == "") continue
            h = head_of(toks[i])
            if (t == "button" && has_class(h, "product-row") && attr_val(h, "aria-expanded") == "true") {
              k_expanded = 1
            }
            if (has_class(h, "product-body") && has_attr(h, "inert")) {
              k_inert = 1
            }
          }
          if (!k_open || !k_expanded || k_inert) {
            fail(rel, "gatling-kafka-plugin must be open by default")
          }
        }

        check_prod_lit("gatling-kafka-plugin", "Scala 2.13.18")
        check_prod_lit("gatling-jdbc-plugin", "Java 17+")
        check_prod_lit("templates-gatling", "Pack 0.17.2")
        check_prod_lit("templates-gatling", "Gatling 3.13.5")
        check_prod_lit("templates-gatling", "Picatinny 1.32.0")
        check_prod_lit("opennfr", "v0.20.0")
        check_prod_lit("opennfr", "RequirementSet")
        check_prod_lit("opennfr", "EvaluationReport")
        if (locale == "en") {
          check_prod_lit("opennfr", "Nothing renders or evaluates")
        } else if (locale == "ru") {
          check_prod_lit("opennfr", "никто не исполняет")
        } else {
          check_prod_lit("opennfr", "Todavía nada ejecuta")
        }
        check_prod_lit("galaxio-cli", "report gatling")
        if ("galaxio-cli" in prod_text && prod_text["galaxio-cli"] ~ /[Hh][Tt][Mm][Ll]/) {
          fail(rel, "galaxio-cli must not mention HTML")
        }
        check_prod_lit("demo-repository", "MixedLoad")

        if (!("sbt-schema-registry-plugin" in prod_text)) {
          fail(rel, "missing #product-sbt-schema-registry-plugin")
        } else {
          st = prod_text["sbt-schema-registry-plugin"]
          if (locale == "en") {
            if (!match(st, /(^|[^A-Za-z])([Rr]egister|[Rr]egistrat)/)) {
              fail(rel, "sbt-schema-registry-plugin missing schema registration")
            }
            if (index(st, "compatib") == 0 && index(st, "Compatib") == 0) {
              fail(rel, "sbt-schema-registry-plugin missing compatibility")
            }
          } else if (locale == "ru") {
            if (index(st, "регистр") == 0 && index(st, "Регистр") == 0) {
              fail(rel, "sbt-schema-registry-plugin missing schema registration (регистр)")
            }
            if (index(st, "совместим") == 0 && index(st, "Совместим") == 0) {
              fail(rel, "sbt-schema-registry-plugin missing compatibility (совместим)")
            }
          } else {
            if (index(st, "registra") == 0 && index(st, "Registra") == 0 && index(st, "registrá") == 0 && index(st, "Registrá") == 0) {
              fail(rel, "sbt-schema-registry-plugin missing schema registration (registra)")
            }
            if (index(st, "compatib") == 0 && index(st, "Compatib") == 0) {
              fail(rel, "sbt-schema-registry-plugin missing compatibility")
            }
          }
          if (index(st, "JSON Schema") == 0) {
            fail(rel, "sbt-schema-registry-plugin missing JSON Schema")
          }
          if (index(st, "sbt 2") == 0) {
            fail(rel, "sbt-schema-registry-plugin missing sbt 2")
          }
        }

        n_stale = split("Scala 2.13.16,Java 11+,Pack 0.15.0,Picatinny 1.17.1,v0.9.0", stale, ",")
        for (i = 1; i <= n_stale; i++) {
          if (index(html, stale[i]) > 0) {
            fail(rel, "stale version string " stale[i])
          }
        }

        if (wl != "") check_whitelist(html, rel, allowed)

        exit (bad ? 1 : 0)
      }
    ' "$file" >&2 || failed=1
}

check_profile() {
  local rel="profile/README.md"
  local file="$root/$rel"

  if [ ! -f "$file" ]; then
    fail "$rel" "missing file"
    return
  fi

  REL="$rel" WHITELIST="$whitelist" awk "$awk_fail$awk_xml$awk_whitelist"'
    BEGIN {
      sq = sprintf("%c", 39)
      bad = 0
      rel = ENVIRON["REL"]
      wl = ENVIRON["WHITELIST"]
      if (wl != "") load_whitelist(wl, allowed)
      split("", rows)
      seen_start = 0
      in_start = 0
      before_start = ""
      start_here = ""
      all_text = ""
    }
    {
      all_text = (NR == 1 ? $0 : all_text "\n" $0)
      if (!seen_start) {
        if ($0 ~ /^[ \t]*#+[ \t]+Start Here([ \t\r]*$|[ \t])/) {
          seen_start = 1
          in_start = 1
        } else {
          before_start = (before_start == "" ? $0 : before_start "\n" $0)
        }
      } else if (in_start) {
        if ($0 ~ /^[ \t]*#+[ \t]/) {
          in_start = 0
        } else {
          start_here = (start_here == "" ? $0 : start_here "\n" $0)
        }
      }
      if ($0 ~ /^[ \t]*\|/) {
        cell = $0
        sub(/^[ \t]*\|[ \t]*/, "", cell)
        sub(/^\*\*/, "", cell)
        if (match(cell, /^\[[A-Za-z0-9._-]+\]\(/)) {
          rname = substr(cell, 2, RLENGTH - 3)
          rows[rname] = (rname in rows ? rows[rname] "\n" $0 : $0)
        }
      }
    }
    END {
      if (!seen_start) {
        fail(rel, "missing Start Here section")
      } else {
        if (index(before_start, "Trantor Cloud") == 0) {
          fail(rel, "missing Trantor Cloud before Start Here")
        }
        if (index(tolower(before_start), "coming soon") == 0) {
          fail(rel, "missing coming soon before Start Here")
        }
        if (index(before_start, "https://trantor.galaxio.org/") == 0) {
          fail(rel, "missing https://trantor.galaxio.org/ before Start Here")
        }
      }

      if (start_here != "") {
        n_sh = split(single_line(start_here), sh_toks, "<")
        for (i = 2; i <= n_sh; i++) {
          if (tag_name(sh_toks[i]) == "td") {
            td_end = elem_end(sh_toks, n_sh, i, "td")
            td_txt = elem_text(sh_toks, i, td_end)
            if (index(td_txt, "galaxio-cli") > 0 && td_txt ~ /[Hh][Tt][Mm][Ll]/) {
              fail(rel, "galaxio-cli Start Here card must not mention HTML")
            }
          }
        }
      }

      if (!("galaxio-cli" in rows)) {
        fail(rel, "missing table row for galaxio-cli")
      } else {
        if (index(rows["galaxio-cli"], "report gatling") == 0) {
          fail(rel, "galaxio-cli row missing report gatling")
        }
        if (rows["galaxio-cli"] ~ /[Hh][Tt][Mm][Ll]/) {
          fail(rel, "galaxio-cli row must not mention HTML")
        }
      }

      if (!("sbt-schema-registry-plugin" in rows)) {
        fail(rel, "missing table row for sbt-schema-registry-plugin")
      } else {
        r = rows["sbt-schema-registry-plugin"]
        if (!match(r, /(^|[^A-Za-z])([Rr]egister|[Rr]egistrat)/)) {
          fail(rel, "sbt-schema-registry-plugin row missing schema registration")
        }
        if (index(r, "compatib") == 0 && index(r, "Compatib") == 0) {
          fail(rel, "sbt-schema-registry-plugin row missing compatibility")
        }
        if (index(r, "JSON Schema") == 0) {
          fail(rel, "sbt-schema-registry-plugin row missing JSON Schema")
        }
        if (index(r, "sbt 2") == 0) {
          fail(rel, "sbt-schema-registry-plugin row missing sbt 2")
        }
      }

      if (!("opennfr" in rows)) {
        fail(rel, "missing table row for opennfr")
      } else {
        if (index(rows["opennfr"], "RequirementSet") == 0) {
          fail(rel, "opennfr row missing RequirementSet")
        }
        if (index(rows["opennfr"], "EvaluationReport") == 0) {
          fail(rel, "opennfr row missing EvaluationReport")
        }
        if (index(tolower(rows["opennfr"]), "nothing executes") == 0) {
          fail(rel, "opennfr row missing nothing executes")
        }
      }

      if (!("demo-repository" in rows)) {
        fail(rel, "missing table row for demo-repository")
      } else if (index(rows["demo-repository"], "MixedLoad") == 0) {
        fail(rel, "demo-repository row missing MixedLoad")
      }

      if (wl != "") check_whitelist(all_text, rel, allowed)

      exit (bad ? 1 : 0)
    }
  ' "$file" >&2 || failed=1
}

check_svg() {
  local rel="$1"
  local file="$root/$rel"

  if [ ! -f "$file" ]; then
    fail "$rel" "missing file"
    return
  fi

  REL="$rel" awk "$awk_fail$awk_xml"'
    BEGIN {
      sq = sprintf("%c", 39)
      bad = 0
      rel = ENVIRON["REL"]
      svg = ""
    }
    { svg = (NR == 1 ? $0 : svg "\n" $0) }
    END {
      n = split(single_line(svg), toks, "<")
      found_group = 0
      ok_group = 0
      last_cnt = 0
      for (i = 2; i <= n; i++) {
        if (tag_name(toks[i]) == "g") {
          tr = attr_val(head_of(toks[i]), "transform")
          if (match(tr, /rotate\(-22([ \t\r\n,)]|$)/)) {
            found_group = 1
            end = elem_end(toks, n, i, "g")
            cnt = 0
            for (j = i + 1; j < end; j++) {
              if (tag_name(toks[j]) == "ellipse") cnt++
            }
            last_cnt = cnt
            if (cnt == 4) {
              ok_group = 1
              break
            }
          }
        }
      }
      if (!found_group) {
        fail(rel, "missing <g> with transform rotate(-22")
      } else if (!ok_group) {
        fail(rel, "rotate(-22 group has " last_cnt " ellipse elements (expected 4)")
      }
      exit (bad ? 1 : 0)
    }
  ' "$file" >&2 || failed=1
}

check_sources
check_html "dist/index.html" "en" "coming soon" "Galaxio cloud service." "Flagship product"
check_html "dist/ru/index.html" "ru" "скоро" "Облачный сервис Galaxio." "Главный продукт"
check_html "dist/es-es/index.html" "es-es" "muy pronto" "Servicio en la nube de Galaxio." "Producto principal"
check_html "dist/es-ar/index.html" "es-ar" "muy pronto" "Servicio en la nube de Galaxio." "Producto principal"
check_profile
check_svg "assets/SVG/profile-hero-dark.svg"
check_svg "assets/SVG/profile-hero-light.svg"

exit "$failed"

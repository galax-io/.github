<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/galax-io/.github/main/assets/SVG/profile-hero-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/galax-io/.github/main/assets/SVG/profile-hero-light.svg" />
    <img src="https://raw.githubusercontent.com/galax-io/.github/main/assets/SVG/profile-hero-dark.svg" alt="Galaxio Team — One ecosystem. Many moving parts." width="100%" />
  </picture>
</p>

<p align="center">
  <a href="https://galaxio.org"><img src="https://img.shields.io/badge/Website-galaxio.org-2643ff?style=flat-square&labelColor=0b0d16" alt="Website galaxio.org" /></a>
  <a href="https://t.me/qa_load"><img src="https://img.shields.io/badge/Telegram-QA%20Load-5b7cff?style=flat-square&labelColor=0b0d16&logo=telegram&logoColor=white" alt="Telegram QA Load" /></a>
  <a href="https://galaxio.org/#community"><img src="https://img.shields.io/badge/Digest-Performance%20Digest-2643ff?style=flat-square&labelColor=0b0d16&logo=telegram&logoColor=white" alt="Galaxio Performance Digest" /></a>
  <a href="https://central.sonatype.com/search?q=g:org.galaxio"><img src="https://img.shields.io/badge/Maven%20Central-org.galaxio-2643ff?style=flat-square&labelColor=0b0d16&logo=apachemaven&logoColor=white" alt="Maven Central org.galaxio" /></a>
  <a href="mailto:hello@galaxio.org"><img src="https://img.shields.io/badge/Contact-hello%40galaxio.org-5b7cff?style=flat-square&labelColor=0b0d16" alt="Contact hello@galaxio.org" /></a>
</p>

<p align="center">
  <strong>We simplify load testing tooling for modern engineering teams.</strong><br/>
  Open-source Gatling plugins, a Go CLI, portable AI agent skills, and tool-agnostic formats for performance engineering.
</p>

---

### Start Here

<table width="100%">
  <tr>
    <td width="50%" valign="top">
      <strong><a href="https://github.com/galax-io/galaxio-cli">galaxio-cli</a></strong> · <code>Go</code><br/>
      Scaffold ready-to-compile Gatling projects from templates and generate simulations from Swagger/OpenAPI, HAR recordings, or Postman collections.<br/><br/>
      <a href="https://github.com/galax-io/galaxio-cli/releases"><img src="https://img.shields.io/github/v/release/galax-io/galaxio-cli?style=flat-square&color=2643ff&labelColor=0b0d16&label=release" alt="galaxio-cli release" /></a>
    </td>
    <td width="50%" valign="top">
      <strong>Gatling Plugins</strong> · <code>Maven Central</code><br/>
      All four core extensions under <code>org.galaxio</code>:
      <a href="https://github.com/galax-io/gatling-kafka-plugin"><strong>kafka</strong></a> ·
      <a href="https://github.com/galax-io/gatling-jdbc-plugin"><strong>jdbc</strong></a> ·
      <a href="https://github.com/galax-io/gatling-amqp-plugin"><strong>amqp</strong></a> ·
      <a href="https://github.com/galax-io/gatling-picatinny"><strong>picatinny</strong></a>.<br/><br/>
      <a href="https://central.sonatype.com/search?q=g:org.galaxio"><img src="https://img.shields.io/badge/group-org.galaxio-2643ff?style=flat-square&labelColor=0b0d16" alt="org.galaxio on Maven Central" /></a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong><a href="https://github.com/galax-io/ai-plugins">ai-plugins</a></strong> · <code>Agent Skills</code><br/>
      Portable engineering workflows (<code>galaxio-gatling</code>) for Claude Code, Codex, and Cursor — backed by public behavioral evals.<br/><br/>
      <a href="https://github.com/galax-io/ai-plugins/releases"><img src="https://img.shields.io/github/v/release/galax-io/ai-plugins?style=flat-square&color=2643ff&labelColor=0b0d16&label=release" alt="ai-plugins release" /></a>
      <a href="https://github.com/galax-io/galaxio-evals/blob/main/reports/ai-plugins/galaxio-gatling/REPORT.md"><img src="https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2Fgalax-io%2Fgalaxio-evals%2Fmain%2Freports%2Fai-plugins%2Fgalaxio-gatling%2Flatest.json&query=%24.badge.message&label=galaxio-gatling%20eval&style=flat-square&labelColor=0b0d16&color=2ea043" alt="galaxio-gatling eval" /></a>
    </td>
    <td width="50%" valign="top">
      <strong><a href="https://github.com/galax-io/demo-repository">demo-repository</a></strong> · <code>Docker Compose</code><br/>
      Self-contained multi-protocol E2E stand (HTTP, PostgreSQL/JDBC, Kafka/Avro, RabbitMQ/AMQP) with Picatinny and <code>galaxio report gatling</code>.<br/><br/>
      <a href="https://github.com/galax-io/demo-repository/releases"><img src="https://img.shields.io/github/v/release/galax-io/demo-repository?style=flat-square&color=2643ff&labelColor=0b0d16&label=release" alt="demo-repository release" /></a>
    </td>
  </tr>
</table>

### Quickstart (30 seconds)

```bash
# 1. Scaffold a Gatling project with galaxio-cli
galaxio template init gatling/scala-sbt --set Name=orders-api --set NameWord=ordersApi -d ./perf-tests

# 2. Or boot the multi-protocol E2E demo stand (HTTP, JDBC, Kafka/Avro, AMQP)
git clone https://github.com/galax-io/demo-repository.git && cd demo-repository && docker compose up -d --wait

# 3. Install the Gatling agent plugin for Claude Code (also supports Codex & Cursor)
claude plugin marketplace add galax-io/ai-plugins && claude plugin install galaxio-gatling@galaxio
```

```scala
// 4. Add a Galaxio Gatling plugin to build.sbt (replace <version> with latest release)
libraryDependencies += "org.galaxio" %% "gatling-kafka-plugin" % "<version>" % Test
```

---

### Ecosystem Map

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/galax-io/.github/main/assets/SVG/profile-ecosystem-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/galax-io/.github/main/assets/SVG/profile-ecosystem-light.svg" />
    <img src="https://raw.githubusercontent.com/galax-io/.github/main/assets/SVG/profile-ecosystem-dark.svg" alt="Galaxio End-to-End Ecosystem: Specify, Scaffold & AI, Load & Protocols, Parse & Verify" width="100%" />
  </picture>
</p>

---

### Gatling Plugins

Published to Maven Central under `org.galaxio`.

| Repository | Stack | Release / Status | Description |
| :-- | :-- | :-- | :-- |
| [gatling-kafka-plugin](https://github.com/galax-io/gatling-kafka-plugin) | Scala / JVM | [![Release](https://img.shields.io/github/v/release/galax-io/gatling-kafka-plugin?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/gatling-kafka-plugin/releases) | Gatling plugin for Apache Kafka — produce, request-reply, and consume with Avro, Protobuf, and Schema Registry. |
| [gatling-jdbc-plugin](https://github.com/galax-io/gatling-jdbc-plugin) | Scala / JVM | [![Release](https://img.shields.io/github/v/release/galax-io/gatling-jdbc-plugin?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/gatling-jdbc-plugin/releases) | Gatling plugin for JDBC — SQL queries, batch operations, and stored procedures with HikariCP pooling. |
| [gatling-amqp-plugin](https://github.com/galax-io/gatling-amqp-plugin) | Scala / JVM | [![Release](https://img.shields.io/github/v/release/galax-io/gatling-amqp-plugin?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/gatling-amqp-plugin/releases) | Gatling plugin for AMQP/RabbitMQ — publish, request-reply, and consume patterns with publisher confirms. |
| [gatling-picatinny](https://github.com/galax-io/gatling-picatinny) | Scala / JVM | [![Release](https://img.shields.io/github/v/release/galax-io/gatling-picatinny?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/gatling-picatinny/releases) | Gatling DSL extensions — feeders, profile config, transactions, assertions, JWT, Redis, and secret masking. |

### AI Plugins

| Repository | Stack | Release / Status | Description |
| :-- | :-- | :-- | :-- |
| [ai-plugins](https://github.com/galax-io/ai-plugins) | AI Skills | [![Release](https://img.shields.io/github/v/release/galax-io/ai-plugins?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/ai-plugins/releases) [![galaxio-gatling eval](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2Fgalax-io%2Fgalaxio-evals%2Fmain%2Freports%2Fai-plugins%2Fgalaxio-gatling%2Flatest.json&query=%24.badge.message&label=eval&style=flat-square&labelColor=0b0d16&color=2ea043)](https://github.com/galax-io/galaxio-evals/blob/main/reports/ai-plugins/galaxio-gatling/REPORT.md) | Portable Galaxio engineering workflows for Cursor, Claude Code, and Codex. Ships `galaxio-gatling` (Gatling 3.9.x–3.15.x). |

### Core / Platform

| Repository | Stack | Release / Status | Description |
| :-- | :-- | :-- | :-- |
| [galaxio-cli](https://github.com/galax-io/galaxio-cli) | Go | [![Release](https://img.shields.io/github/v/release/galax-io/galaxio-cli?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/galaxio-cli/releases) | CLI for the Galaxio platform — project scaffolding, template management, and OpenAPI/HAR/Postman script generation. |
| [templates-gatling](https://github.com/galax-io/templates-gatling) | Scala / Java / Kotlin | [![Release](https://img.shields.io/github/v/release/galax-io/templates-gatling?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/templates-gatling/releases) | Ready-to-compile Gatling project templates for Scala, Java, and Kotlin with optional Kafka, JDBC, and AMQP modules. |
| [galaxio-template-registry](https://github.com/galax-io/galaxio-template-registry) | YAML / Registry | [![Release](https://img.shields.io/github/v/release/galax-io/galaxio-template-registry?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/galaxio-template-registry/releases) | Default versioned template registry and metadata read by `galaxio-cli`. |
| [demo-repository](https://github.com/galax-io/demo-repository) | Scala / Docker | [![Release](https://img.shields.io/github/v/release/galax-io/demo-repository?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/demo-repository/releases) | Self-contained Gatling multi-protocol E2E demo stand and Diátaxis reference guide (HTTP, PostgreSQL/JDBC, Kafka, Schema Registry/Avro, RabbitMQ/AMQP) with Picatinny and `galaxio report gatling`. |

### Methodology / Process

| Repository | Stack | Release / Status | Description |
| :-- | :-- | :-- | :-- |
| [spec-kit-performance](https://github.com/galax-io/spec-kit-performance) | Spec Kit | [![Release](https://img.shields.io/github/v/release/galax-io/spec-kit-performance?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/spec-kit-performance/releases) `research & design` | Spec-driven-development methodology for performance/load testing — constitution, EARS SLOs, and gated pipeline. |
| [spec-kit-galaxio-bootstrap](https://github.com/galax-io/spec-kit-galaxio-bootstrap) | Copier | [![Release](https://img.shields.io/github/v/release/galax-io/spec-kit-galaxio-bootstrap?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/spec-kit-galaxio-bootstrap/releases) | Copier template for new projects — spec-kit extensions, preset, and stack-agnostic `AGENTS.md`/`CLAUDE.md`. |
| [opennfr](https://github.com/galax-io/opennfr) | JSON Schema | [![Release](https://img.shields.io/github/v/release/galax-io/opennfr?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/opennfr/releases) `pre-1.0` | Tool-agnostic format for load-testing requirements — JSON Schema Draft 2020-12 and validated example corpus. *(nothing executes a document yet)* |

### Tooling / Infrastructure

| Repository | Stack | Release / Status | Description |
| :-- | :-- | :-- | :-- |
| [sbt-schema-registry-plugin](https://github.com/galax-io/sbt-schema-registry-plugin) | Scala / sbt | [![Release](https://img.shields.io/github/v/release/galax-io/sbt-schema-registry-plugin?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/sbt-schema-registry-plugin/releases) | SBT plugin for Confluent Schema Registry — download and generate Avro/Protobuf schemas. |
| [docker-images](https://github.com/galax-io/docker-images) | Docker | [![Release](https://img.shields.io/github/v/release/galax-io/docker-images?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/docker-images/releases) | Docker images for Galaxio CI/CD pipelines and reproducible local development environments. |
| [parsec](https://github.com/galax-io/parsec) | Go | [![Release](https://img.shields.io/github/v/release/galax-io/parsec?style=flat-square&color=2643ff&labelColor=0b0d16&label=)](https://github.com/galax-io/parsec/releases) `pre-1.0` | Load-test result primitives in Go — canonical model and version-gated decoders (Gatling implemented; JMeter, k6, Locust, and Yandex.Tank next). |
| [galaxio-evals](https://github.com/galax-io/galaxio-evals) | Node / Docker | [![galaxio-gatling eval](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2Fgalax-io%2Fgalaxio-evals%2Fmain%2Freports%2Fai-plugins%2Fgalaxio-gatling%2Flatest.json&query=%24.badge.message&label=galaxio-gatling%20eval&style=flat-square&labelColor=0b0d16&color=2ea043)](https://github.com/galax-io/galaxio-evals/blob/main/reports/ai-plugins/galaxio-gatling/REPORT.md) `Apache-2.0` | Public behavioral evals, benchmarks, Docker/Promptfoo runner, and badge reports for Galaxio open-source tools. |

<details>
<summary>Archived repositories</summary>

| Repository | Description |
| :-- | :-- |
| [galaxio-gatling-pro](https://github.com/galax-io/galaxio-gatling-pro) | Gatling performance-testing skill — moved to [`ai-plugins`](https://github.com/galax-io/ai-plugins) as `galaxio-gatling`. |
| [gatling-template.g8](https://github.com/galax-io/gatling-template.g8) | Giter8 template for Gatling projects — superseded by [`templates-gatling`](https://github.com/galax-io/templates-gatling). |

</details>

---

### Origin · Why Galaxio

The name **Galaxio** comes from Isaac Asimov's **Galaxia** — a future state where planets, life, and matter work together as a single organism. It reflects what we care about in engineering: **coordination, scale, and systems working together as one**.

### Community & Contributing

We welcome issues, ideas, documentation improvements, and integrations across the load-testing ecosystem.

- **QA Load (Telegram):** [t.me/qa_load](https://t.me/qa_load) — live community of performance engineers and maintainers (RU / EN / ES).
- **Performance Digest (Telegram):** [galaxio.org/#community](https://galaxio.org/#community) — curated release notes, patterns, and field notes.
- **Priority work:** Need a critical feature or integration delivered fast? Reach out at [hello@galaxio.org](mailto:hello@galaxio.org) to prioritize it as a paid engagement.

# Feature: ADR and SAD Architecture Documentation (Flutter + FastAPI + PostgreSQL)
Objective: Author complete `docs/ADR/` (`000-template.md`, `README.md`, `ADR-001`–`ADR-004`) and `docs/SAD/` (`README.md`, chapters `01`–`05`) formalizing Flutter (Ruta A) + Python FastAPI + PostgreSQL in Docker Compose, and synchronize `AGENTS.md`, `.agents/STATE.md`, and `docs/SRS/README.md`.
Branch: docs/adr-sad-architecture | Delivery: single-pr | Runner: none (passive Markdown/Mermaid documentation; structural readback, link checker, and Mermaid syntax check)

## Specs

- **S1**: "ok para el backend: python-fastapi y para movil Flutter, contenedorizado"
  - Authorized scope: Formalize backend in Python + FastAPI containerized with PostgreSQL in Docker Compose, and mobile in Flutter (Ruta A) compiled to standalone native Android APK (with optional containerized `flutter-apk-builder` toolchain profile in Docker Compose, never running mobile inside a WebView or server container).
- **S2**: "ok entonces dale"
  - Authorized scope: Author `docs/ADR/` and `docs/SAD/` following `../rotom-ride/docs/ADR/` and `../rotom-ride/docs/SAD/` conventions, cross-linked with `docs/SRS/` (`RF-001`–`RF-016`, `RNF01`–`RNF11`, `P01`–`P10`, `D01`–`D03`), and update `AGENTS.md` and `.agents/STATE.md` to reflect the approved stack.

## Tasks

- [x] `T1` (`S1`, `S2`) [route: inline — foundational ADR IDs/decisions consumed by SAD; Risk: passive] Author `docs/ADR/000-template.md`, `docs/ADR/README.md`, `ADR-001` through `ADR-004`, and bridge `docs/SAD/05-decisiones-arquitectonicas-adr.md` | commit: `f67b4eb` (238 insertions)
- [x] `T2` (`S1`, `S2`) [route: inline — depends on `T1` ADR slugs and package decisions; Risk: passive] Author `docs/SAD/README.md`, `docs/SAD/01-vision-y-vistas-c4.md`, and `docs/SAD/02-flujos-offline-y-resiliencia.md` | commit: `4b80566` (356 insertions)
- [x] `T3` (`S1`, `S2`) [route: inline — depends on `T1` and `T2` schemas/containers; Risk: passive] Author `docs/SAD/03-datos-y-contratos.md` and `docs/SAD/04-despliegue-observabilidad-y-seguridad.md` | commit: closing slice on `docs/adr-sad-architecture`
- [x] `T4` (`S1`, `S2`) [route: inline — final synchronization and verification slice; Risk: passive] Update `AGENTS.md`, `.agents/STATE.md`, and `docs/SRS/README.md`, and pass cross-link/ID/Mermaid/style checks across all 23 documentation files | commit: closing slice on `docs/adr-sad-architecture`

## Log

- **L1 (2026-12-12)**: "ok para el backend: python-fastapi y para movil Flutter, contenedorizado"
- **L2 (2026-12-12)**: Clarified containerization boundary (`FastAPI + PostgreSQL` running in `docker-compose.yml`, native `Flutter` `stampgo.apk` installed on Android device per `RF01`/`RNF11`, plus optional disposable `flutter-apk-builder` Docker profile for reproducible APK builds); user confirmed: "ok entonces dale".
- **L3 (2026-12-12)**: Completed `T1` (`f67b4eb`, 238 lines), `T2` (`4b80566`, 356 lines), `T3`, and `T4` on branch `docs/adr-sad-architecture` under `Delivery: single-pr`. Verified 23 Markdown files: 0 broken links, 0 Mermaid syntax issues, dual-indexed `ADR-001`–`ADR-004`, and neutral professional Spanish register.

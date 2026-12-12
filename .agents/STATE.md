# Estado Actual del Proyecto (Handoff Vivo)

- **Fase actual:** Fase 1 de Arquitectura prácticamente cerrada — `docs/SRS/`, `docs/ADR/` (`ADR-001`–`ADR-004`), `docs/SAD/` (`01`–`05`) y configuración agéntica (`AGENTS.md`, `.opencode/`, `.agents/`) completados sobre el stack definitivo (**Flutter · Ruta A** + **Python 3.12 / FastAPI** + **PostgreSQL 16** en **Docker Compose**). El capítulo `03` del SRS quedó **modularizado por bloques funcionales (`B1`–`B4`)** en el último commit subido. Pendiente redactar `docs/wireframes/WIREFRAMES.md` y `docs/planificacion/` (RACI + trazabilidad), o iniciar el scaffolding de `backend/` y `mobile/` (aún inexistentes en el repo).
- **Último commit subido:** `7d21978` — *clasificar requisitos funcionales por bloque* (2026-12-12 18:12 -0500, rama `main` = `origin/main`, 17 archivos, `+595`/`-538`). Árbol sin cambios previos a esta actualización de handoff.
- **Última actualización:** 2026-12-12
- **Fuentes de verdad de alcance:** `INDICACIONES-RETO/` (`parte1.md`–`parte5.md`, reto *Beyond the Browser*, pruebas `P01`–`P10` y rúbrica) y `CONTEXTO.md` (dominio real de **StampGo**).

## Stack canónico aprobado (`ADR-001` a `ADR-004`)

- **Cliente móvil (`mobile/` → `stampgo.apk` nativa en Android):**
  - **Flutter 3.x (Dart 3 · Ruta A)** estructurado en 4 capas estrictas (`presentation` → `domain` → `data/repositories` → `data/datasources`).
  - Paquetes núcleo: `go_router` (`S01`–`S06`), `dio` (timeouts finitos `4 s` / `8 s`), `sqflite` (`stampgo_local.db` ACID en disco), `flutter_secure_storage` (Android Keystore), `qr_flutter` (render QR offline), `mobile_scanner` (escaneo cámara offline) y `connectivity_plus` + sonda `/api/v1/health` (`ONLINE` / `OFFLINE_NO_NETWORK` / `REMOTE_UNAVAILABLE`).
  - **Regla de contenedorización móvil:** la app móvil **nunca** corre como contenedor web en tiempo de ejecución; se instala como `APK` nativa autónoma en Android (`RF01`, `RNF11`). Docker Compose ofrece opcionalmente el perfil efímero `flutter-apk-builder` (`--profile build`) solo para compilar `stampgo.apk` sin requerir Android Studio instalado en el host.
- **Backend y persistencia remota (`backend/` + `docker-compose.yml`):**
  - **`stampgo-api`:** Python 3.12 + FastAPI + Uvicorn + Pydantic v2 (errores `HTTP 422` normalizados) + SQLAlchemy 2.0 + Alembic + `bcrypt`/JWT `HS256`.
  - **`stampgo-db`:** PostgreSQL 16 (`postgres:16-alpine`) en red interna `stampgo-net` (resolución DNS `stampgo-db:5432`, sin IPs fijas).
  - **Reglas críticas de dominio:** montos en centavos enteros (`fee = (base * 8 + 50) // 100`), tarjetas de prueba deterministas sin persistir PAN/CVV (`RN-17`), `qr_token` CSPRNG de 256 bits (`secrets.token_urlsafe(32)`) y sincronización de check-ins idempotente (`checkin_sync_ops(operation_id)`).

## Documentación lista (`docs/`)

- [x] **SRS** (`docs/SRS/README.md`, capítulos `01`–`06`): requisitos `RF-001`–`RF-016` (`RF01`–`RF12`), `RNF01`–`RNF11`, pruebas `P01`–`P10` + `D01`–`D03` y rúbrica.
  - [x] **Capítulo `03` modularizado por bloques** (`docs/SRS/03-requisitos-funcionales/`, commit `7d21978`): el monolito `docs/SRS/03-requisitos-funcionales.md` (520 líneas) fue eliminado y reemplazado por un índice `README.md` (matriz `RF01`–`RF12` ↔ `RF-001`–`RF-016`, mapa de pantallas `S01`–`S06` y contratos lógicos de comunicación/QR) más 4 archivos: `B1-base-movil-y-sesion.md` (`RF-001`–`RF-005`), `B2-gestion-eventos-y-padron.md` (`RF-006`–`RF-008`), `B3-catalogo-pagos-y-tickets-qr.md` (`RF-009`–`RF-012`) y `B4-checkin-offline-resiliencia-y-sync.md` (`RF-013`–`RF-016`). Las referencias activas (`AGENTS.md`, los 3 skills de `.agents/skills/`, `docs/SAD/02`–`03` y `docs/SRS/02`, `05`, `06`) ya apuntan a `03-requisitos-funcionales/README.md`; la única mención residual al monolito es histórica en `odd/tasks/srs-documentation.md`.
- [x] **ADR** (`docs/ADR/README.md`, `000-template.md` y `ADR-001`–`ADR-004`): justificación de Flutter Ruta A, SQLite + Keystore + sync idempotente, FastAPI + PostgreSQL en Docker Compose + builder APK opcional, y QR de 256 bits + pasarela simbólica en centavos (`+8%`).
- [x] **SAD** (`docs/SAD/README.md` y capítulos `01`–`05`): vistas C4, máquinas de estado y secuencias Mermaid, modelos ER PostgreSQL/SQLite, contratos REST `/api/v1/*`, despliegue Docker Compose + APK, seguridad, observabilidad y resumen ADR.
- [x] **Configuración agéntica:** `AGENTS.md`, `.opencode/opencode.json`, `.agents/GEMINI.md`, `.agents/.windsurfrules.md`, `.gitignore` y 3 skills en `.agents/skills/` (`mobile-offline-architecture`, `mobile-ui-design`, `data-validation`). Nota: `.atl/skill-registry.md` existe solo en local (ignorado por `.gitignore`), no está versionado.

## Pendientes inmediatos (próximos pasos)

- [ ] **Diseño UX y Planificación del equipo:**
  - `docs/wireframes/WIREFRAMES.md` — wireframes ASCII de baja fidelidad para `S01`–`S06`, flujo de navegación y mapeo contra endpoints `/api/v1/*`.
  - `docs/planificacion/` — confirmar integrantes y roles del equipo (Flutter Mobile / FastAPI Backend / Persistencia, Sync & QA) para redactar `01-matriz-raci.md` y `02-matriz-trazabilidad.md` (`STG-01`..`STG-XX`).
- [ ] **Implementación por épicas (una vez cerrada la planificación):**
  - `docker-compose.yml` + `.env.example` + `backend/` (FastAPI + Alembic + PostgreSQL 16 + tests `pytest`).
  - `mobile/` (Flutter 3 en 4 capas + SQLite + Keystore + pantallas `S01`–`S06` + tests `flutter test` + compilación `stampgo.apk`).
  - Ejecución y evidencias en vivo del protocolo `P01`–`P10` y `D01`–`D03`.

## Notas de continuidad para el siguiente agente

- Todo nuevo ADR debe registrarse simultáneamente en `docs/ADR/README.md` y en `docs/SAD/05-decisiones-arquitectonicas-adr.md`.
- Antes de redactar `docs/planificacion/01-matriz-raci.md`, confirma con el usuario los integrantes definitivos del equipo para no asumir nombres o roles de proyectos anteriores sin validación.
- Respeta estrictamente los contratos de `docs/SAD/03-datos-y-contratos.md` (centavos enteros, `HTTP 422` por campo, perfiles de tarjetas de prueba y payload QR `v: 1`).
- Para requisitos funcionales usa siempre el índice modular `docs/SRS/03-requisitos-funcionales/README.md` y el bloque dueño (`B1`–`B4`); el monolito `docs/SRS/03-requisitos-funcionales.md` ya no existe (eliminado en `7d21978`), no lo recrees ni lo enlaces.
- Actualiza este archivo al cerrar cada tarea.

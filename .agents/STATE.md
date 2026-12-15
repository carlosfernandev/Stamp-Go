# Estado Actual del Proyecto (Handoff Vivo)

- **Fase actual:** Fase 1 (Especificación, Arquitectura, Prototipo y Planificación) **completada** — `docs/SRS/`, `docs/ADR/` (`ADR-001`–`ADR-004`), `docs/SAD/` (`01`–`05`), `docs/prototipo/index.html`, `docs/planificacion/` (`STG-01`–`STG-20` para Carlos, Paulo y Angel) y configuración agéntica completados sobre el stack definitivo (**Flutter · Ruta A** + **Python 3.12 / FastAPI** + **PostgreSQL 16** en **Docker Compose**). Listo para iniciar **Fase 2: Infraestructura y Backend (`EP-01` / `EP-02`)**.
- **Último commit previo:** `8a53a00` — *feat: prototipo visual para stakholders* (rama `main` = `origin/main`).
- **Última actualización:** 2026-12-14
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
- [x] **Prototipo interactivo** (`docs/prototipo/index.html`, `8a53a00`): pantallas `S01`–`S06`, paleta ciruela/hielo, simulador de conectividad, cálculo `8%`, QR offline y validaciones base.
- [x] **Planificación** (`docs/planificacion/`): `README.md`, `01-matriz-raci.md` (`EP-01`–`EP-05` para Carlos, Paulo y Angel), `02-matriz-trazabilidad.md` (`STG-01`–`STG-20` ↔ `RF`/`RNF`/`P01`–`P10`/`D01`–`D03`/Rúbrica `100%`) y `03-issues-github.md` (**Issues `#1`–`#20` publicados en GitHub** vía `gh` CLI; descripciones reescritas 2026-12-14 en clave QUÉ —sin código, nombres internos ni regex— y resincronizadas con `gh issue edit`, conservando IDs, dependencias, responsables y etiquetas; cada ticket incluye su rama sugerida para crearla al iniciar, sin trabajar sobre `main`).
- [x] **Configuración agéntica:** `AGENTS.md`, `.opencode/opencode.json`, `.agents/GEMINI.md`, `.agents/.windsurfrules.md`, `.gitignore` y 3 skills en `.agents/skills/` (`mobile-offline-architecture`, `mobile-ui-design`, `data-validation`). Nota: `.atl/skill-registry.md` existe solo en local (ignorado por `.gitignore`), no está versionado.

## Pendientes inmediatos (próximos pasos — Issues `#1`–`#20` en `docs/planificacion/03-issues-github.md`)

- [ ] **EP-01 · Infraestructura y Base Backend (`STG-01` [#1] – `STG-03` [#3]):**
  - [x] `STG-01` (`#1`): `docker-compose.yml` (`stampgo-db`, `stampgo-api` en `stampgo-net`, perfil opcional `--profile build` `flutter-apk-builder`), `.env.example` sin secretos y scaffolding mínimo (`backend/Dockerfile`, `backend/entrypoint.sh`, `backend/app/main.py` con `/api/v1/health`, `mobile/Dockerfile.builder`).
  - [x] `STG-02` (`#2`): modelos SQLAlchemy 2.0 (`users`, `events`, `simulated_payments`, `tickets`, `checkin_sync_ops`), migración inicial Alembic (`0001_initial_schema.py`) con restricciones `CHECK`/`UNIQUE` e invariantes verificadas con `pytest` (`10 passed` contra PostgreSQL 16).
  - [x] `STG-03` (`#3`): núcleo FastAPI en `backend/app/core/` — configuración por entorno con arranque detenido sin `JWT_SECRET_KEY` (`config.py`), hash bcrypt y JWT HS256 72 h (`security.py`), sobre único HTTP 422 por campo sin filtrar la entrada (`errors.py`, SAD/03 Ejemplo 3) y logs estructurados correlacionables por `X-Request-ID` sanitizados RNF10 (`observability.py`); `/api/v1/health` 200/503 según DB. Verificado con `pytest` (`22 passed` en Docker: 10 invariantes STG-02 + 12 nuevos `test_stg03_core.py`), health 200 → parada de `stampgo-api` → recuperación 200 sin reinstalar.
- [ ] **EP-02 · API de Negocio (`STG-04` [#4] – `STG-07` [#7]):**
  - [x] `STG-04` (`#4`): endpoints reales `/api/v1/auth/register` (201 perfil+sesión, 409 correo duplicado sin duplicar la cuenta), `/login` (200 sesión con `expiresAt`, 401 sin emitir sesión) y `/logout` autenticado (204 best-effort) en `backend/app/api/auth.py` con esquemas `backend/app/schemas/auth.py` según el catálogo de validación (`fullName` 2..80, `email` ≤120 normalizado, `password` 8..72; errores 422 por campo del sobre STG-03) y contraseña solo como hash bcrypt (RNF10, sin exponerla en respuestas/logs). Verificado con `pytest` en Docker (`33 passed`: 22 previos + 11 `test_auth_endpoints.py` creando cuentas solo vía `/register`) y E2E con `curl` (201/401/204/409).
  - [x] `STG-05` (`#5`): endpoints reales `/api/v1/events` (`GET` lista/detalle con estado recalculado `CUTOFF_CLOSED` por hora actual, `POST` 201 `FREE` precio `0` / `PAID >= 50` centavos con desglose `+8 %` entero y `originalCutoffAt = cutoffAt`), `PATCH /{id}/cutoff` solo del creador (403 ajeno, 409 con check-ins, 422 fuera del margen `±24 h` o tras `startsAt`) y `GET /{id}/roster` solo del creador tras el corte (403 ajeno, 409 antes del corte) en `backend/app/api/events.py` con esquemas `backend/app/schemas/events.py` (422 por campo del sobre STG-03). Verificado con `pytest` en Docker (`50 passed`: 33 previos + 17 `test_events_endpoints.py`); los tickets del padrón se insertan vía ORM en los tests porque su emisión por contrato es `STG-06`.
  - Resto EP-02 (`STG-06`–`STG-07`): pasarela simbólica `+8%` con `qr_token` de 256 bits, sync idempotente y tests `pytest`.
- [ ] **EP-03 / EP-04 · Cliente Móvil Flutter (`STG-08` [#8] – `STG-15` [#15]):**
  - [x] `STG-08` (`#8`): proyecto Flutter 3 inicializado en `mobile/` con arquitectura en 4 capas (`core/`, `shared/`, `features/{auth,events,tickets,checkin}/{domain,data,presentation}`), `go_router` (`S01`–`S06`), `dio` (timeouts `4 s`/`8 s`), `AppConfig` (`--dart-define=API_BASE_URL`), tokens ciruela/hielo (`#2F0C24`, `#592046`, `#BFC6CF`, `#E9EDF2`, `#FFFFFF`), `flutter analyze` limpio y `flutter test` (`5 passed`).
  - [ ] `STG-09` (`#9`) – `STG-15` (`#15`): `sqflite`, Keystore, `ConnectivityProbe`, pantallas `S01`–`S06` y pruebas.
- [ ] **EP-05 · Empaquetado, Pruebas y Entrega (`STG-16` [#16] – `STG-20` [#20]):**
  - `stampgo.apk`, evidencias `P01`–`P10` y `D01`–`D03`, `README.md` (14 puntos), video (5–8 min, 3 voces) y PDF único.
- [ ] *(Opcional)* `docs/wireframes/WIREFRAMES.md` si se requiere respaldo ASCII adicional al prototipo `docs/prototipo/index.html`.
- [x] **Roadmap Paulo actualizado (2026-12-15):** recuperado del stash `roadmap-paulo-fuera-de-stg03` como `docs/planificacion/04-roadmap-paulo.md` (fases 0–6 + grafo de las 14 issues restantes con niveles de paralelismo y cadena crítica). Fases 1–2 (`STG-03`/`STG-04`) cerradas; desbloqueo de Fase 0 parcial (#2, #5, #8 ✅; faltan #9/#10 de Angel). Siguiente paso de Paulo: **#6 `STG-06` ya desbloqueado** (Nivel 0, en paralelo a #7/#9/#10); #11 espera #9/#10, #13 espera #6+#11+#12 y #17 espera #16.

## Notas de continuidad para el siguiente agente

- Todo nuevo ADR debe registrarse simultáneamente en `docs/ADR/README.md` y en `docs/SAD/05-decisiones-arquitectonicas-adr.md`.
- Trabaja por ticket `STG-01`–`STG-20` respetando el responsable (`A`) y los DoD de `docs/planificacion/02-matriz-trazabilidad.md`.
- Respeta estrictamente los contratos de `docs/SAD/03-datos-y-contratos.md` (centavos enteros, `HTTP 422` por campo, perfiles de tarjetas de prueba y payload QR `v: 1`).
- Para requisitos funcionales usa siempre el índice modular `docs/SRS/03-requisitos-funcionales/README.md` y el bloque dueño (`B1`–`B4`); el monolito `docs/SRS/03-requisitos-funcionales.md` ya no existe (eliminado en `7d21978`), no lo recrees ni lo enlaces.
- Actualiza este archivo al cerrar cada tarea.

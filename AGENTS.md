# StampGo · Beyond the Browser

Aplicación móvil **Offline First** de generación, gestión y validación de tickets digitales con código QR para eventos gratuitos y pagados (con pasarela simbólica y comisión del `8%`). El organizador define una fecha de corte (`±24 h`), descarga el padrón cerrado en su teléfono y ejecuta el check-in QR en puerta sin conexión a Internet desde un único punto autorizado, sincronizando los ingresos de forma idempotente al recuperar comunicación.

## Fuentes de verdad (en este orden)

1. `INDICACIONES-RETO/` (`parte1.md`–`parte5.md`) y `CONTEXTO.md` — enunciado oficial del reto *Beyond the Browser*, protocolo `P01`–`P10`, rúbrica y reglas reales del negocio.
2. `docs/ADR/` — decisiones arquitectónicas aceptadas (`ADR-001` a `ADR-004`: Flutter Ruta A, SQLite + Keystore + sync idempotente, FastAPI + PostgreSQL 16 en Docker Compose + builder APK opcional, tokens QR CSPRNG de 256 bits y centavos enteros `+8%`).
3. `docs/SAD/` — arquitectura física (`01`–`05`): vistas C4, flujos Offline First, esquemas PostgreSQL/SQLite, contratos REST `/api/v1/*` y despliegue/seguridad.
4. `docs/SRS/` — requisitos funcionales (`RF-001`–`RF-016` ↔ `RF01`–`RF12`), no funcionales (`RNF01`–`RNF11`), contratos lógicos y plan de pruebas (`P01`–`P10`, `D01`–`D03`).

Si existe contradicción entre documentos, señálala explícitamente; no la resuelvas en silencio ni introduzcas tecnologías fuera de lo aprobado en `docs/ADR/`.

## Estado actual del repo

El proyecto completó su arquitectura base (**SRS + ADR + SAD**):
- **Stack canónico aprobado:**
  - **Cliente móvil (`mobile/`, APK nativa Android):** **Flutter 3.x (Dart 3 · Ruta A)** en 4 capas, `go_router`, `dio` (timeouts finitos `4 s` / `8 s`), `sqflite` (SQLite ACID en disco), `flutter_secure_storage` (Android Keystore), `qr_flutter`, `mobile_scanner` y `connectivity_plus`. **Nunca** corre como contenedor web en producción; se instala como `stampgo.apk` nativa en Android (`RF01`, `RNF11`), contando opcionalmente con un contenedor efímero `flutter-apk-builder` (`--profile build`) solo para compilar el binario de forma reproducible.
  - **Servicios remotos (`backend/` + `docker-compose.yml`):** **Python 3.12 + FastAPI** (`stampgo-api`, Pydantic v2 `422`, SQLAlchemy 2.0, Alembic, JWT/bcrypt) y **PostgreSQL 16** (`stampgo-db`).
- `docs/SRS/`, `docs/ADR/` y `docs/SAD/` están completos y alineados. Restan `docs/wireframes/`, `docs/planificacion/` e inicializar el código de `backend/` y `mobile/`. Consulta siempre `.agents/STATE.md` antes de asumir que un servicio o comando ya está inicializado.

## Según la tarea, consulta

| Tarea | Fuente obligatoria |
| :--- | :--- |
| Reglas de negocio reales (corte, comisión 8%, único punto de check-in) | `CONTEXTO.md` + `docs/SRS/01-introduccion-y-alcance.md` |
| Vistas C4 (Contexto, Contenedores Android vs. Docker, Componentes Flutter/FastAPI) | `docs/SAD/01-vision-y-vistas-c4.md` + `docs/ADR/ADR-001` / `ADR-003` |
| Máquinas de estado, secuencias Offline First, cola `PENDING_SYNC` y resiliencia | `docs/SAD/02-flujos-offline-y-resiliencia.md` + `docs/ADR/ADR-002` |
| Esquemas PostgreSQL 16 / SQLite, contratos REST `/api/v1/*`, QR y tarjetas de prueba | `docs/SAD/03-datos-y-contratos.md` + `docs/ADR/ADR-004` |
| Docker Compose, `.env.example`, compilación `stampgo.apk`, seguridad y logs (`RNF10`) | `docs/SAD/04-despliegue-observabilidad-y-seguridad.md` |
| Requisitos `RF-001`–`RF-016` (`B1`–`B4`) y pantallas `S01`–`S06` | `docs/SRS/03-requisitos-funcionales/README.md` (`B1`–`B4`) |
| Protocolo de supervivencia `P01`–`P10` y pruebas de dominio `D01`–`D03` | `docs/SRS/05-plan-de-pruebas.md` |
| Entregables (`APK`, `README` de 14 puntos, video de 13 puntos, PDF) y rúbrica | `docs/SRS/06-entregables-y-rubrica.md` |
| Desarrollo móvil Flutter Offline First, capas, SQLite/Keystore, QR y sync | `.agents/skills/mobile-offline-architecture/SKILL.md` |
| Diseño móvil UI/UX, tokens, ergonomía táctil, estados offline y pantallas `S01`–`S06` | `.agents/skills/mobile-ui-design/SKILL.md` |
| Doble validación (Flutter + FastAPI `422`), centavos `+8%`, corte y payload QR | `.agents/skills/data-validation/SKILL.md` |

## Invariantes de arquitectura móvil y Offline First

- **Separación estricta en 4 capas (`RNF04`):** `mobile-ui` (pantallas y componentes) → `app-domain` (casos de uso y reglas locales) → `offline-repository` (coordinador local/remoto) → fuentes (`local-store` en disco + `secure-session-store` cifrado + `remote-api` con timeouts finitos). Ninguna pantalla invoca HTTP ni almacenamiento directamente.
- **APK Android autónoma (`RF-001`, `RNF11`):** la aplicación compilada debe instalarse y operar sin IDE, servidor de desarrollo, Metro/Vite dev server ni Expo Go, y jamás puede reducirse a un `WebView` remoto.
- **Dos fallos distribuidos distintos (`RF-014`, `P03` vs. `P09`):** el cliente debe diferenciar ausencia de red en el teléfono (`OFFLINE_NO_NETWORK`) frente a backend caído/timeout con Internet activo (`REMOTE_UNAVAILABLE`).
- **Degradación controlada (`RF-015` / `RF11`):** prohibido simular éxito offline en login/registro inicial, creación/edición de evento, descarga inicial de padrón o compra/emisión de ticket con pago simulado del `8%`.
- **Operación 100% local garantizada (`RF-004`, `RF-012`, `RF-013`):** arranque en frío con sesión vigente, consulta de catálogo cacheado, renderizado local del QR del asistente (`S05`) y escaneo/invalidación atómica en puerta (`ISSUED → USED` + cola `PENDING_SYNC` en `S06`) con sincronización idempotente posterior (`RF-016`).

## Comandos

```bash
# Levantar PostgreSQL 16 + FastAPI (requiere .env o --env-file .env.example en local)
docker compose --env-file .env.example up -d --build

# Simular caída y recuperación del backend (P09 / P10)
docker compose --env-file .env.example stop stampgo-api
docker compose --env-file .env.example start stampgo-api

# Validar configuración Compose y compilar APK con builder efímero opcional
docker compose --env-file .env.example config -q
docker compose --env-file .env.example --profile build run --rm flutter-apk-builder

# Validar migraciones Alembic y suite pytest de backend contra PostgreSQL 16
docker compose --env-file .env.example exec -T stampgo-api alembic upgrade head
docker compose --env-file .env.example exec -T stampgo-api pytest -v

# Analizar y probar cliente móvil Flutter (en host o vía contenedor Flutter)
cd mobile && flutter analyze && flutter test

# Compilar stampgo.apk (definitivo STG-16) y servirla por Wi-Fi para descarga directa en Android
API_BASE_URL=http://<TU_IP_LAN>:8000 ./scripts/build-apk.sh
./scripts/serve-apk.sh 8080
```

> Comando definitivo de compilación (`STG-16`, verificado): `API_BASE_URL=… ./scripts/build-apk.sh` ejecuta `flutter pub get && flutter build apk --release --dart-define=API_BASE_URL=…` y copia el binario a `dist/stampgo.apk`. Requiere `flutter doctor` en verde (Android toolchain); la URL viaja inyectada, nunca quemada en código. La vía efímera con contenedor Flutter-from-Dockerfile (`mobile/Dockerfile.builder`, perfil Compose `--profile build`) sigue siendo la alternativa sin SDK local.

## Al terminar un cambio

- Actualiza la documentación dueña (`docs/SRS/`, `docs/SAD/`, `docs/ADR/` o `docs/planificacion/`) en el mismo cambio si se precisan contratos, pantallas o decisiones.
- Si el cambio toca persistencia, conectividad, pagos simulados o check-in QR, verifica su impacto contra los escenarios `P01`–`P10` y `D01`–`D03` de `docs/SRS/05-plan-de-pruebas.md`.
- Nunca subas secretos, tokens, claves de firma Android (`.keystore` / `.jks`) ni archivos `.env` reales: usa exclusivamente `.env.example`.
- Actualiza `.agents/STATE.md` (handoff vivo) con lo completado, las decisiones nuevas y lo pendiente para la siguiente sesión.

## Configuración de agentes (`.agents/` y `.opencode/`)

- `.agents/STATE.md` — handoff vivo entre sesiones: léelo al iniciar y actualízalo al cerrar cada tarea.
- `.agents/skills/mobile-offline-architecture/SKILL.md` — arquitectura móvil en 4 capas, persistencia transaccional en disco, sesión segura, cámara/render QR offline y sincronización idempotente.
- `.agents/skills/mobile-ui-design/SKILL.md` — diseño visual móvil, design tokens, zonas táctiles (`>= 48dp`), contraste de QR en recintos oscuros y feedback de conectividad/escaneo en `S01`–`S06`.
- `.agents/skills/data-validation/SKILL.md` — doble validación cliente/servidor (`422`), aritmética entera en centavos para la comisión del `8%`, ventanas de corte (`±24 h`) y validación defensiva del payload QR.
- `.opencode/opencode.json` — carga automáticamente `AGENTS.md` y `.agents/STATE.md` como instrucciones base en OpenCode.
- `.agents/GEMINI.md` y `.agents/.windsurfrules.md` — adaptadores de contexto equivalentes para entornos Gemini/Antigravity y Windsurf.

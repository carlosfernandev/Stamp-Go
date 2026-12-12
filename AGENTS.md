# StampGo · Beyond the Browser

Aplicación móvil **Offline First** de generación, gestión y validación de tickets digitales con código QR para eventos gratuitos y pagados (con pasarela simbólica y comisión del `8%`). El organizador define una fecha de corte (`±24 h`), descarga el padrón cerrado en su teléfono y ejecuta el check-in QR en puerta sin conexión a Internet desde un único punto autorizado, sincronizando los ingresos de forma idempotente al recuperar comunicación.

## Fuentes de verdad (en este orden)

1. `INDICACIONES-RETO/` (`parte1.md`–`parte5.md`) y `CONTEXTO.md` — enunciado oficial del reto *Beyond the Browser*, protocolo `P01`–`P10`, rúbrica y reglas reales del negocio.
2. `docs/ADR/` — decisiones arquitectónicas aceptadas (*pendiente de creación al elegir el stack móvil y backend*).
3. `docs/SAD/` — arquitectura física, vistas C4, esquemas de datos y contratos detallados (*pendiente de creación tras los ADR*).
4. `docs/SRS/` — requisitos funcionales (`RF-001`–`RF-016` ↔ `RF01`–`RF12`), no funcionales (`RNF01`–`RNF11`), contratos lógicos y plan de pruebas (`P01`–`P10`, `D01`–`D03`).

Si existe contradicción entre documentos, señálala explícitamente; no la resuelvas en silencio. Mientras no exista un `ADR` aprobado con el stack definitivo, **no asumas ni instales un framework móvil o backend por cuenta propia**.

## Estado actual del repo

El proyecto se encuentra en **Fase 1 (Especificación y preparación agéntica)**:
- `docs/SRS/` (`README.md` y capítulos `01`–`06`) está completo y es deliberadamente **agnóstico al stack**.
- Falta decidir con el equipo la ruta móvil permitida (**Ruta A: Flutter**, **Ruta B: React Native**, **Ruta C: Capacitor / Ionic** o **Ruta D: PWA con APK**) y el stack del backend para redactar `docs/ADR/`, `docs/SAD/`, `docs/wireframes/` y `docs/planificacion/`.
- Aún no existen los directorios `mobile/` ni `backend/`. Consulta siempre `.agents/STATE.md` antes de asumir que un servicio, paquete o comando ya existe.

## Según la tarea, consulta

| Tarea | Fuente obligatoria |
| :--- | :--- |
| Reglas de negocio reales (corte, comisión 8%, único punto de check-in) | `CONTEXTO.md` + `docs/SRS/01-introduccion-y-alcance.md` |
| Arquitectura lógica en 4 capas, propiedad de datos y niveles Offline First | `docs/SRS/02-arquitectura-y-componentes.md` |
| Requisitos `RF-001`–`RF-016`, mapa de pantallas `S01`–`S06` y contratos lógicos | `docs/SRS/03-requisitos-funcionales.md` |
| Atributos `RNF01`–`RNF11` y soluciones inválidas del reto (§07) | `docs/SRS/04-requisitos-no-funcionales-y-despliegue.md` |
| Protocolo de supervivencia `P01`–`P10` y pruebas de dominio `D01`–`D03` | `docs/SRS/05-plan-de-pruebas.md` |
| Entregables (`APK`, `README` de 14 puntos, video de 13 puntos, PDF) y rúbrica | `docs/SRS/06-entregables-y-rubrica.md` |
| Desarrollo móvil Offline First, capas, persistencia, QR y cola de sync | `.agents/skills/mobile-offline-architecture/SKILL.md` |
| Diseño móvil UI/UX, tokens, ergonomía táctil, estados offline y pantallas `S01`–`S06` | `.agents/skills/mobile-ui-design/SKILL.md` |
| Doble validación (cliente móvil + backend `422`), centavos, fechas y payload QR | `.agents/skills/data-validation/SKILL.md` |

## Invariantes de arquitectura móvil y Offline First

- **Separación estricta en 4 capas (`RNF04`):** `mobile-ui` (pantallas y componentes) → `app-domain` (casos de uso y reglas locales) → `offline-repository` (coordinador local/remoto) → fuentes (`local-store` en disco + `secure-session-store` cifrado + `remote-api` con timeouts finitos). Ninguna pantalla invoca HTTP ni almacenamiento directamente.
- **APK Android autónoma (`RF-001`, `RNF11`):** la aplicación compilada debe instalarse y operar sin IDE, servidor de desarrollo, Metro/Vite dev server ni Expo Go, y jamás puede reducirse a un `WebView` remoto.
- **Dos fallos distribuidos distintos (`RF-014`, `P03` vs. `P09`):** el cliente debe diferenciar ausencia de red en el teléfono (`OFFLINE_NO_NETWORK`) frente a backend caído/timeout con Internet activo (`REMOTE_UNAVAILABLE`).
- **Degradación controlada (`RF-015` / `RF11`):** prohibido simular éxito offline en login/registro inicial, creación/edición de evento, descarga inicial de padrón o compra/emisión de ticket con pago simulado del `8%`.
- **Operación 100% local garantizada (`RF-004`, `RF-012`, `RF-013`):** arranque en frío con sesión vigente, consulta de catálogo cacheado, renderizado local del QR del asistente (`S05`) y escaneo/invalidación atómica en puerta (`ISSUED → USED` + cola `PENDING_SYNC` en `S06`) con sincronización idempotente posterior (`RF-016`).

## Comandos

> Pendientes de definir en cuanto se apruebe el stack en `docs/ADR/`. No inventes comandos de compilación, lint o pruebas mientras `mobile/` y `backend/` no estén inicializados; regístralos en esta sección en el mismo cambio que inicialice cada módulo.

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

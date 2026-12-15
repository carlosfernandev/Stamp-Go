# 02. Matriz de Trazabilidad (RTM) para Generación de Tickets

> **Referencias:** [CONTEXTO.md](../../CONTEXTO.md) · [SRS](../SRS/README.md) · [ADR](../ADR/README.md) · [SAD](../SAD/README.md) · [01-matriz-raci.md](./01-matriz-raci.md)

Esta matriz conecta cada ticket de implementación (`STG-01`–`STG-20`) con su requisito del SRS, su especificación física en el SAD/ADR, las pruebas (`P01`–`P10` y `D01`–`D03`) y su **criterio de aceptación (Definition of Done)**.

---

## 1. Matriz de Trazabilidad de Tickets (`STG-01`–`STG-20`)

| Ticket ID | Epic | Título del Ticket | Prioridad | Owner (`A`) | Requisitos SRS | SAD / ADR | Pruebas | Criterio de Aceptación (DoD) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`STG-01`** | `EP-01` | Configurar `docker-compose.yml` (`stampgo-net`) y `.env.example` | `P0 Obligatorio` | Carlos | `RNF03`, `RNF07` | [SAD-04](../SAD/04-despliegue-observabilidad-y-seguridad.md), [ADR-003](../ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md) | `P02`, `P09`, `P10` | `docker compose up -d` levanta `stampgo-db` y `stampgo-api` por DNS interno sin secretos reales; `--profile build` compila `stampgo.apk`. |
| **`STG-02`** | `EP-01` | Implementar modelos SQLAlchemy 2.0 y migraciones Alembic | `P0 Obligatorio` | Carlos | `RF04`, `RNF08` | [SAD-03](../SAD/03-datos-y-contratos.md), [ADR-003](../ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md) | `P02`, `P07`, `D02` | `alembic upgrade head` crea `users`, `events`, `simulated_payments`, `tickets` y `checkin_sync_ops` con sus restricciones `CHECK`/`UNIQUE`. |
| **`STG-03`** | `EP-01` | Configurar núcleo FastAPI (`security` JWT/bcrypt, `422` y `/health`) | `P0 Obligatorio` | Paulo | `RNF02`, `RNF03`, `RNF07`, `RNF10` | [SAD-01](../SAD/01-vision-y-vistas-c4.md), [SAD-03](../SAD/03-datos-y-contratos.md) | `P02`, `P09`, `P10` | `GET /api/v1/health` responde `200`; errores Pydantic retornan `{ code: "VALIDATION_ERROR", errors: {...} }` con logs sanitizados. |
| **`STG-04`** | `EP-02` | Implementar endpoints `/api/v1/auth/*` + `pytest` | `P0 Obligatorio` | Paulo | `RF03`, `RF12`, `RF-003`, `RF-005` | [SAD-03](../SAD/03-datos-y-contratos.md) | `P02`, `D03` | Registro, login y logout operan con contraseñas `bcrypt` y JWT `HS256`; tests `pytest` verifican `201`/`200`/`401`/`409`/`422`. |
| **`STG-05`** | `EP-02` | Implementar CRUD de eventos, ajuste de corte `±24 h` y `/roster` + `pytest` | `P0 Obligatorio` | Carlos | `RF04`, `RF-006`–`RF-009` | [SAD-03](../SAD/03-datos-y-contratos.md), [ADR-004](../ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md) | `P02`, `P08` | Valida propiedad del creador (`403`), margen `±24 h` (`422`), cierre automático `CUTOFF_CLOSED` y entrega de padrón completo. |
| **`STG-06`** | `EP-02` | Implementar emisión gratuita, pago simulado `+8%` y `qr_token` 256-bit + `pytest` | `P0 Obligatorio` | Paulo | `RF04`, `RF-010`, `RF-011`, `RNF07` | [SAD-02](../SAD/02-flujos-offline-y-resiliencia.md), [SAD-03](../SAD/03-datos-y-contratos.md), [ADR-004](../ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md) | `P02`, `D02` | Comisión entera `8%` exacta; rechazos `402` dejan cupo intacto; aprobaciones emiten `qr_token` CSPRNG sin guardar PAN/CVV. |
| **`STG-07`** | `EP-02` | Implementar `POST /api/v1/events/{id}/checkins/sync` idempotente + `pytest` | `P0 Obligatorio` | Angel | `RF09`, `RF-016`, `RNF08` | [SAD-02](../SAD/02-flujos-offline-y-resiliencia.md), [ADR-002](../ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md) | `P07`, `P10` | Lotes duplicados con mismo `operation_id` devuelven `200` sin error ni doble mutación, preservando `checked_in_at` original. |
| **`STG-08`** | `EP-03` | Inicializar Flutter 3 en 4 capas (`go_router`, `dio`, tokens ciruela/hielo) | `P0 Obligatorio` | Carlos | `RF02`, `RNF04`, `RNF05`, `RNF06` | [SAD-01](../SAD/01-vision-y-vistas-c4.md), [ADR-001](../ADR/ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md) | `P01`, `P04` | Cero imports de `dio`/`sqflite` en `presentation/`; timeouts `4 s`/`8 s` en `dio` y tokens semánticos alineados al prototipo. |
| **`STG-09`** | `EP-03` | Implementar `sqflite` (`stampgo_local.db`) y `flutter_secure_storage` (Keystore) | `P0 Obligatorio` | Angel | `RF05`, `RF06`, `RF12`, `RNF07`, `RNF08` | [SAD-03](../SAD/03-datos-y-contratos.md), [ADR-002](../ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md) | `P04`, `P05`, `D03` | Tablas locales ACID con índice `idx_roster_event_qr`; `logout` advierte `PENDING_SYNC` y purga Keystore + SQLite privado. |
| **`STG-10`** | `EP-03` | Implementar `ConnectivityProbe` dual, banner global y sello `lastSyncedAt` | `P0 Obligatorio` | Angel | `RF08`, `RF10`, `RF-014`, `RNF02` | [SAD-02](../SAD/02-flujos-offline-y-resiliencia.md), [ADR-002](../ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md) | `P03`, `P09`, `P10` | Diferencia explícitamente `OFFLINE_NO_NETWORK` (`P03`) vs. `REMOTE_UNAVAILABLE` (`P09`) sin colgar la UI. |
| **`STG-11`** | `EP-03` | Implementar `S01` (Auth/Registro, validación en línea, `RF-015` y arranque en frío) | `P0 Obligatorio` | Paulo | `RF03`, `RF06`, `RF11`, `RF-003`, `RF-004` | [SAD-01](../SAD/01-vision-y-vistas-c4.md), [SAD-02](../SAD/02-flujos-offline-y-resiliencia.md) | `P02`, `P04`, `P06` | Sin conexión bloquea login inicial (`RF-015`) y restaura sesión vigente en arranque frío sin red (`P04`). |
| **`STG-12`** | `EP-04` | Implementar `S02` (Explorar/Mis Eventos) y `S03` (Crear/Corte/Padrón) | `P0 Obligatorio` | Carlos | `RF04`, `RF07`, `RF-006`–`RF-009` | [SAD-02](../SAD/02-flujos-offline-y-resiliencia.md), [SAD-03](../SAD/03-datos-y-contratos.md) | `P02`, `P05`, `P08` | `S02` lee caché local offline sin borrar datos ante error remoto; `S03` descarga padrón post-corte en tx SQLite atómica. |
| **`STG-13`** | `EP-04` | Implementar `S04` (Detalle, cálculo `8%`, tarjeta prueba y bloqueo offline) | `P0 Obligatorio` | Paulo | `RF04`, `RF11`, `RF-010`, `RF-011`, `RF-015` | [SAD-02](../SAD/02-flujos-offline-y-resiliencia.md), [ADR-004](../ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md) | `P02`, `P06`, `D02` | Muestra desglose en centavos + aviso pago simulado; bloquea compra sin red/servidor sin crear QR falso. |
| **`STG-14`** | `EP-04` | Implementar `S05` (Mis Tickets y Visor QR `qr_flutter` 100% offline) | `P0 Obligatorio` | Angel | `RF05`, `RF07`, `RF-012`, `RNF01`, `RNF05` | [SAD-01](../SAD/01-vision-y-vistas-c4.md), [ADR-001](../ADR/ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md) | `P04`, `P05` | Renderiza QR offline sobre `surface-qr-safe` (`#FFFFFF`, `quiet zone >= 4` módulos) con código corto legible. |
| **`STG-15`** | `EP-04` | Implementar `S06` (Escáner `mobile_scanner` offline, `D01` y sync `PENDING_SYNC`) | `P0 Obligatorio` | Angel | `RF09`, `RF-013`, `RF-016`, `RNF01`, `RNF08` | [SAD-02](../SAD/02-flujos-offline-y-resiliencia.md), [ADR-002](../ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md) | `P03`, `P05`, `P07`, `D01` | Escaneo local `ISSUED→USED`; 2.º escaneo rechaza con `checkedInAt` previo; al reconectar vacía `checkin_sync_queue`. |
| **`STG-16`** | `EP-05` | Compilar `stampgo.apk` standalone y validar instalación física (`P01`) | `P0 Obligatorio` | Carlos | `RF01`, `RNF09`, `RNF11` | [SAD-04](../SAD/04-despliegue-observabilidad-y-seguridad.md), [ADR-001](../ADR/ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md) | `P01`, `P04` | `stampgo.apk` se instala y ejecuta en Android físico sin cable USB, IDE, Metro ni Expo Go. |
| **`STG-17`** | `EP-05` | Ejecutar y documentar evidencias `P01`–`P06` y `D03` en `docs/evidencias/` | `P0 Obligatorio` | Paulo | `RF01`–`RF12`, `RNF01`, `RNF02`, `RNF11` | [Plan Pruebas](../SRS/05-plan-de-pruebas.md) | `P01`–`P06`, `D03` | Capturas/logs sanitizados y verificación SQLite/Android de instalación, modo avión, arranque frío, degradación y logout. |
| **`STG-18`** | `EP-05` | Ejecutar y documentar evidencias `P07`–`P10`, `D01` y `D02` en `docs/evidencias/` | `P0 Obligatorio` | Angel | `RF04`, `RF08`–`RF11`, `RNF02`, `RNF08` | [Plan Pruebas](../SRS/05-plan-de-pruebas.md) | `P07`–`P10`, `D01`, `D02` | Evidencia reproducible de sync `PENDING_SYNC → SYNCED`, caída/recuperación `stampgo-api`, doble QR y pago `+8%`. |
| **`STG-19`** | `EP-05` | Redactar `README.md` (14 puntos) y publicar Release `v1.0.0` con APK | `P0 Obligatorio` | Carlos | `RNF09`, `RNF10` | [Entregables](../SRS/06-entregables-y-rubrica.md) | `P01`–`P10` | `README.md` cubre los 14 puntos exigidos y la APK pública descarga sin login desde GitHub Releases. |
| **`STG-20`** | `EP-05` | Grabar video (5–8 min, 3 voces) y generar PDF único para aula virtual | `P0 Obligatorio` | Carlos | `RF01`–`RF12`, `RNF01`–`RNF11` | [Entregables](../SRS/06-entregables-y-rubrica.md) | `P01`–`P10`, `D01`–`D03` | Video cubre los 13 puntos; `GrupoXX_BeyondTheBrowser.pdf` tiene todos los enlaces verificados en ventana incógnito. |

---

## 2. Matriz de Cobertura Inversa: Pruebas `P01`–`P10` y `D01`–`D03` → Tickets

| Prueba | Escenario | Tickets que la implementan | Ticket de evidencia | Responsable (`A`) |
| :--- | :--- | :--- | :--- | :--- |
| **`P01`** | Instalación autónoma de `stampgo.apk` en Android | `STG-08`, `STG-16` | `STG-17` | Paulo |
| **`P02`** | Autenticación y consumo remoto real (eventos, ticket, padrón) | `STG-01`–`STG-06`, `STG-11`–`STG-13` | `STG-17` | Paulo |
| **`P03`** | Activación de modo avión (detección `OFFLINE_NO_NETWORK`) | `STG-10`, `STG-15` | `STG-17` | Paulo |
| **`P04`** | Cierre total y arranque en frío offline sin perder sesión/datos | `STG-08`, `STG-09`, `STG-11`, `STG-14`, `STG-16` | `STG-17` | Paulo |
| **`P05`** | Navegación y consulta/operación local offline (`S02`–`S06`) | `STG-09`, `STG-12`, `STG-14`, `STG-15` | `STG-17` | Paulo |
| **`P06`** | Degradación controlada en escritura remota sin conexión (`RF11`) | `STG-11`, `STG-12`, `STG-13` | `STG-17` | Paulo |
| **`P07`** | Restablecimiento de red y sincronización idempotente (`PENDING_SYNC → SYNCED`) | `STG-07`, `STG-10`, `STG-15` | `STG-18` | Angel |
| **`P08`** | Cambio en servidor reflejado localmente al refrescar | `STG-05`, `STG-12` | `STG-18` | Angel |
| **`P09`** | Caída de `stampgo-api` manteniendo Internet activo (`REMOTE_UNAVAILABLE`) | `STG-01`, `STG-03`, `STG-10`, `STG-13` | `STG-18` | Angel |
| **`P10`** | Recuperación de `stampgo-api` sin reinstalar la APK | `STG-01`, `STG-07`, `STG-10`, `STG-15` | `STG-18` | Angel |
| **`D01`** | Rechazo de QR duplicado e inválido en puerta (modo avión) | `STG-09`, `STG-15` | `STG-18` | Angel |
| **`D02`** | Comisión exacta del `8%` en centavos y rechazo de tarjeta de prueba | `STG-06`, `STG-13` | `STG-18` | Angel |
| **`D03`** | Cierre de sesión con purga segura y aislamiento multiusuario | `STG-04`, `STG-09`, `STG-11` | `STG-17` | Paulo |

---

## 3. Cobertura de la Rúbrica Oficial (`100%`)

| Criterio oficial | Ponderación | Requisitos SRS | Tickets relacionados | Evidencia principal en entrega |
| :--- | :---: | :--- | :--- | :--- |
| **Desarrollo móvil, compilación e instalación de la APK** | **20%** | `RF01`, `RF02`, `RNF09`, `RNF11` | `STG-08`, `STG-16`, `STG-17`, `STG-19` | `stampgo.apk` pública en GitHub Releases e instalada en Android físico (`P01`). |
| **Funcionamiento y navegación sin conexión** | **25%** | `RF06`, `RF07`, `RNF01` | `STG-11`, `STG-12`, `STG-14`, `STG-15`, `STG-17` | Arranque en frío (`P04`), visor QR offline (`S05`) y escáner en puerta (`S06`, `D01`). |
| **Persistencia local y actualización de información** | **20%** | `RF05`, `RF09`, `RF10`, `RNF08` | `STG-07`, `STG-09`, `STG-12`, `STG-15`, `STG-18` | Tablas `sqflite` persistentes, sello `lastSyncedAt` y sync idempotente (`P07`, `P08`). |
| **Arquitectura, autenticación e integración con servicios remotos** | **15%** | `RF03`, `RF04`, `RF12`, `RNF03`, `RNF04`, `RNF07` | `STG-01`–`STG-06`, `STG-08`, `STG-11`, `STG-13` | 4 capas Flutter, Keystore, FastAPI + PostgreSQL en Compose, `D02` y `D03`. |
| **Resiliencia, gestión de fallos y recuperación** | **10%** | `RF08`, `RF11`, `RNF02`, `RNF06`, `RNF10` | `STG-03`, `STG-10`, `STG-13`, `STG-17`, `STG-18` | Distinción `P03` vs. `P09`, degradación controlada (`P06`), recuperación (`P10`) y logs sanitizados. |
| **Experiencia de usuario y organización de la aplicación** | **5%** | `RF02`, `RNF05` | `STG-08`, `STG-11`–`STG-15` | 6 pantallas `S01`–`S06`, paleta ciruela/hielo, ergonomía `>= 48dp` y contraste WCAG AA. |
| **Documentación, repositorio y defensa técnica** | **5%** | — | `STG-17`–`STG-20` + `SRS`/`ADR`/`SAD` | `README.md` (14 puntos), video (5–8 min, 3 voces) y PDF único verificado en incógnito. |
| **TOTAL** | **`100%`** | **`RF01`–`RF12` / `RNF01`–`RNF11`** | **`STG-01`–`STG-20`** | — |

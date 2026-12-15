# 01. Matriz RACI por Épicas y Entregables

> **Referencias:** [INDICACIONES-RETO/parte4.md](../../INDICACIONES-RETO/parte4.md) · [README.md](./README.md) · [02-matriz-trazabilidad.md](./02-matriz-trazabilidad.md)

---

## Convención RACI y reglas de gobierno

| Rol | Significado | Regla en StampGo |
| :--- | :--- | :--- |
| **`R`** | **Responsible** (Ejecutor) | Implementa, prueba o redacta el entregable en su rama y abre el Pull Request. |
| **`A`** | **Accountable** (Aprobador único) | **Exactamente una persona (`A` o `A/R`) por fila** responde por la calidad del ticket y aprueba el cierre/merge. |
| **`C`** | **Consulted** (Consultado) | Revisa contratos compartidos (`/api/v1/*`, esquemas SQLite/PostgreSQL, payload QR) y valida integración cruzada. |
| **`I`** | **Informed** (Informado) | Conoce el resultado para integrar sus módulos sin bloquearse. |

*(Nota: **`A/R`** indica que el mismo integrante ejecuta el ticket y es su único aprobador responsable de cierre).*

---

## Matriz RACI completa (`EP-01` a `EP-05`)

### EP-01 · Infraestructura, Docker Compose y Base Backend

| Ticket | Entregable / Tarea | Carlos | Paulo | Angel |
| :--- | :--- | :---: | :---: | :---: |
| `STG-01` | `docker-compose.yml` (`stampgo-db`, `stampgo-api`, perfil `--profile build` `flutter-apk-builder`) y `.env.example` sin secretos | **`A/R`** | `C` | `C` |
| `STG-02` | Modelos SQLAlchemy 2.0 y migraciones Alembic (`users`, `events`, `simulated_payments`, `tickets`, `checkin_sync_ops`) | **`A/R`** | `C` | `C` |
| `STG-03` | Núcleo FastAPI (`config`, `security` JWT/bcrypt, handler global `HTTP 422` y `GET /api/v1/health`) | `C` | **`A/R`** | `I` |

### EP-02 · API de Negocio (`backend/` · FastAPI)

| Ticket | Entregable / Tarea | Carlos | Paulo | Angel |
| :--- | :--- | :---: | :---: | :---: |
| `STG-04` | Endpoints de autenticación (`POST /auth/register`, `/auth/login`, `/auth/logout`) + pruebas `pytest` | `I` | **`A/R`** | `C` |
| `STG-05` | Endpoints de eventos, corte `±24 h` (`GET/POST /events`, `PATCH /cutoff`) y padrón cerrado (`GET /roster`) + `pytest` | **`A/R`** | `I` | `C` |
| `STG-06` | Emisión gratuita y pasarela simbólica `+8%` en centavos (`POST /tickets/free`, `/purchase`, `GET /tickets/me`, QR 256-bit) + `pytest` (`D02`) | `C` | **`A/R`** | `C` |
| `STG-07` | Endpoint idempotente de check-ins (`POST /events/{id}/checkins/sync` con `checkin_sync_ops`) + `pytest` | `C` | `I` | **`A/R`** |

### EP-03 · Base Móvil Flutter, Persistencia Local y Conectividad

| Ticket | Entregable / Tarea | Carlos | Paulo | Angel |
| :--- | :--- | :---: | :---: | :---: |
| `STG-08` | Proyecto `mobile/` Flutter 3 en 4 capas (`features/`, `shared/ui` con tokens ciruela/hielo, `go_router`, `dio` 4s/8s) | **`A/R`** | `C` | `C` |
| `STG-09` | Persistencia `sqflite` (`stampgo_local.db` ACID + índice `idx_roster_event_qr`) y `flutter_secure_storage` (Keystore + purga `logout` `D03`) | `C` | `C` | **`A/R`** |
| `STG-10` | `ConnectivityProbe` dual (`ONLINE`, `OFFLINE_NO_NETWORK`, `REMOTE_UNAVAILABLE`), banner global y sello `lastSyncedAt` | `C` | `I` | **`A/R`** |
| `STG-11` | Pantalla `S01` (Acceso/Registro + validación en línea + degradación controlada `RF-015` + arranque en frío offline `P04`) | `I` | **`A/R`** | `C` |

### EP-04 · Flujos Móviles (`S02`–`S06`), QR Offline y Sincronización

| Ticket | Entregable / Tarea | Carlos | Paulo | Angel |
| :--- | :--- | :---: | :---: | :---: |
| `STG-12` | Pantallas `S02` (Explorar/Mis Eventos con caché offline `P05`/`P08`) y `S03` (Crear/Administrar evento, corte `±24 h` y descarga de padrón) | **`A/R`** | `I` | `C` |
| `STG-13` | Pantalla `S04` (Detalle, desglose `8%` en centavos, perfiles de tarjeta de prueba y bloqueo offline `P06`/`D02`) | `I` | **`A/R`** | `C` |
| `STG-14` | Pantalla `S05` (Mis Tickets y visor `qr_flutter` sobre `surface-qr-safe` con `quiet zone >= 4` módulos, 100% offline) | `I` | `C` | **`A/R`** |
| `STG-15` | Pantalla `S06` (Escáner `mobile_scanner` offline `ISSUED→USED`, rechazo duplicado `D01`, cola `PENDING_SYNC` y sync `P07`/`P10`) | `C` | `I` | **`A/R`** |

### EP-05 · Empaquetado APK, Pruebas `P01`–`P10` y Entrega Final

| Ticket | Entregable / Tarea | Carlos | Paulo | Angel |
| :--- | :--- | :---: | :---: | :---: |
| `STG-16` | Compilación reproducible de `stampgo.apk` release (`flutter build apk --release` / `flutter-apk-builder`) e instalación física (`P01`) | **`A/R`** | `C` | `C` |
| `STG-17` | Ejecución y evidencias en `docs/evidencias/` de `P01`–`P06` y `D03` (APK, modo avión, arranque frío, degradación y logout) | `C` | **`A/R`** | `R` |
| `STG-18` | Ejecución y evidencias en `docs/evidencias/` de `P07`–`P10`, `D01` y `D02` (sync idempotente, caída backend, doble QR y pago `+8%`) | `C` | `R` | **`A/R`** |
| `STG-19` | `README.md` final (14 puntos obligatorios) y publicación de `stampgo.apk` en GitHub Releases (`v1.0.0`) | **`A/R`** | `C` | `C` |
| `STG-20` | Video de demostración y defensa (5–8 min, 13 puntos, 3 voces) y PDF único `GrupoXX_BeyondTheBrowser.pdf` verificado en incógnito | **`A`** | `R` | `R` |

---

## Balance de carga por integrante

| Integrante | Tickets como `A` / `A/R` | Tickets como `R` adicional | Épicas principales |
| :--- | :---: | :---: | :--- |
| **Carlos** | **8** (`STG-01, 02, 05, 08, 12, 16, 19` + `A` en `STG-20`) | `—` | `EP-01`, `EP-02`, `EP-03`, `EP-04`, `EP-05` |
| **Paulo** | **6** (`STG-03, 04, 06, 11, 13, 17`) | **2** (`STG-18, 20`) | `EP-01`, `EP-02`, `EP-03`, `EP-04`, `EP-05` |
| **Angel** | **6** (`STG-07, 09, 10, 14, 15, 18`) | **2** (`STG-17, 20`) | `EP-02`, `EP-03`, `EP-04`, `EP-05` |
| **Total** | **20 tickets (`100%` cobertura con 1 único `A` por fila)** | — | `EP-01`–`EP-05` |

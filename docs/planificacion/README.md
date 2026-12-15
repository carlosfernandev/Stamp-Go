# Planificación, Matriz RACI y Trazabilidad · StampGo

**Reto:** Beyond the Browser — Desarrollo de aplicaciones móviles y multiplataforma con autonomía offline  
**Plataforma:** **StampGo** · Tickets digitales con código QR y check-in Offline First  
**Stack aprobado:** **Flutter 3 (Dart 3 · Ruta A)** + `sqflite` / Keystore · **Python 3.12 (FastAPI)** + **PostgreSQL 16** en **Docker Compose**  
**Referencias:** [CONTEXTO.md](../../CONTEXTO.md) · [INDICACIONES-RETO](../../INDICACIONES-RETO/parte1.md) · [SRS](../SRS/README.md) · [ADR](../ADR/README.md) · [SAD](../SAD/README.md)

---

## Documentos de planificación

| Archivo | Contenido principal |
| :--- | :--- |
| [01-matriz-raci.md](./01-matriz-raci.md) | Matriz **RACI** por épicas (`EP-01`–`EP-05`, tickets `STG-01`–`STG-20`) para los 3 integrantes del equipo y balance de carga verificable en GitHub/Video. |
| [02-matriz-trazabilidad.md](./02-matriz-trazabilidad.md) | **Matriz de Trazabilidad (RTM)** con criterios DoD, cobertura inversa `P01`–`P10` / `D01`–`D03` y mapeo contra la rúbrica oficial de evaluación (`100%`). |
| [03-issues-github.md](./03-issues-github.md) | Catálogo completo de los **20 issues (`STG-01`–`STG-20`)** listos/publicados en GitHub vía `gh` CLI con sus checklists y enlaces. |
| [04-roadmap-paulo.md](./04-roadmap-paulo.md) | **Roadmap de Paulo** (`owner:Paulo`: #6, #11, #13, #17 + apoyo `R` en #18/#20): grafo de dependencias de las 14 issues restantes, niveles de paralelismo, cadena crítica del equipo, ramas sugeridas, checklists y DoD por ticket. |

---

## Estructura del equipo (3 integrantes)

> [!IMPORTANT]
> Conforme a [INDICACIONES-RETO/parte4.md](../../INDICACIONES-RETO/parte4.md), los tres integrantes deben mantener contribuciones verificables en GitHub (ramas, commits, pull requests y revisiones) y presentar su aporte con voz propia en el video de demostración (5 a 8 minutos).

| Integrante | Rol principal en StampGo | Área de propiedad | Tramo en video (5–8 min) |
| :--- | :--- | :--- | :--- |
| **Carlos** | **Arquitectura, Infraestructura & Core Eventos** | `docker-compose.yml`, esquema PostgreSQL/Alembic, eventos/corte (`±24 h`), arquitectura Flutter 4 capas, `S02`/`S03`, compilación `stampgo.apk`, `README.md` y entrega final | Presentación del problema/arquitectura, `S02`/`S03` y cierre técnico |
| **Paulo** | **Backend Auth/Pagos `8%` & Flujos Asistente** | Base FastAPI (`HTTP 422`), autenticación JWT/bcrypt, pasarela simbólica `+8%`, `S01`, `S04` (pago simulado), evidencias `P01`–`P06` y `D03` | Auth real, pago simulado `+8%` (`D02`), modo avión y degradación controlada (`P03`–`P06`) |
| **Angel** | **Persistencia Offline, Escáner QR & Sync** | `sqflite` + Keystore (`D03`), sonda dual `P03`/`P09`, `S05` (visor QR offline), `S06` (escáner check-in offline + `PENDING_SYNC`), endpoint idempotente `/checkins/sync`, evidencias `P07`–`P10` y `D01` | Arranque en frío (`P04`), visor QR (`S05`), doble escaneo (`D01`), sync (`P07`) y caída backend (`P09`/`P10`) |

---

## Estado base ya completado (Pre-implementación)

Antes de ejecutar los tickets de código (`STG-01`–`STG-20`), ya se encuentran cerrados en `main`:
- **Especificación (`docs/SRS/`):** `README.md`, `01`–`06` y bloques funcionales modulares `03-requisitos-funcionales/B1`–`B4` (`RF-001`–`RF-016` ↔ `RF01`–`RF12`, `RNF01`–`RNF11`, `P01`–`P10`, `D01`–`D03`).
- **Decisiones y Arquitectura (`docs/ADR/` y `docs/SAD/`):** `ADR-001`–`ADR-004` y capítulos `SAD` `01`–`05`.
- **Prototipo visual interactivo (`docs/prototipo/index.html`):** pantallas `S01`–`S06`, paleta pura ciruela/hielo, simulador de conectividad y validaciones base (`8a53a00`).

---

## Hoja de ruta de ejecución por fases

| Fase | Foco de trabajo | Tickets clave |
| :--- | :--- | :--- |
| **Fase 2 · Infraestructura y Backend FastAPI** | `docker-compose.yml`, `.env.example`, PostgreSQL 16 + Alembic, auth JWT, eventos/corte `±24 h`, pago simbólico `+8%`, tokens QR 256-bit y sync idempotente. | `STG-01` a `STG-07` |
| **Fase 3 · Cliente Móvil Flutter Offline First** | Estructura 4 capas, `sqflite` + Keystore, sonda dual `P03`/`P09`, pantallas `S01`–`S06`, visor QR `surface-qr-safe` y escáner offline `PENDING_SYNC`. | `STG-08` a `STG-15` |
| **Fase 4 · Empaquetado APK, Supervivencia y Entrega** | Compilación `stampgo.apk`, pruebas en Android real (`P01`–`P10`, `D01`–`D03`), `README.md` (14 puntos), GitHub Release `v1.0.0`, video (5–8 min) y PDF verificado en incógnito. | `STG-16` a `STG-20` |

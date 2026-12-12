# Documento de Arquitectura de Software (SAD)

**Reto:** Beyond the Browser — Desarrollo de aplicaciones móviles y multiplataforma con autonomía offline  
**Plataforma y dominio:** **StampGo** · Generación, gestión y validación Offline First de tickets digitales con código QR  
**Stack aprobado:** **Flutter (Dart 3 · Ruta A)** + **SQLite / Android Keystore** · **Python 3.12 (FastAPI)** + **PostgreSQL 16** en **Docker Compose**  
**Referencias base:** [CONTEXTO.md](../../CONTEXTO.md) · [INDICACIONES-RETO](../../INDICACIONES-RETO/parte1.md) · [SRS](../SRS/README.md) · [ADR](../ADR/README.md)

---

## Propósito del SAD

Este Documento de Arquitectura de Software (SAD) traduce los requisitos funcionales (`RF-001`–`RF-016` ↔ `RF01`–`RF12`) y no funcionales (`RNF01`–`RNF11`) del [SRS](../SRS/README.md) en una arquitectura física concreta basada en las decisiones aceptadas en [docs/ADR/](../ADR/README.md): vistas C4, máquinas de estado y secuencias Offline First, modelos Entidad-Relación (PostgreSQL remoto y SQLite local), contratos HTTP/JSON de FastAPI, estrategia de compilación/despliegue con Docker Compose + APK nativa Android, seguridad y observabilidad.

---

## Núcleo obligatorio vs. Ampliaciones integradas y opcionales

> [!IMPORTANT]
> Conforme a [INDICACIONES-RETO](../../INDICACIONES-RETO/parte1.md), la aplicación móvil **StampGo** se compila e instala obligatoriamente como **APK nativa autónoma en Android** (`RF01`, `RNF11`) y **nunca** se ejecuta como un contenedor web dentro de un `WebView`. Docker Compose orquesta exclusivamente los servicios de backend (`stampgo-api` y `stampgo-db`) y provee, de forma opcional bajo `--profile build`, una fábrica efímera de compilación (`flutter-apk-builder`) para generar el binario `stampgo.apk` de manera reproducible.

| Clasificación | Componente | Tecnología concreta | Responsabilidad arquitectónica |
| :--- | :--- | :--- | :--- |
| **Núcleo obligatorio** | **`stampgo-mobile` (`mobile/`)** | Flutter 3.x (Dart 3) · APK Android (`go_router`, `dio`, `qr_flutter`, `mobile_scanner`) | Seis pantallas (`S01`–`S06`) en 4 capas (`RNF04`), arranque en frío sin red (`P04`), visor QR offline (`S05`), degradación controlada (`RF-015`) y sonda dual `P03`/`P09`. |
| **Núcleo obligatorio** | **Persistencia móvil (`local-store` + `secure-session-store`)** | `sqflite` (SQLite ACID en disco) + `flutter_secure_storage` (Android Keystore) | Caché transaccional de catálogo, tickets propios y padrón cerrado post-corte; resguardo cifrado de JWT y limpieza multiusuario en `logout` (`D03`). |
| **Núcleo obligatorio** | **`stampgo-api` (`backend/`)** | Python 3.12 · FastAPI + Pydantic v2 + SQLAlchemy 2.0 + Alembic | Autenticación JWT/bcrypt, CRUD de eventos y margen de corte (`±24 h`), pasarela simbólica en centavos (`+8%`), tokens QR CSPRNG de 256 bits y padrón cerrado. |
| **Núcleo obligatorio** | **`stampgo-db`** | PostgreSQL 16 (`postgres:16-alpine`) | Persistencia relacional transaccional del servidor con control de concurrencia de cupos (`SELECT ... FOR UPDATE`) e integridad referencial. |
| **Núcleo obligatorio** | **`docker-compose.yml`** | Docker Compose (`stampgo-net`) | Orquestación reproducible del backend y PostgreSQL por DNS interno (sin IPs fijas) y simulación controlada de `P09`/`P10` (`stop`/`start`). |
| **Ampliación integrada al dominio** | **Check-in Offline Nivel 3 + Sync Idempotente** | Tabla SQLite `checkin_sync_queue` + endpoint `POST /api/v1/events/{id}/checkins/sync` | Escaneo e invalidación QR en puerta 100% sin red (`ISSUED → USED` + `PENDING_SYNC`) y reconciliación posterior idempotente por `operation_id`/`ticket_id`. |
| **Ampliación operativa opcional** | **`flutter-apk-builder`** | Contenedor efímero Docker (`--profile build`, Flutter + JDK 17 + Android SDK) | Compila `mobile/` y exporta `stampgo.apk` al host sin exigir Android Studio local, sin sustituir la ejecución nativa obligatoria en el teléfono Android. |

---

## Estructura del SAD

| Módulo | Contenido principal |
| :--- | :--- |
| [01-vision-y-vistas-c4.md](./01-vision-y-vistas-c4.md) | Drivers arquitectónicos (`RNF01`–`RNF11`), vistas C4 Nivel 1 (Contexto), Nivel 2 (Contenedores: Dispositivo Android vs. Docker Host) y Nivel 3 (Componentes de Flutter y FastAPI). |
| [02-flujos-offline-y-resiliencia.md](./02-flujos-offline-y-resiliencia.md) | Máquinas de estado (evento, ticket/sync y conectividad), secuencias Mermaid (`P02`/`D02` pago simulado `8%` y `P03`–`P07`/`D01` check-in QR offline + sync) y estrategia de resiliencia (`P01`–`P10`). |
| [03-datos-y-contratos.md](./03-datos-y-contratos.md) | Diagramas Entidad-Relación de PostgreSQL 16 (`stampgo-db`) y SQLite (`local-store`), contratos REST HTTP/JSON (`/api/v1/*`), esquema `422`, payload QR y tarjetas de prueba. |
| [04-despliegue-observabilidad-y-seguridad.md](./04-despliegue-observabilidad-y-seguridad.md) | Topología Docker Compose + compilación APK, variables `.env.example` / `--dart-define`, políticas de seguridad (`Keystore`, `HTTPS`, `CSPRNG`) y logs sanitizados (`RNF10`). |
| [05-decisiones-arquitectonicas-adr.md](./05-decisiones-arquitectonicas-adr.md) | Resumen ejecutivo y puente de trazabilidad hacia el catálogo modular [docs/ADR/README.md](../ADR/README.md) (`ADR-001` a `ADR-004`). |

# StampGo · Beyond the Browser

> Aplicación móvil **Offline First** para la generación, gestión, pago simulado y validación de tickets digitales con código QR en eventos gratuitos y pagados, diseñada para operar en puerta sin conexión a Internet desde un único punto autorizado y sincronizar ingresos de forma idempotente al recuperar conectividad.

![Wireframe minimalista de resiliencia Offline First en StampGo](docs/wireframes/stampgo-resilience-wireframe.jpg)

---

## 1. Nombre y descripción de la aplicación

**StampGo** resuelve el problema real del control de acceso en eventos cuando la conectividad en puerta es inestable o inexistente. El flujo completo cubre:

- **Eventos gratuitos y pagados:** el organizador define aforo, fecha de inicio y **fecha de corte** (`±24 h` respecto al corte original).
- **Pasarela simbólica con comisión del `8%`:** cálculo exacto en centavos enteros (`fee = (base * 8 + 50) // 100`) con perfiles deterministas de tarjeta de prueba sin almacenar PAN ni CVV reales (`RN-17`).
- **Emisión criptográfica:** cada ticket confirmado genera un `qr_token` CSPRNG de 256 bits (`secrets.token_urlsafe(32)`) y un código corto legible (`STG-XXXXXX`).
- **Padrón cerrado y check-in offline en puerta:** cumplido el corte, el organizador descarga el padrón completo al dispositivo móvil y valida ingresos en **modo avión** (`ISSUED → USED`) en un único punto autorizado, encolando las operaciones en `PENDING_SYNC` para reconciliarlas de manera idempotente al reconectar.

---

## 2. Integrantes del equipo

| Integrante | Usuario GitHub | Rol principal en el proyecto |
| :--- | :--- | :--- |
| **Carlos Fernando Patiño García** | `@carlosfernandev` | Infraestructura Docker, modelos/migraciones, eventos/padrón, arquitectura móvil, `S02`/`S03`, compilación APK y entrega |
| **Paulo Orrala Arriaga** | `@Soulsilver-awsd` | Núcleo FastAPI, autenticación JWT/bcrypt, pasarela simbólica `+8%`, `S01`, `S04` y ejecución de evidencias |
| **Ángel Alejandro Villón Panimboza** | `@angelcontres` | Persistencia local `sqflite`/Keystore, sonda dual de conectividad, visor QR `S05`, escáner offline `S06`, sync idempotente y documentación de cierre |

Matriz de responsabilidades completa: [`docs/planificacion/01-matriz-raci.md`](docs/planificacion/01-matriz-raci.md).

---

## 3. Tecnologías utilizadas y justificación técnica

| Capa | Tecnología | Justificación técnica |
| :--- | :--- | :--- |
| **Cliente móvil (APK nativa)** | **Flutter 3.x (Dart 3 · Ruta A)** | Binario nativo Android (`stampgo.apk`) sin depender de bundler/Metro/WebView; arquitectura estricta en 4 capas ([`ADR-001`](docs/ADR/ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md)). |
| **Navegación y red móvil** | `go_router`, `dio`, `connectivity_plus` | Rutas declarativas `S01`–`S06`, timeouts finitos (`4 s` sonda / `8 s` transacciones) y diferenciación explícita entre falta de red y backend caído. |
| **Persistencia y seguridad móvil** | `sqflite`, `flutter_secure_storage` | Base SQLite ACID en disco (`stampgo_local.db`) para padrón/cola y Android Keystore cifrado para sesión JWT ([`ADR-002`](docs/ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md)). |
| **QR offline** | `qr_flutter`, `mobile_scanner` (v7) | Renderizado local sobre lienzo blanco de alto contraste (`quiet zone >= 4` módulos) y lectura por cámara sin red. |
| **Backend** | **Python 3.12 + FastAPI + SQLAlchemy 2.0 + Alembic + Pydantic v2** | Contratos REST `/api/v1/*` tipados, sobre `HTTP 422` normalizado por campo, hash `bcrypt` y JWT `HS256` ([`ADR-003`](docs/ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md)). |
| **Base de datos remota** | **PostgreSQL 16** (`postgres:16-alpine`) | Integridad referencial, restricciones `CHECK`/`UNIQUE` y deduplicación transaccional de `checkin_sync_ops` ([`ADR-004`](docs/ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md)). |
| **Contenedores** | **Docker Compose** (`stampgo-net`) | Orquestación reproducible de `stampgo-db` y `stampgo-api` por DNS interno, más perfil efímero `flutter-apk-builder` (`--profile build`). |

---

## 4. Requisitos previos e instrucciones de instalación del entorno

### Requisitos previos

- **Git**
- **Docker Desktop / Docker Engine** con **Docker Compose v2**
- **Flutter 3.x + Android SDK** (solo si se compila la APK localmente en el host; opcional si se usa el perfil Docker `--profile build`)
- **Python 3.12** (opcional, para ejecutar `pytest` localmente fuera del contenedor)
- **ADB** (`Android Debug Bridge`, opcional para instalar la APK por USB en un dispositivo físico)

### Instalación inicial

```bash
git clone https://github.com/carlosfernandev/Stamp-Go.git
cd Stamp-Go
cp .env.example .env
```

> Edita `.env` con valores locales seguros (nunca subas `.env` ni claves de firma a Git).

---

## 5. Instrucciones reproducibles de compilación y generación de la APK

La URL del servidor se inyecta al compilar mediante `--dart-define=API_BASE_URL=...` (nunca se quema en el código fuente).

### Opción A · Script reproducible en host con Flutter + Android SDK

```bash
API_BASE_URL=https://tu-servidor ./scripts/build-apk.sh
# Ejemplo en red LAN local:
API_BASE_URL=http://192.168.1.67:8000 ./scripts/build-apk.sh
```

El artefacto compilado se genera en `dist/stampgo.apk` (ignorado por Git).

### Opción B · Comando directo de Flutter

```bash
cd mobile
flutter pub get
flutter build apk --release --dart-define=API_BASE_URL=http://192.168.1.67:8000
```

### Opción C · Contenedor efímero Docker (`--profile build`)

Para hosts sin Android SDK instalado:

```bash
API_BASE_URL=http://192.168.1.67:8000 docker compose --env-file .env.example --profile build run --rm flutter-apk-builder
```

### Instalación en Android físico (`P01`)

```bash
adb install -r dist/stampgo.apk
```

También puede transferirse `stampgo.apk` directamente al teléfono e instalarse de forma autónoma sin cable USB, IDE, Metro ni Expo Go.

---

## 6. Configuración y puesta en marcha de los servicios remotos (`backend/`)

### Variables de entorno (`.env.example`)

| Variable | Propósito | Ejemplo en `.env.example` |
| :--- | :--- | :--- |
| `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, `POSTGRES_PORT` | Credenciales y puerto de `stampgo-db` | `stampgo_user`, `change_me_local_only`, `stampgo_db`, `5432` |
| `API_PORT` | Puerto expuesto de `stampgo-api` | `8000` |
| `DATABASE_URL` | Cadena de conexión interna vía DNS `stampgo-db:5432` | `postgresql+psycopg://stampgo_user:change_me_local_only@stampgo-db:5432/stampgo_db` |
| `JWT_SECRET_KEY`, `JWT_ALGORITHM`, `JWT_ACCESS_TOKEN_EXPIRE_HOURS` | Firma y expiración de sesiones JWT | `replace_with_32_byte_random_hex_in_local_env`, `HS256`, `72` |
| `LOG_LEVEL`, `CORS_ALLOWED_ORIGINS` | Nivel de logs sanitizados y CORS | `INFO`, `*` |
| `API_BASE_URL` | URL inyectada al compilar la APK | `https://stampgo-api.ejemplo.org` |

### Levantar PostgreSQL 16 + FastAPI

```bash
# Validar configuración Compose
docker compose --env-file .env.example config -q

# Levantar base de datos y API (ejecuta migraciones Alembic automáticamente)
docker compose --env-file .env.example up -d --build

# Verificar sonda de salud pública
curl http://127.0.0.1:8000/api/v1/health
```

### Simular caída y recuperación del backend (`P09` / `P10`)

```bash
docker compose --env-file .env.example stop stampgo-api
docker compose --env-file .env.example start stampgo-api
```

### Pruebas automatizadas

```bash
# Backend (70 tests, contra PostgreSQL 16 real en Docker)
docker compose --env-file .env.example exec -T stampgo-api pytest -v

# Cliente móvil (106 tests)
cd mobile && flutter analyze && flutter test
```

---

## 7. Descripción y diagrama de la arquitectura implementada

El cliente móvil sigue una **arquitectura estricta en 4 capas** (`presentation → domain → data/repositories → data/datasources`), donde ninguna pantalla invoca red ni SQLite directamente.

```mermaid
flowchart TD
    UI["mobile-ui (S01-S06, go_router, tokens)"] --> DOM["app-domain (casos de uso, reglas locales)"]
    DOM --> REPO["offline-repository (coordinador local/remoto)"]
    REPO --> SQL["local-store (sqflite: stampgo_local.db)"]
    REPO --> SEC["secure-session-store (Android Keystore)"]
    REPO --> API["remote-api (dio 4s/8s + ConnectivityProbe)"]
    API -->|"HTTP/JSON /api/v1/*"| FAST["stampgo-api (FastAPI + Pydantic v2)"]
    FAST -->|"DNS interno stampgo-db:5432"| DB["stampgo-db (PostgreSQL 16)"]
```

### Pantallas de la aplicación (`S01`–`S06`)

| Pantalla | Función principal |
| :--- | :--- |
| **`S01`** | Acceso y registro con validación en línea, bloqueo offline (`RF-015`) y restauración en arranque frío (`P04`) |
| **`S02`** | Explorar y Mis Eventos desde caché local offline con banner de estado y sello `lastSyncedAt` |
| **`S03`** | Crear evento, ajustar fecha de corte (`±24 h`) y descargar padrón cerrado post-corte en transacción atómica |
| **`S04`** | Detalle de evento, desglose en centavos `+8%`, perfiles de tarjeta de prueba y bloqueo offline |
| **`S05`** | Mis Tickets y visor QR `qr_flutter` 100% offline sobre `surface-qr-safe` |
| **`S06`** | Escáner `mobile_scanner` offline (`ISSUED → USED`), rechazo de duplicado/inválido (`D01`) y cola `PENDING_SYNC` |

### Estructura del repositorio

```text
Stamp-Go/
├── backend/                 # API FastAPI, modelos SQLAlchemy 2.0, Alembic y pytest
├── mobile/                  # App Flutter 3 en 4 capas, sqflite, Keystore y flutter test
├── docs/
│   ├── ADR/                 # Decisiones arquitectónicas (ADR-001 a ADR-004)
│   ├── SAD/                 # Arquitectura física (01 a 05)
│   ├── SRS/                 # Requisitos funcionales (B1-B4), RNF, pruebas y rúbrica
│   ├── evidencias/          # Bitácoras, capturas y logs sanitizados (P01-P10, D01-D03)
│   ├── planificacion/       # Matriz RACI, trazabilidad y catálogo de issues
│   └── prototipo/           # Prototipo interactivo HTML
├── scripts/                 # Compilación reproducible de stampgo.apk (build-apk.sh)
├── docker-compose.yml       # stampgo-db, stampgo-api y perfil build flutter-apk-builder
├── .env.example             # Plantilla de variables sin secretos
└── README.md
```

---

## 8. Mecanismos de persistencia local y sesión segura

- **Base local SQLite ACID (`stampgo_local.db` vía `sqflite`):**
  - `cached_events`: catálogo y eventos propios cacheados para consulta offline (`S02`, `S04`).
  - `my_tickets`: tickets confirmados del usuario autenticado (`S05`).
  - `closed_roster_entries`: padrón cerrado descargado tras el corte, con índice único **`idx_roster_event_qr`** para validación instantánea en puerta (`S06`).
  - `checkin_sync_queue`: cola persistente de ingresos (`PENDING_SYNC` → `SYNCED`) con `operation_id` UUID.
  - `sync_metadata`: sello real de última sincronización (`lastSyncedAt`).
- **Almacén seguro de sesión (`flutter_secure_storage` / Android Keystore):** guarda exclusivamente el token JWT, identidad del usuario y expiración, separado de SQLite.
- **Purga segura en `logout` (`D03`):** advierte el conteo exacto de registros `PENDING_SYNC` pendientes y elimina la sesión del Keystore junto con todos los datos privados locales para garantizar aislamiento multiusuario.

---

## 9. Estrategia de funcionamiento Offline First

| Nivel / Operación | Comportamiento Offline First |
| :--- | :--- |
| **Nivel 1 · Sesión y consulta** | Arranque en frío con sesión vigente (`P04`), navegación de eventos cacheados (`S02`/`S04`) y visor QR del asistente (`S05`) 100% locales. |
| **Nivel 2 · Degradación controlada (`RF-015`)** | Login/registro inicial, creación/edición de eventos, descarga inicial de padrón y compra/emisión de tickets se bloquean explícitamente sin red o sin servidor; nunca se simulan éxitos ni QR falsos (`P06`). |
| **Nivel 3 · Check-in QR y sync idempotente** | Con el padrón descargado, `S06` valida estructura `v:1`, evento y token en local (`ISSUED → USED`), rechaza duplicados preservando la hora del primer ingreso (`D01`) y encola `PENDING_SYNC`. Al reconectar, `POST /api/v1/events/{id}/checkins/sync` reconcilia por `operation_id` sin duplicar mutaciones (`P07`). |

---

## 10. Manejo de errores, timeouts, diferenciación red vs. servidor y recuperación

- **Sonda dual (`ConnectivityProbe`):** combina `connectivity_plus` con una sonda a `GET /api/v1/health` para distinguir tres estados mutuamente excluyentes:
  - `ONLINE` (banner «En línea»).
  - `OFFLINE_NO_NETWORK` (banner «Sin conexión — Modo local», escenario `P03`).
  - `REMOTE_UNAVAILABLE` (banner «Servidor no disponible», escenario `P09`).
- **Timeouts finitos (`RNF06`):** `4 s` para sonda de conectividad y `8 s` para transacciones remotas, evitando bloqueos de UI.
- **Errores normalizados (`HTTP 422`):** sobre único `{ code: "VALIDATION_ERROR", errors: {...} }` mapeado campo a campo en formularios sin perder lo digitado.
- **Recuperación transparente (`P10`):** al volver `stampgo-api` o la red, la app recupera conectividad y sincroniza pendientes sin reinstalar ni reloguear.
- **Logs sanitizados (`RNF10`):** prohibido registrar contraseñas, tokens JWT, `qr_token` completos, PAN o CVV.

---

## 11. Resultados documentados de las pruebas realizadas (`P01`–`P10` y `D01`–`D03`)

Todas las pruebas fueron ejecutadas sobre `stampgo.apk` instalada en un dispositivo Android físico (**Samsung Galaxy A11 SM-A115M, Android 12**) contra `stampgo-api` + PostgreSQL 16 en Docker Compose. Índice completo: [`docs/evidencias/README.md`](docs/evidencias/README.md).

| Prueba | Escenario | Evidencia | Resultado |
| :--- | :--- | :--- | :--- |
| **`P01`** | Instalación autónoma de `stampgo.apk` | [`P01.md`](docs/evidencias/P01.md) | Aprobada |
| **`P02`** | Autenticación y consumo remoto real | [`P02.md`](docs/evidencias/P02.md) | Aprobada |
| **`P03`** | Detección de modo avión (`OFFLINE_NO_NETWORK`) | [`P03.md`](docs/evidencias/P03.md) | Aprobada |
| **`P04`** | Cierre total y arranque en frío offline | [`P04.md`](docs/evidencias/P04.md) | Aprobada |
| **`P05`** | Navegación y operación offline (`S02`–`S06`) | [`P05.md`](docs/evidencias/P05.md) | Aprobada |
| **`P06`** | Degradación controlada en escritura remota | [`P06.md`](docs/evidencias/P06.md) | Aprobada |
| **`P07`** | Restablecimiento de red y sync idempotente | [`P07.md`](docs/evidencias/P07.md) | Aprobada |
| **`P08`** | Cambio en servidor reflejado al refrescar | [`P08.md`](docs/evidencias/P08.md) | Aprobada |
| **`P09`** | Caída del backend con Internet activo (`REMOTE_UNAVAILABLE`) | [`P09.md`](docs/evidencias/P09.md) | Aprobada |
| **`P10`** | Recuperación del backend sin reinstalar | [`P10.md`](docs/evidencias/P10.md) | Aprobada |
| **`D01`** | Rechazo de QR duplicado e inválido en puerta | [`D01.md`](docs/evidencias/D01.md) | Aprobada |
| **`D02`** | Comisión exacta del `8%` y rechazo de tarjeta de prueba | [`D02.md`](docs/evidencias/D02.md) | Aprobada |
| **`D03`** | Cierre de sesión con purga y aislamiento multiusuario | [`D03.md`](docs/evidencias/D03.md) | Aprobada |

Suites automatizadas verificadas en el repositorio: **70 tests `pytest`** en backend y **106 tests `flutter test`** en móvil.

---

## 12. Limitaciones conocidas y funcionalidades adicionales

### Limitaciones conocidas (v1.0)
- **Único punto autorizado de check-in en puerta:** el padrón cerrado se opera offline desde un único dispositivo autorizado para evitar conflictos distribuidos sin red en v1.0.
- **Pasarela simbólica:** los pagos usan perfiles deterministas de tarjeta de prueba sin procesamiento financiero real (`RN-17`).
- **Firma de la release:** el APK publicado en GitHub Releases (`v1.0.0`) va firmado con una keystore **local generada fuera del repositorio** (referenciada por `android/key.properties`, gitignorado — ninguna clave entra a git, `RNF07`); sin ese archivo, el build de release usa la firma de depuración del template para desarrollo local. Quien mantenga la app debe custodiar esa keystore: sin ella no se puede publicar una actualización con la misma firma.

### Funcionalidades adicionales implementadas
- **Escritura offline en puerta con cola persistente e idempotencia (`STG-07`, `STG-15`):** `operation_id` único y transición monotónica `ISSUED → USED` preservando `checked_in_at` original.
- **Detección de QR duplicado con hora exacta del primer ingreso (`D01`).**
- **Builder efímero Docker (`flutter-apk-builder`)** para compilar `stampgo.apk` sin Android Studio local.
- **Prototipo interactivo HTML** en [`docs/prototipo/index.html`](docs/prototipo/index.html).

---

## 13. Enlace público directo de descarga de la APK

- **GitHub Releases (`v1.0.0`):** <https://github.com/carlosfernandev/Stamp-Go/releases/tag/v1.0.0>
- **Descarga directa (`stampgo.apk`):** <https://github.com/carlosfernandev/Stamp-Go/releases/download/v1.0.0/stampgo.apk>

> Binario verificado en público sin sesión iniciada (descarga directa 302 → asset, SHA-256 coincidente con el `dist/stampgo.apk` de la compilación local). La URL del backend embebida en esta APK de release es la LAN de la sesión de evidencias; cualquier otro entorno debe recompilar con su `API_BASE_URL` vía `scripts/build-apk.sh` (punto 5).

---

## 14. Enlace público al video de demostración y defensa técnica

- **Video de demostración y defensa (5–8 min, 3 voces):** *Pendiente de publicación al cerrar `STG-20`.*

# 01. Visión Arquitectónica y Vistas C4

> **Referencias:** [INDICACIONES-RETO](../../INDICACIONES-RETO/parte2.md) · [SRS/02-arquitectura-y-componentes.md](../SRS/02-arquitectura-y-componentes.md) · [SRS/04-requisitos-no-funcionales-y-despliegue.md](../SRS/04-requisitos-no-funcionales-y-despliegue.md) · [ADR/README.md](../ADR/README.md)

---

## 1.1 Drivers arquitectónicos y atributos de calidad

La arquitectura física de **StampGo** materializa cada atributo de calidad exigido por la rúbrica (`100%`) y el SRS (`RNF01`–`RNF11`):

| Driver / Atributo | Requisitos SRS | Mecanismo arquitectónico adoptado |
| :--- | :--- | :--- |
| **Ejecución móvil autónoma** | `RF01`, `RNF09`, `RNF11`, `P01` | Compilación AOT en **Flutter (`Ruta A`)** hacia un binario nativo `stampgo.apk` con todos sus recursos gráficos, tipografías y rutas empaquetados ([ADR-001](../ADR/ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md)). |
| **Supervivencia y lectura Offline First** | `RF05`–`RF07`, `RNF01`, `P04`, `P05` | Persistencia relacional en disco con **SQLite (`sqflite`)** + renderizado local del código QR (`qr_flutter`) + restauración de sesión desde **Android Keystore** sin llamadas de red ([ADR-002](../ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md)). |
| **Escritura offline e integridad en puerta** | `RF-008`, `RF-013`, `RF-016`, `RNF08`, `D01` | Único punto de check-in (cuenta creadora con padrón post-corte descargado), transacción local `ISSUED → USED` + `checkin_sync_queue` (`PENDING_SYNC`) y endpoint idempotente en FastAPI ([ADR-002](../ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md)). |
| **Diferenciación de fallos y degradación controlada** | `RF08`, `RF11`, `RNF02`, `RNF06`, `P03`, `P06`, `P09` | Sonda dual (`connectivity_plus` + `GET /api/v1/health` con timeout `3 s`) y timeouts finitos en `dio` (`4 s` conexión / `8 s` lectura) que bloquean éxitos falsos en pagos y escrituras remotas. |
| **Mantenibilidad en 4 capas** | `RNF04` | Separación estricta `presentation` → `domain` → `data/repositories` → `data/datasources` en Flutter y arquitectura modular `routers` → `schemas` → `services` → `repositories` en FastAPI. |
| **Seguridad y precisión monetaria** | `RF03`, `RF12`, `RF-011`, `RNF03`, `RNF07`, `D02`, `D03` | Tokens JWT en Keystore con purga multiusuario en `logout`; `qr_token` CSPRNG de 256 bits (`secrets.token_urlsafe(32)`); montos y comisión del `8%` en centavos enteros sin `float` ([ADR-004](../ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md)). |
| **Despliegue reproducible de backend** | `RF04`, `RNF10`, `P08`–`P10` | Contenedores `stampgo-api` (**FastAPI**) y `stampgo-db` (**PostgreSQL 16**) en `docker-compose.yml` con logs estructurados sanitizados ([ADR-003](../ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md)). |

---

## 1.2 Vista de Contexto (C4 · Nivel 1)

Un mismo usuario registrado puede actuar como **Organizador** en los eventos que crea y como **Asistente** en eventos de terceros, operando todo el flujo desde la aplicación móvil instalada en su teléfono Android.

```mermaid
flowchart TD
    Organizer["Organizador (Cuenta Creadora)\nCrea eventos, ajusta corte ±24h,\ndescarga padrón y escanea QR offline"]
    Attendee["Asistente\nExplora eventos, simula pago +8%\ny presenta su código QR offline"]
    Evaluator["Evaluador / Desarrollador\nInstala APK, ejecuta P01-P10\ny controla contenedores Docker"]

    StampGo["Sistema StampGo\nAPK Móvil Offline First (Flutter)\n+ API Backend (FastAPI / PostgreSQL)"]

    Organizer -->|"Gestiona eventos, descarga lista cerrada y sincroniza check-ins"| StampGo
    Attendee -->|"Adquiere entradas gratuitas/pagadas y muestra QR en puerta"| StampGo
    Evaluator -->|"Audita supervivencia offline, caída de backend (P09) y BD"| StampGo
```

---

## 1.3 Vista de Contenedores (C4 · Nivel 2)

El diagrama explicita la frontera física fundamental del reto: el cliente **Flutter** vive instalado como **APK nativa en el dispositivo Android** con almacenamiento propio en disco, mientras que **FastAPI** y **PostgreSQL** se ejecutan contenedorizados en **Docker Compose**.

```mermaid
flowchart TD
    subgraph AndroidPhone["Dispositivo Físico Android (Ejecución Nativa Autónoma)"]
        MobileAPK["stampgo.apk · Flutter 3 (Dart 3)\nPantallas S01-S06 · Render QR · Cámara QR\nSonda Dual de Conectividad"]
        LocalSQLite["local-store · SQLite (sqflite)\nEventos cacheados, Mis Tickets QR,\nPadrón cerrado y Cola PENDING_SYNC"]
        Keystore["secure-session-store · Android Keystore\nflutter_secure_storage (JWT y sesión)"]

        MobileAPK -->|"Transacciones ACID en disco"| LocalSQLite
        MobileAPK -->|"Lectura / purga cifrada"| Keystore
    end

    subgraph DockerHost["Servidor / Host · Docker Compose (Red interna stampgo-net)"]
        FastAPI["stampgo-api · Python 3.12 / FastAPI\nUvicorn · Pydantic v2 · SQLAlchemy 2.0\nPuerto 8000 (HTTPS en despliegue público)"]
        Postgres["stampgo-db · PostgreSQL 16 Alpine\nUsuarios, Eventos, Pagos Simulados 8%,\nTickets QR y Check-ins consolidados\nPuerto interno 5432"]

        FastAPI -->|"SQL transaccional (DNS stampgo-db:5432)"| Postgres
    end

    subgraph OptionalBuilder["Toolchain Reproducible Opcional (--profile build)"]
        ApkBuilder["flutter-apk-builder · Contenedor Efímero\nFlutter SDK + JDK 17 + Android SDK"]
    end

    MobileAPK <-->|"HTTPS / HTTP JSON (/api/v1/*)\nTimeouts finitos: 4s connect / 8s receive"| FastAPI
    ApkBuilder -.->|"Compila y exporta binario stampgo.apk\n(no interviene en tiempo de ejecución)"| MobileAPK
```

---

## 1.4 Vista de Componentes (C4 · Nivel 3)

### 1.4.1 Componentes internos del cliente móvil Flutter (`mobile/lib/`)

```mermaid
flowchart LR
    subgraph UI["1. Capa de Presentación (mobile-ui)"]
        Screens["Pantallas S01-S06\nAuth · Eventos · Admin/Corte\nCheckout 8% · Mis QR · Escáner"]
        Widgets["Design Tokens + Banners\nConnectivityBanner · LastSyncChip\nQrSafeCanvas · ScanVerdictCard"]
        Router["go_router\nGuardias de sesión y rol creador"]
    end

    subgraph Domain["2. Lógica de Aplicación (app-domain)"]
        UseCases["Casos de Uso\nLogin/Restore · CreateEvent · Purchase8Pct\nDownloadRoster · ValidateQrOffline · SyncBatch"]
        Rules["Reglas Puras\nFeeCalculatorCents · CutoffWindowRule\nQrPayloadParser"]
    end

    subgraph Repo["3. Coordinador Offline First (offline-repository)"]
        Repos["Repositorios\nAuthRepository · EventRepository\nTicketRepository · CheckinRepository"]
        Probe["ConnectivityProbe\nONLINE | OFFLINE_NO_NETWORK | REMOTE_UNAVAILABLE"]
    end

    subgraph Sources["4. Fuentes de Datos (datasources)"]
        SqfliteDS["SqfliteLocalDataSource\nTablas SQLite + migraciones"]
        SecureDS["SecureSessionDataSource\nflutter_secure_storage"]
        DioDS["DioRemoteDataSource\nCliente HTTP /api/v1 + interceptores"]
    end

    Screens --> UseCases
    Widgets --> Probe
    Router --> UseCases
    UseCases --> Rules
    UseCases --> Repos
    Repos --> Probe
    Repos --> SqfliteDS
    Repos --> SecureDS
    Repos --> DioDS
```

### 1.4.2 Componentes internos del servicio backend FastAPI (`backend/app/`)

```mermaid
flowchart LR
    subgraph ApiLayer["Borde HTTP / Contratos"]
        Routers["APIRouters (/api/v1)\nauth · events · tickets · checkins · health"]
        Schemas["Esquemas Pydantic v2\nValidación estricta + Handler HTTP 422"]
        Deps["Dependencias de Seguridad\nBearer JWT + Verificador de Creador"]
    end

    subgraph CoreServices["Servicios de Dominio"]
        AuthSvc["AuthService\nbcrypt + emisión JWT"]
        EventSvc["EventCutoffService\nRegla ±24h y transición CUTOFF_CLOSED"]
        PaySvc["SimulatedPaymentEngine\nCálculo entero +8% y perfiles de tarjeta"]
        TicketSvc["TicketIssuanceService\nBloqueo de cupo + qr_token 256-bit"]
        SyncSvc["CheckinSyncService\nReconciliación idempotente por lote"]
    end

    subgraph DataLayer["Persistencia"]
        Repositories["Repositorios SQLAlchemy 2.0\nTransacciones ACID + SELECT FOR UPDATE"]
        Alembic["Migraciones Alembic\nEsquema versionado PostgreSQL 16"]
    end

    Routers --> Schemas
    Routers --> Deps
    Routers --> AuthSvc
    Routers --> EventSvc
    Routers --> PaySvc
    PaySvc --> TicketSvc
    Routers --> TicketSvc
    Routers --> SyncSvc
    AuthSvc --> Repositories
    EventSvc --> Repositories
    TicketSvc --> Repositories
    SyncSvc --> Repositories
```

---

## 1.5 Matriz consolidada de responsabilidades y organización de carpetas

| Módulo | Ruta en repositorio | Responsabilidad exclusiva | Prohibiciones arquitectónicas (`RNF04`, `RNF07`) |
| :--- | :--- | :--- | :--- |
| **UI Flutter** | `mobile/lib/features/*/presentation/` y `mobile/lib/shared/ui/` | Renderizado de `S01`–`S06`, lectura de cámara, lienzo QR de alto contraste y feedback táctil. | Prohibido importar `dio` o `sqflite`, usar colores hexadecimales fuera de tokens o superar 200 líneas por widget. |
| **Dominio Flutter** | `mobile/lib/features/*/domain/` | Entidades, contratos de repositorio, aritmética en centavos (`+8%`) y validación estructural del payload QR. | Prohibido acoplar dependencias de Flutter UI o clientes de red. |
| **Datos Flutter** | `mobile/lib/features/*/data/` y `mobile/lib/core/storage/` | Coordinación local/remota, transacciones SQLite, Keystore y sonda `ConnectivityProbe`. | Prohibido confirmar escrituras de servidor (`RF-015`) sin respuesta `2xx` real de `stampgo-api`. |
| **API FastAPI** | `backend/app/` (`api/`, `schemas/`, `services/`, `models/`, `db/`) | Autoridad de usuarios, eventos, fechas de corte, pagos simulados, emisión de `qr_token` y consolidación idempotente de check-ins. | Prohibido almacenar PAN/CVV completos, usar `float` para dinero o aceptar cambios de corte fuera de `±24 h`. |

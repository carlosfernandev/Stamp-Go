# 04. Despliegue, Compilación APK, Seguridad y Observabilidad

> **Referencias:** [INDICACIONES-RETO/parte2.md](../../INDICACIONES-RETO/parte2.md) · [INDICACIONES-RETO/parte4.md](../../INDICACIONES-RETO/parte4.md) · [SRS/04-requisitos-no-funcionales-y-despliegue.md](../SRS/04-requisitos-no-funcionales-y-despliegue.md) · [ADR-001](../ADR/ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md) · [ADR-003](../ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md)

---

## 4.1 Vista de despliegue (`docker-compose.yml`) y empaquetado de la APK

```mermaid
flowchart TB
    subgraph DevOrCI["Entorno de Compilación (Local o Docker --profile build)"]
        FlutterSrc["Código fuente mobile/ (Flutter 3 · Dart 3)"]
        Builder["flutter-apk-builder (Opcional · Efímero)\nFlutter SDK + JDK 17 + Android SDK"]
        ReleaseAPK["Artefacto: stampgo.apk\nPublicado en GitHub Releases v1.0.0"]

        FlutterSrc -->|"flutter build apk --release"| ReleaseAPK
        FlutterSrc -.->|"Alternativa sin SDK local"| Builder
        Builder -.->|"Exporta binario"| ReleaseAPK
    end

    subgraph PhysicalAndroid["Dispositivo Android Real (P01-P10)"]
        InstalledApp["StampGo instalada nativamente\nSQLite (stampgo_local.db) + Keystore"]
    end

    subgraph ServerCompose["Host Backend · docker-compose.yml (Red stampgo-net)"]
        ApiContainer["stampgo-api · python:3.12-slim\nFastAPI + Uvicorn (:8000)\nAlembic upgrade head al iniciar"]
        DbContainer["stampgo-db · postgres:16-alpine\nVolumen pgdata (:5432 interno)\nHealthcheck pg_isready"]

        ApiContainer -->|"DNS interno stampgo-db:5432"| DbContainer
    end

    ReleaseAPK -->|"Instalación autónoma (P01)"| InstalledApp
    InstalledApp <-->|"HTTPS (público) / HTTP LAN (pruebas locales)\n--dart-define=API_BASE_URL"| ApiContainer
```

### Catálogo de contenedores en `docker-compose.yml`

| Servicio Compose | Imagen / Build | Perfil | Puertos | Dependencias y Healthcheck |
| :--- | :--- | :--- | :--- | :--- |
| **`stampgo-db`** | `postgres:16-alpine` | Por defecto | `5432` interno (`${POSTGRES_PORT:-5432}:5432` opcional) | `pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB}` cada `5 s`. |
| **`stampgo-api`** | `./backend/Dockerfile` (`python:3.12-slim`) | Por defecto | `${API_PORT:-8000}:8000` | `depends_on: stampgo-db (service_healthy)`; ejecuta `alembic upgrade head` y levanta `uvicorn`; healthcheck `GET /api/v1/health`. |
| **`flutter-apk-builder`** | `./mobile/Dockerfile.builder` | `build` (opcional) | Ninguno (proceso batch) | Monta `./mobile` y exporta `build/app/outputs/flutter-apk/app-release.apk` → `dist/stampgo.apk`, finalizando al terminar. |

---

## 4.2 Estructura de variables de entorno (`.env.example` y `--dart-define`)

Ningún secreto real, contraseña de producción ni archivo `.keystore` se versiona en Git (`RNF07`). El repositorio incluye exclusivamente la plantilla `.env.example`:

```dotenv
# --- PostgreSQL 16 (stampgo-db) ---
POSTGRES_USER=stampgo_user
POSTGRES_PASSWORD=change_me_local_only
POSTGRES_DB=stampgo_db
POSTGRES_PORT=5432

# --- Backend FastAPI (stampgo-api) ---
API_PORT=8000
DATABASE_URL=postgresql+psycopg://stampgo_user:change_me_local_only@stampgo-db:5432/stampgo_db
JWT_SECRET_KEY=replace_with_32_byte_random_hex_in_local_env
JWT_ALGORITHM=HS256
JWT_ACCESS_TOKEN_EXPIRE_HOURS=72
LOG_LEVEL=INFO
CORS_ALLOWED_ORIGINS=*

# --- Configuración de compilación Flutter (APK) ---
# En despliegue público usar obligatoriamente HTTPS (ej. https://stampgo-api.ejemplo.org)
API_BASE_URL=https://stampgo-api.ejemplo.org
```

- **Inyección en compilación de la APK (cero IPs quemadas):**
  ```bash
  flutter build apk --release --dart-define=API_BASE_URL=https://stampgo-api.ejemplo.org
  ```
- **Distribución inalámbrica en pruebas locales (sin USB):** una vez compilada `dist/stampgo.apk`, ejecutar `./scripts/serve-apk.sh` para exponerla temporalmente por HTTP en la red Wi-Fi local y mostrar la URL lista para copiar en el navegador del dispositivo Android.

---

## 4.3 Seguridad de credenciales, transporte y códigos QR (`RNF07`, `RF12`)

1. **Contraseñas y sesiones (`RF-003`, `RF-004`):** `stampgo-api` almacena únicamente hashes `bcrypt` con sal aleatoria. El JWT emitido incluye `sub` (`userId`), `email` y `exp` (por ejemplo, `72 horas` para cubrir la ventana completa de un evento offline). Durante el arranque en frío sin conexión (`P04`), Flutter valida localmente que `exp > DateTime.now().toUtc()` leyendo `flutter_secure_storage`.
2. **Aislamiento en cierre de sesión (`RF-005`, `D03`):** al cerrar sesión, el cliente borra todas las entradas de `flutter_secure_storage` y ejecuta en una transacción SQLite `DELETE FROM my_tickets; DELETE FROM closed_roster_entries; DELETE FROM checkin_sync_queue; DELETE FROM sync_metadata;`, impidiendo que otro usuario del teléfono acceda a entradas o padrones previos.
3. **Transporte seguro:** cuando `stampgo-api` se expone en una URL pública para evaluación de la `APK` distribuida en GitHub Releases, se sirve detrás de terminación TLS (`HTTPS`), rechazando tráfico en texto claro fuera de entornos locales de depuración.
4. **Inviabilidad de falsificación QR y protección de pagos:** `qr_token` posee `256 bits` de entropía CSPRNG generada en servidor, y el motor simbólico de pagos rechaza con `422` cualquier número que no coincida con los cuatro perfiles de prueba documentados en [03-datos-y-contratos.md](./03-datos-y-contratos.md#34-perfiles-deterministas-de-tarjetas-de-prueba-rn-17-d02).

---

## 4.4 Observabilidad estructurada y sanitización (`RNF10`)

Tanto `stampgo-api` como el cliente Flutter emiten eventos estructurados correlacionables mediante cabecera `X-Request-ID` (UUID v4 generado por petición HTTP) sin exponer datos sensibles:

```json
{
  "timestamp": "2026-12-20T21:14:03Z",
  "level": "INFO",
  "source": "mobile.checkin_repository",
  "event": "QR_CHECKIN_LOCAL",
  "eventId": "19f3e2a1-7b20-4c9a-90b5-8f31a2c44d10",
  "ticketId": "52c81c74-9c1a-4b4e-8f12-2d93d7a114ef",
  "verdict": "VALID",
  "connectivityState": "OFFLINE_NO_NETWORK",
  "pendingSyncCount": 4
}
```

- **Campos redactados / prohibidos en logs (`RNF10`):** `password`, `Authorization` / `access_token`, `qrToken` completo (solo se permite `ticketId` o `shortCode` en logs), `testCardNumber` completo y `testCvv`.

---

## 4.5 Estrategia operativa para demostrar `P01`–`P10` en vivo

- **`P01`–`P02`:** instalar `stampgo.apk` en el dispositivo Android y operar contra `docker compose up -d` (o instancia HTTPS pública).
- **`P03`–`P07` y `D01`:** activar modo avión en Android, cerrar completamente la app, reabrirla, mostrar el QR en `S05`, escanearlo dos veces en `S06` (verificando aprobación + rechazo de duplicado) y desactivar modo avión comprobando `checkin_sync_ops` en PostgreSQL.
- **`P09`–`P10`:** con Wi-Fi activo en el teléfono, ejecutar `docker compose stop stampgo-api`, verificar transición a `REMOTE_UNAVAILABLE` y supervivencia de vistas locales sin bloqueos, y finalmente ejecutar `docker compose start stampgo-api` comprobando recuperación inmediata sin reinstalar la `APK`.

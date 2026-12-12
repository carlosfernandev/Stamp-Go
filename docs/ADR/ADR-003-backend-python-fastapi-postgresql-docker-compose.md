# ADR-003 · Backend en Python (FastAPI) + PostgreSQL en Docker Compose y builder APK opcional

- **Estado:** Aceptada
- **Fecha:** 2026-12-12
- **Alcance:** Núcleo obligatorio (`stampgo-api` + `stampgo-db`) + Ampliación operativa opcional (`flutter-apk-builder`)
- **Requisitos / Pruebas relacionadas:** `RF01`, `RF03`, `RF04`, `RF-001`, `RF-003`, `RF-006`–`RF-011`, `RF-016`, `RNF02`, `RNF03`, `RNF07`, `RNF10`, `RNF11`, `P01`, `P02`, `P07`–`P10`

---

## 1. Contexto

El cliente móvil Flutter requiere integrarse con un servicio remoto real mediante contratos HTTP/JSON bien definidos (`RF04`, `RNF03`) que gestione autenticación (`RF03`), creación de eventos y reglas de fecha de corte (`±24 h`), evaluación transaccional de pagos simulados con comisión del `8%`, emisión de tickets QR, entrega del padrón cerrado e ingesta idempotente de check-ins. Asimismo, el equipo requiere un entorno reproducible mediante contenedores para levantar el servidor y ejecutar de manera controlada las pruebas de caída y recuperación del backend (`P09` y `P10`), manteniendo claro el límite de que la aplicación móvil debe ejecutarse como `APK` nativa instalada en Android y nunca como contenedor web dentro de un `WebView` (`INDICACIONES-RETO §07`).

## 2. Decisión

1. **API de Negocio (`backend/` → contenedor `stampgo-api`):** se implementa en **Python 3.12 + FastAPI** (servidor ASGI `uvicorn`), utilizando **Pydantic v2** para validación declarativa de contratos (`HTTP 422` estructurado por campo), **SQLAlchemy 2.0 + Alembic** para acceso a datos y migraciones versionadas, y autenticación mediante contraseñas hasheadas con **bcrypt** y tokens **JWT (`HS256`)**.
2. **Persistencia Remota (contenedor `stampgo-db`):** se utiliza **PostgreSQL 16 (`postgres:16-alpine`)** con volumen persistente, restricciones de integridad (`UNIQUE (event_id, attendee_id)` en tickets, `UNIQUE (qr_token)`, `CHECK` sobre precios en centavos y cupos) y bloqueo transaccional (`SELECT ... FOR UPDATE`) al descontar cupos de un evento.
3. **Orquestación de Servicios (`docker-compose.yml`):** orquesta `stampgo-db` (con `healthcheck` `pg_isready`) y `stampgo-api` en una red interna (`stampgo-net`) resolviendo el motor de base de datos por nombre DNS de servicio (`stampgo-db:5432`) sin IPs fijas y cargando configuración desde variables de entorno documentadas en `.env.example`.
4. **Frontera explícita de contenedorización móvil (`flutter-apk-builder` opcional):** la app móvil **no** corre como contenedor en tiempo de ejecución; se instala como `stampgo.apk` nativa en el teléfono Android (`RF01`, `RNF11`). Opcionalmente, `docker-compose.yml` incluye bajo `--profile build` un contenedor efímero (`flutter-apk-builder` con Flutter SDK + OpenJDK 17 + Android SDK) cuya única función es compilar `mobile/` y depositar el binario `stampgo.apk` en el host para quienes no tengan Android Studio instalado localmente.

## 3. Alternativas evaluadas

| Alternativa | Ventajas | Desventajas | Motivo de descarte / elección |
| :--- | :--- | :--- | :--- |
| **Python 3.12 (FastAPI) + PostgreSQL 16 en Docker Compose** | Contratos OpenAPI 3.1 autogenerados; validación `422` nativa alineada con la skill `data-validation`; transacciones ACID reales en PostgreSQL; simulación determinista de `P09`/`P10` con `docker compose stop/start stampgo-api`. | Requiere exponer el puerto HTTP en LAN o túnel HTTPS/despliegue cloud para que el teléfono físico lo alcance. | **Elegida.** Dominio previo del equipo, alta velocidad de desarrollo con tipado estricto y control total de fallos distribuidos. |
| **BaaS externo cerrado (Firebase / Supabase sin API propia)** | Menos código de infraestructura inicial. | Dificulta simular `P09` y `P10` (apagar el backend propio manteniendo Internet activo en el celular, exigido en `INDICACIONES-RETO §08`) y acopla reglas de corte/pago simulado al cliente. | Descartada porque `P09` exige control directo sobre la disponibilidad del backend. |
| **FastAPI con SQLite embebido en el servidor** | Un solo contenedor. | Bloqueos de escritura concurrente al emitir tickets simultáneos y menor fidelidad transaccional frente a un RDBMS de servidor. | Descartada a favor de PostgreSQL 16 en Docker Compose. |

## 4. Consecuencias y compromisos

- **(+) Positivas:** contratos REST autoverificables en `/docs` (OpenAPI), integridad ACID en emisión de cupos y pagos simulados, y reproducción exacta de `P08`, `P09` y `P10` en un solo comando durante el video de defensa.
- **(-) Compromisos / Riesgos:** cuando el backend corre en Docker local durante pruebas con un teléfono Android físico, el teléfono necesita alcanzar el host (misma red Wi-Fi LAN o despliegue público HTTPS) sin quemar direcciones IP fijas en el código fuente.
- **Mitigación:** la URL base del servidor se inyecta en Flutter mediante `--dart-define=API_BASE_URL=...` (y opción de configuración de entorno documentada), usando `HTTPS` obligatorio en el endpoint público de entrega (`RNF07`).

## 5. Verificación y evidencia

- **`P02` y `P08`:** peticiones reales desde la `APK` hacia `stampgo-api` verificando registros creados y modificados en `stampgo-db` (`psql`).
- **`P09` y `P10`:** ejecutar `docker compose stop stampgo-api` manteniendo el teléfono con Internet activo (comprobando estado `REMOTE_UNAVAILABLE` en la app) y luego `docker compose start stampgo-api` verificando reconexión automática sin reinstalar la `APK`.

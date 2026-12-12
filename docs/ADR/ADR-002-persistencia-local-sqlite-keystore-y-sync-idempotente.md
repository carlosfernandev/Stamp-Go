# ADR-002 · Persistencia local en SQLite, sesión en Keystore y cola de sync idempotente

- **Estado:** Aceptada
- **Fecha:** 2026-12-12
- **Alcance:** Núcleo obligatorio + Nivel 3 Check-in Offline
- **Requisitos / Pruebas relacionadas:** `RF03`, `RF05`–`RF12`, `RF-003`–`RF-005`, `RF-008`, `RF-009`, `RF-012`–`RF-016`, `RNF01`, `RNF02`, `RNF07`, `RNF08`, `P03`–`P07`, `P09`, `P10`, `D01`, `D03`

---

## 1. Contexto

StampGo debe conservar datos tras cerrar completamente la aplicación o reiniciar el teléfono (`RF05`, `P04`), proteger tokens de sesión e invalidarlos con aislamiento multiusuario al cerrar sesión (`RF03`, `RF12`, `RNF07`, `D03`), distinguir ausencia de red del dispositivo frente a caída del servidor (`RF08`, `P03` vs. `P09`) y ejecutar el check-in QR en puerta sin conexión evitando ingresos duplicados y pérdidas de datos durante fallos de sincronización (`RNF08`, `D01`).

## 2. Decisión

Se divide el almacenamiento local del cliente Flutter en dos motores especializados en disco y se establece una estrategia de sonda dual y cola persistente idempotente:

1. **Almacén Seguro de Sesión (`flutter_secure_storage` → Android Keystore):** guarda exclusivamente el JWT de acceso, `userId`, correo, nombre y `expiresAt` cifrados mediante claves respaldadas por el hardware/sistema Android. Al ejecutar `logout` (`RF-005`), se eliminan las claves del Keystore y se truncan en una transacción SQLite las tablas privadas del usuario (`my_tickets`, `closed_roster_entries`, `checkin_sync_queue`), previa advertencia si existen registros `PENDING_SYNC`.
2. **Base de Datos Relacional Local (`sqflite` → SQLite en disco con `WAL` y transacciones ACID):** almacena `cached_events`, `my_tickets`, `closed_roster_entries`, `checkin_sync_queue` y `sync_metadata` (`resource_key`, `last_synced_at`). Toda descarga remota reemplaza o actualiza registros dentro de `db.transaction(...)`; si ocurre un error de red o parseo, la transacción hace rollback y preserva intacta la última instantánea válida (`RNF08`).
3. **Sonda Dual de Conectividad (`connectivity-probe`):** combina `connectivity_plus` (estado de interfaces Wi-Fi/datos del sistema operativo) con peticiones acotadas a `GET /api/v1/health` (`timeout <= 4s`) o resultados reales de `dio` para publicar tres estados observables distintos: `ONLINE`, `OFFLINE_NO_NETWORK` (`P03`) y `REMOTE_UNAVAILABLE` (`P09`).
4. **Invalidación QR Atómica y Cola `PENDING_SYNC`:** en `S06`, al escanear un `qrToken` válido en estado `ISSUED`, una única transacción SQLite actualiza `closed_roster_entries.status = 'USED'` con `checked_in_at` (UTC) e inserta una fila en `checkin_sync_queue` (`operation_id` UUID v4, `sync_status = 'PENDING_SYNC'`). Al volver a `ONLINE`, el repositorio envía el lote a `POST /api/v1/events/{event_id}/checkins/sync` y marca los ítems confirmados como `SYNCED`.

## 3. Alternativas evaluadas

| Alternativa | Ventajas | Desventajas | Motivo de descarte / elección |
| :--- | :--- | :--- | :--- |
| **`sqflite` (SQLite ACID) + `flutter_secure_storage` (Keystore)** | Transacciones reales en disco; índices `O(1)` por `(event_id, qr_token)` para escaneo en puerta; separación clara entre datos relacionales y secretos cifrados en Keystore. | Requiere definir migraciones SQL versionadas en el cliente. | **Elegida.** Garantiza integridad transaccional (`RNF08`), seguridad de credenciales (`RNF07`) y supervivencia comprobable tras cierre forzado (`P04`, `D01`). |
| **`SharedPreferences` / archivos JSON planos** | Configuración inicial mínima. | Sin transacciones relacionales ni índices; riesgo alto de corrupción o pérdida parcial si la app se cierra durante un escaneo o descarga (`RNF08`); inseguro para tokens. | Descartada por incumplir garantías de integridad y escalabilidad del padrón. |
| **Almacenamiento NoSQL ligero (Hive) sin Keystore** | Lecturas rápidas en memoria/disco. | Menor expresividad para `JOIN`/filtros transaccionales entre padrón y cola de sync; guardar tokens fuera de Keystore debilita `RNF07`. | Descartada a favor del estándar relacional SQLite + Keystore nativo. |

## 4. Consecuencias y compromisos

- **(+) Positivas:** cero pérdida de ingresos registrados en modo avión aunque se agote la batería o se fuerce el cierre de la app; distinción visual exacta entre `CONFIRMED_SERVER`/`SYNCED` y `PENDING_SYNC`; aislamiento total entre cuentas en un mismo teléfono (`D03`).
- **(-) Compromisos / Riesgos:** si la conexión cae justo después de que el servidor procesó el lote de check-ins pero antes de que el móvil reciba el HTTP `200`, el cliente reenviará el mismo lote al reconectar.
- **Mitigación:** cada registro de check-in viaja con `operation_id` (UUID v4) y `ticket_id`; el backend FastAPI procesa la sincronización de forma **idempotente** (`ON CONFLICT DO NOTHING` / retorno del estado ya registrado sin error), convergiendo limpiamente sin duplicados.

## 5. Verificación y evidencia

- **`P03` vs. `P09`:** evidenciar en pantalla el cambio automático entre banner `Sin conexión a Internet` (modo avión) y `Servidor temporalmente no disponible` (Wi-Fi activo con contenedor `stampgo-api` detenido).
- **`P04`, `P05` y `D01`:** escanear un QR en modo avión (`ISSUED → USED`), cerrar completamente la app, reabrirla sin red y volver a escanear el mismo QR verificando rechazo inmediato con la hora `checked_in_at` original.
- **`P07` y `D03`:** reconectar verificando transición `PENDING_SYNC → SYNCED` en PostgreSQL y ejecutar cierre de sesión comprobando que un segundo usuario no ve registros del primero.

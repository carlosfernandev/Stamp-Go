# Invariantes Offline First y Compuertas de Supervivencia — StampGo

> Referencia de soporte para `.agents/skills/mobile-offline-architecture/SKILL.md`. Fuente normativa: `docs/SRS/02`, `docs/SRS/03`, `docs/SRS/04` y `docs/SRS/05`.

## 1. Estados de confirmación y sincronización local (`RNF08`)

Todo registro almacenado en `local-store` debe distinguir explícitamente su origen de autoridad:

| Recurso local | Estados permitidos | Regla de integridad |
| :--- | :--- | :--- |
| Catálogo de eventos | `CONFIRMED_SERVER` + `lastSyncedAt` | Una recarga remota fallida o truncada aborta la transacción y conserva intacta la instantánea previa. |
| Ticket propio del asistente | `CONFIRMED_SERVER` (`ISSUED` / `USED`) | Solo se inserta tras respuesta `2xx` del servidor (`RF-010`, `RF-011`). El QR se genera en cliente desde `qrToken` sin llamadas externas. |
| Padrón cerrado del organizador | `CONFIRMED_SERVER` + `rosterDownloadedAt` | Solo descargable por el creador cuando `now >= cutoffAt` (`CUTOFF_CLOSED`). Preserva marcas locales `USED` aún en `PENDING_SYNC`. |
| Cola de check-ins en puerta | `PENDING_SYNC` → `SYNCED` | Persiste `operationId` (UUID v4), `eventId`, `ticketId`, `qrToken` y `checkedInAt` (UTC real de puerta) en la misma transacción local que marca `USED`. |

## 2. Reglas por ruta tecnológica cuando se apruebe en `ADR`

| Ruta del reto | Persistencia local recomendada | Sesión segura | Requisito de compilación Android (`RF01`, `RNF11`) |
| :--- | :--- | :--- | :--- |
| **Ruta A · Flutter** | SQLite transaccional (`sqflite` / `drift`) | `flutter_secure_storage` (Keystore) | `flutter build apk --release` autónomo. |
| **Ruta B · React Native** | SQLite en disco (`expo-sqlite` / `op-sqlite`) | `expo-secure-store` / Keychain-Keystore | Prebuild / EAS local release `APK` sin Expo Go ni Metro. |
| **Ruta C · Capacitor / Ionic** | Plugin SQLite nativo en disco | Plugin almacenamiento seguro nativo | Activos web empaquetados dentro de la `APK` local (`android/app`). |
| **Ruta D · PWA + APK** | Almacenamiento persistente + Service Worker App Shell | Cifrado / credenciales protegidas con purga en `logout` | Empaquetado `APK` instalable funcional verificado offline en frío (`P04`). |

## 3. Lista de verificación rápida contra soluciones inválidas (`INDICACIONES-RETO §07`)

- [ ] La `APK` arranca en modo avión tras cierre forzado (`P04`) sin pantallas blancas ni spinners infinitos.
- [ ] `P03` (modo avión) y `P09` (Wi-Fi activo + backend apagado) muestran diagnósticos distintos y no cierran la app.
- [ ] En `P06`, comprar un ticket con comisión del `8%` o crear un evento sin servidor falla limpiamente sin falso positivo.
- [ ] En `D01`, escanear dos veces el mismo QR en modo avión (incluso reiniciando la app) rechaza el segundo intento mostrando el `checkedInAt` previo.

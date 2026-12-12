---
name: mobile-offline-architecture
description: "Trigger: desarrollo móvil, mobile app, offline-first, persistencia local, QR check-in, sync, APK. Build StampGo offline-first mobile architecture."
license: Apache-2.0
metadata:
  author: "carlosfernandev"
  version: "1.0"
---

## Activation Contract

Carga esta skill al diseñar, estructurar, implementar o revisar módulos de la aplicación móvil de **StampGo** (`mobile/`), gestión de sesión, persistencia local, sonda de conectividad, generación/lectura de códigos QR, cola de sincronización o compilación de la `APK` Android.

## Hard Rules

- No inicialices ni instales un framework en `mobile/` hasta que la ruta (`Flutter`, `React Native`, `Capacitor` o `PWA+APK`) esté aprobada en `docs/ADR/`.
- Mantén separación estricta en 4 capas (`RNF04`): `mobile-ui` → `app-domain` → `offline-repository` → adaptadores (`local-store`, `secure-session-store`, `remote-api`). Prohibido invocar HTTP o almacenamiento desde vistas/componentes.
- Organiza `mobile/` por funcionalidades (`features/auth`, `features/events`, `features/tickets`, `features/checkin`) más `shared/`; las features no se importan entre sí y ningún archivo visual supera 200 líneas.
- Persiste catálogo, tickets QR, padrón cerrado y cola `PENDING_SYNC` en disco no volátil mediante transacciones atómicas (`RF05`, `RNF08`); guarda credenciales solo en almacenamiento seguro del sistema operativo (`secure-session-store`) y destrúyelas junto con datos privados al ejecutar `logout` (`RF-005`).
- Diferencia explícitamente ausencia de red del dispositivo (`OFFLINE_NO_NETWORK`, `P03`) frente a backend inalcanzable/error `5xx`/timeout con Internet activo (`REMOTE_UNAVAILABLE`, `P09`), configurando timeouts finitos (`<= 4 s` sonda, `<= 8 s` transacciones, `RNF06`).
- Nunca simules éxito local en operaciones cuya autoridad es el servidor (`RF-015` / `RF11`: login/registro inicial, creación o ajuste de corte de evento, descarga inicial de padrón y compra/emisión con pago simulado del `8%`).
- Renderiza el QR del asistente (`S05`) y valida/invalida el QR en puerta (`S06`, `ISSUED → USED` + `checkedInAt` + `PENDING_SYNC`) 100% en local sin llamadas de red, garantizando compilación a `APK` Android autónoma sin IDE ni Expo Go (`RF-001`, `RNF11`).

## Decision Gates

| Situación | Acción obligatoria |
| :--- | :--- |
| Lectura de eventos (`S02`/`S04`), tickets propios (`S05`) o padrón ya descargado (`S03`/`S06`) sin servidor | Servir instantánea desde `local-store` mostrando banner de estado y sello `lastSyncedAt` (`RF-009`, `RF-012`, `RF-014`) |
| Escritura con autoridad remota (auth inicial, crear/editar evento, pago simulado `8%`, descargar padrón) sin servidor | Abortar con degradación controlada (`RF-015`) e informar causa real; cero registros confirmados ficticios |
| Escaneo QR en `S06` por el creador del evento con padrón descargado | Si `ISSUED`: transacción local a `USED` + encolar `PENDING_SYNC`; si ya `USED` o ajeno: rechazar de inmediato (`RF-013`, `D01`) |
| Reconexión o acción manual de actualizar (`P07`, `P10`) | Enviar `Checkins.SyncBatch` idempotente, marcar confirmados como `SYNCED` y refrescar caché + `lastSyncedAt` (`RF-016`) |
| Intento de `logout` con elementos en `PENDING_SYNC` | Advertir conteo exacto de ingresos no sincronizados antes de purgar datos locales (`RF-005`) |

## Execution Steps

1. Verifica el stack aprobado en `docs/ADR/` y el estado vigente en `.agents/STATE.md`.
2. Revisa los contratos e invariantes afectados en `docs/SRS/02-arquitectura-y-componentes.md`, `docs/SRS/03-requisitos-funcionales/README.md` (`B1`–`B4`) y `references/offline-invariants.md`.
3. Implementa primero el contrato y reglas en `app-domain`, luego la persistencia atómica y coordinación en `offline-repository` (`local-store` / `remote-api`), y finalmente la integración reactiva en `mobile-ui`.
4. Registra eventos estructurados sanitizados (`RNF10`: sin tokens, contraseñas ni PAN) para lecturas locales, fallos remotos, escaneos QR y lotes de sincronización.
5. Comprueba que el cambio respeta el protocolo de supervivencia `P01`–`P10` y `D01`–`D03`.

## Output Contract

Al entregar trabajo gobernado por esta skill, reporta:
- Capas y rutas modificadas (`mobile-ui`, `app-domain`, `offline-repository`, adaptadores).
- Comportamiento garantizado en los tres estados de red (`ONLINE`, `OFFLINE_NO_NETWORK`, `REMOTE_UNAVAILABLE`).
- Escenarios `P01`–`P10` / `D01`–`D03` cubiertos y verificación ejecutada.

## References

- `references/offline-invariants.md` — matriz operativa de persistencia, estados de sincronización y compuertas `P01`–`P10`.
- `../../../docs/SRS/02-arquitectura-y-componentes.md` — arquitectura lógica en 4 capas y matriz de autoridad de datos.
- `../../../docs/SRS/03-requisitos-funcionales/README.md` — índice de bloques `B1`–`B4` (`RF-001`–`RF-016`) y contratos `Checkins.SyncBatch` / payload QR.

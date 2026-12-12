# 02. Arquitectura Lógica y Componentes

> **Fuentes:** [CONTEXTO.md](../../CONTEXTO.md) · [INDICACIONES-RETO/parte2.md](../../INDICACIONES-RETO/parte2.md) · **Relacionado:** [03-requisitos-funcionales/README.md](./03-requisitos-funcionales/README.md)

Dado que la selección del stack tecnológico permanece abierta para su evaluación en `ADR` y `SAD`, este capítulo establece la **arquitectura lógica de referencia**, los límites de responsabilidad, la propiedad de los datos y las reglas de operación **Offline First** que cualquier tecnología elegida deberá respetar obligatoriamente.

---

## 2.1 Componentes lógicos del sistema

| Componente lógico | Ámbito | Responsabilidad en el dominio de StampGo |
| :--- | :--- | :--- |
| **Capa de Presentación (`mobile-ui`)** | Dispositivo móvil | Renderiza como mínimo seis pantallas conectadas por navegación (`RF02`), captura códigos QR mediante cámara para el organizador, renderiza el QR local del asistente y expone banners/indicadores de conectividad (`RF08`) y marca `lastSyncedAt` (`RF10`). |
| **Lógica de Aplicación (`app-domain`)** | Dispositivo móvil | Ejecuta casos de uso del cliente: validación de políticas de sesión en arranque offline (`RF06`), cálculo desglosado de comisión del 8%, verificación local de elegibilidad de corte, validación e invalidación atómica de tickets QR (`ISSUED → USED`) y bloqueo preventivo de acciones que requieren servidor (`RF11`). |
| **Repositorio / Coordinador de Datos (`offline-repository`)** | Dispositivo móvil | Abstrae y coordina las fuentes locales y remotas (`RNF04`). Implementa lectura desde almacenamiento local ante desconexión o fallo remoto (`RF07`), descarga transaccional del padrón post-corte y vaciado idempotente de la cola local de check-ins al recuperar servicio (`RF09`). |
| **Persistencia Local Estructurada (`local-store`)** | Dispositivo móvil | Almacena en disco (no en memoria volátil) eventos consultados, tickets emitidos del asistente con su token QR, padrones descargados por el organizador, cola de ingresos pendientes de sincronizar y metadatos `lastSyncedAt` por recurso (`RF05`, `RNF08`). |
| **Almacén Seguro de Credenciales (`secure-session-store`)** | Dispositivo móvil | Conserva de forma cifrada/protegida las credenciales o tokens de sesión activa (`RF03`, `RNF07`) y garantiza su destrucción junto con el aislamiento/limpieza de datos privados al cerrar sesión (`RF12`). |
| **Monitor de Conectividad y Salud Remota (`connectivity-probe`)** | Dispositivo móvil | Distingue dos estados distribuidos independientes: (a) interfaz de red del dispositivo sin conexión (modo avión / sin Wi-Fi ni datos) y (b) red activa pero servicio backend inalcanzable, con timeout o error `5xx` (`RF08`, `RNF02`, `P03`, `P09`). |
| **Servicio Backend / API Remota (`remote-api`)** | Servidor remoto | Expone contratos HTTP/JSON sobre HTTPS en despliegue público (`RNF03`, `RNF07`): autenticación, CRUD y cierre por fecha de corte de eventos, motor simbólico de pago con tarjeta de prueba + comisión del 8%, generación de tokens QR únicos e impredecibles, entrega de padrón cerrado y recepción idempotente de check-ins. |
| **Persistencia Remota (`remote-db`)** | Servidor remoto | Fuente de verdad transaccional del sistema para usuarios, eventos, órdenes de pago simuladas, tickets emitidos y consolidado auditable de asistencias sincronizadas. |

---

## 2.2 Arquitectura lógica de referencia (etiquetada)

```text
┌──────────────────────────────────────────────────────────────────────────────┐
│                     APLICACIÓN MÓVIL STAMPGO (APK ANDROID)                   │
│                                                                              │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │ 📱 CAPA DE PRESENTACIÓN (mobile-ui · >= 6 pantallas)                   │  │
│  │    Auth · Catálogo Eventos · Gestión/Corte Organizador · Checkout 8%   │  │
│  │    Mis Tickets (Visor QR Offline) · Escáner Check-in + Banner Red/Sync │  │
│  └───────────────────────────────────┬────────────────────────────────────┘  │
│                                      │ Eventos de UI / Estado observable     │
│                                      ▼                                       │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │ ⚙️ LÓGICA DE APLICACIÓN (app-domain)                                   │  │
│  │    Sesión offline · Reglas de corte · Comisión 8% · Validación QR      │  │
│  │    Transición local ISSUED -> USED · Degradación controlada (RF11)     │  │
│  └───────────────────────────────────┬────────────────────────────────────┘  │
│                                      │ Operaciones de dominio                │
│                                      ▼                                       │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │ 🔄 REPOSITORIO / COORDINADOR OFFLINE-FIRST (offline-repository)        │  │
│  │    Lectura local garantizada · Descarga de padrón · Cola Sync Check-in │  │
│  └─────────────────┬────────────────────────────────────┬─────────────────┘  │
│                    │ Lectura/escritura                  │ Cliente HTTP/JSON  │
│                    │ atómica en disco                   │ (Timeouts finitos) │
│                    ▼                                    ▼                    │
│  ┌──────────────────────────────────┐  ┌──────────────────────────────────┐  │
│  │ 💾 FUENTE LOCAL EN DISPOSITIVO   │  │ 📡 MONITOR Y ADAPTADOR REMOTO    │  │
│  │ · local-store: eventos, tickets  │  │ · connectivity-probe (Red/API)   │  │
│  │   QR, padrón corte, cola check-in│  │ · Manejo 4xx/5xx/timeout (RNF02) │  │
│  │ · secure-session-store: tokens   │  └────────────────┬─────────────────┘  │
│  └──────────────────────────────────┘                   │                    │
└─────────────────────────────────────────────────────────┼────────────────────┘
                                                          │ HTTPS · JSON
                                                          │ Contratos REST
                                                          ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│                         SERVICIOS REMOTOS (BACKEND)                          │
│                                                                              │
│  ┌─────────────────────────────────────────┐      ┌───────────────────────┐  │
│  │ ☁️ API DE NEGOCIO (remote-api)          │      │ 🗄️ BASE DE DATOS      │  │
│  │ · Autenticación y sesiones              │─────▶│    REMOTA (remote-db) │  │
│  │ · Eventos, aforo y fecha de corte       │◀─────│ · users · events      │  │
│  │ · Pago simulado (8%) y emisión QR       │ ACID │ · simulated_payments  │  │
│  │ · Padrón cerrado y sync idempotente     │      │ · tickets · checkins  │  │
│  └─────────────────────────────────────────┘      └───────────────────────┘  │
└──────────────────────────────────────────────────────────────────────────────┘
```

---

## 2.3 Matriz de autoridad y propiedad de datos

Para cumplir con la integridad exigida en `RNF08` (diferenciar datos locales de datos confirmados por el servidor y evitar pérdida o corrupción ante fallos), cada entidad del dominio tiene una **autoridad única** en cada etapa del ciclo de vida:

| Entidad / Recurso | Autoridad primaria | Rol del almacenamiento local en el móvil | Regla de consistencia y resolución |
| :--- | :--- | :--- | :--- |
| **Usuarios y Sesiones** | `remote-api` / `remote-db` | `secure-session-store` conserva token/perfil tras primer login exitoso. | El primer inicio de sesión exige servidor (`RF03`); los reinicios posteriores sin red validan la sesión persistida localmente (`RF06`). El cierre de sesión purga credenciales y datos sensibles locales (`RF12`). |
| **Eventos y Fecha de Corte (`cutoffAt`)** | `remote-api` / `remote-db` | Caché persistente de lectura con sello `lastSyncedAt`. | Crear evento o mover `cutoffAt` exige confirmación remota (`RF11`). Las actualizaciones fallidas nunca sobrescriben la última instantánea local válida (`RNF08`). |
| **Pagos Simulados (8%) y Emisión de Tickets QR** | `remote-api` / `remote-db` | `local-store` guarda los tickets propios ya confirmados por el servidor (`CONFIRMED_SERVER`). | **Nunca** se aprueba un pago simulado ni se genera un código QR válido de forma offline (`RF11`). Una vez emitido por el servidor, el ticket es inmutable y consultable 100% offline por el asistente (`RF05`, `RF07`). |
| **Padrón Cerrado de Participantes** | `remote-api` al cierre de `cutoffAt` → descargado al móvil del creador | Instantánea local completa de tickets válidos del evento en el dispositivo del organizador. | Solo descargable tras cumplirse `cutoffAt` (o cierre explícito habilitado por corte) con conexión activa. Incluye indicador de versión/fecha de descarga (`RF10`). |
| **Registros de Check-in (`ISSUED → USED`)** | **Dispositivo del Organizador** durante operación en puerta → sincronizado a `remote-db` | Tabla local de padrón + cola persistente de eventos de check-in (`PENDING_SYNC` → `SYNCED`). | Al existir un **único punto de check-in** (cuenta creadora del evento), no hay conflictos multi-dispositivo. El servidor acepta la sincronización de forma **idempotente** por `ticketId`, conservando el `checkedInAt` original capturado en puerta. |

---

## 2.4 Niveles de autonomía Offline First y reglas operativas

De acuerdo con `INDICACIONES-RETO §Consideración especial: funcionamiento Offline First`, StampGo implementa los dos niveles obligatorios y el tercer nivel opcional para el flujo de control de puerta:

1. **Nivel 1 — Interfaz offline (Obligatorio):** tras una primera inicialización autenticada, la aplicación puede cerrarse por completo desde el administrador de tareas del sistema operativo y volver a abrirse en modo avión, cargando su interfaz completa y su sistema de navegación sin pantallas en blanco ni bloqueos (`RF06`, `P04`).
2. **Nivel 2 — Lectura offline (Obligatorio):** el asistente consulta su listado de tickets adquiridos y abre el detalle con el código QR renderizado localmente; cualquier usuario consulta el listado y detalle de eventos previamente sincronizados; y el organizador consulta la lista de participantes previamente descargada junto con su fecha de última actualización (`RF07`, `RF10`, `P05`).
3. **Nivel 3 — Escritura offline y sincronización posterior (Integrado al check-in):** con el padrón ya descargado en el dispositivo del organizador, el escaneo e invalidación de códigos QR en puerta persiste transacciones locales en disco (`USED` + `checkedInAt` + `PENDING_SYNC`) sin requerir red. Al restablecerse la conectividad y disponibilidad del backend, el coordinador sincroniza el lote pendiente y marca cada ingreso como confirmado por el servidor (`RF09`, `RNF08`).
4. **Regla estricta de degradación controlada (`RF11`):** toda escritura cuya autoridad reside en el servidor (registro de cuenta, inicio de sesión inicial, creación/edición de evento, adquisición de entrada gratuita o pagada con comisión del 8%, y descarga inicial del padrón) verifica disponibilidad remota con timeout finito (`RNF06`). Ante falta de red o caída del servidor (`P06`, `P09`), la aplicación informa la causa concreta y **jamás** muestra un estado de éxito no confirmado.

---

## 2.5 Rutas tecnológicas candidatas (pendientes de ADR)

El presente SRS es compatible con cualquiera de las cuatro rutas autorizadas en `INDICACIONES-RETO §03`, cuya elección definitiva se documentará en `docs/ADR/` evaluando soporte de cámara QR, almacenamiento transaccional en disco, almacén seguro de credenciales y generación de APK standalone:

| Ruta candidata | Ecosistema base | Condición obligatoria para cumplir este SRS |
| :--- | :--- | :--- |
| **Ruta A — Flutter** | Dart | Compilación release a APK Android standalone (`flutter build apk`), motor persistente en disco (ej. SQLite) y almacenamiento seguro de sesión. |
| **Ruta B — React Native** | TypeScript / JavaScript (con o sin Expo) | Compilación nativa a APK standalone (sin depender de Expo Go ni Metro Bundler, `RNF11`), persistencia local en disco y cámara QR offline. |
| **Ruta C — Capacitor / Ionic** | HTML, CSS, TS/JS + framework frontend | Empaquetado local completo de activos web dentro de la APK, plugins nativos para almacenamiento persistente/seguro y cámara sin red. |
| **Ruta D — PWA empaquetada** | Stack web + Service Worker | Cacheo integral de App Shell offline, almacenamiento persistente no volátil y generación obligatoria de APK instalable compatible. |

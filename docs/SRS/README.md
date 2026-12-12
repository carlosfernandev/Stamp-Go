# Especificación de Requisitos de Software (SRS)

**Reto:** Beyond the Browser — Desarrollo de aplicaciones móviles y multiplataforma con autonomía offline  
**Plataforma y dominio:** **StampGo** · Generación, gestión y check-in offline de tickets digitales con código QR  
**Estado tecnológico:** Especificación **agnóstica al stack** (selección de ruta móvil y backend pendiente de formalizar en `ADR` y `SAD`)  
**Documentos fuente:** [CONTEXTO.md](../../CONTEXTO.md) · [INDICACIONES-RETO](../../INDICACIONES-RETO/parte1.md)

---

## Componentes lógicos del sistema

| Componente lógico | Ámbito | Responsabilidad principal |
| :--- | :--- | :--- |
| **`mobile-ui` + `app-domain`** | Cliente móvil (APK Android) | Seis pantallas funcionales (`S01`–`S06`), sesión local, desglose de comisión del 8%, renderizado offline del QR del asistente y escaneo/invalidación QR del organizador en puerta. |
| **`offline-repository` + `local-store`** | Cliente móvil (Persistencia en disco) | Coordinación Offline First (Niveles 1, 2 y 3), almacenamiento atómico de catálogo, tickets propios, padrón cerrado post-corte, cola `PENDING_SYNC` y almacén seguro de credenciales (`secure-session-store`). |
| **`connectivity-probe`** | Cliente móvil (Resiliencia) | Detección diferenciada entre ausencia de red en el dispositivo (`OFFLINE_NO_NETWORK`) e indisponibilidad del servidor (`REMOTE_UNAVAILABLE`), gobernando la degradación controlada (`RF11`). |
| **`remote-api` + `remote-db`** | Backend remoto | Autenticación, administración de eventos y fechas de corte (`±24 h`), motor simbólico de pagos con tarjeta de prueba + comisión del 8%, generación criptográfica de `qrToken`, cierre de padrón y sincronización idempotente de ingresos. |

---

## Estructura del SRS

| Archivo | Contenido principal |
| :--- | :--- |
| [01-introduccion-y-alcance.md](./01-introduccion-y-alcance.md) | Desafío Offline First, objetivos del reto, problema de negocio de StampGo, flujo operativo de corte/check-in QR/comisión 8%, alcance v1.0 y postura agnóstica de stack. |
| [02-arquitectura-y-componentes.md](./02-arquitectura-y-componentes.md) | Componentes lógicos en 4 capas, diagrama ASCII etiquetado, matriz de autoridad y propiedad de datos, niveles de autonomía Offline First (1–3) y rutas tecnológicas candidatas (`A`–`D`). |
| [03-requisitos-funcionales.md](./03-requisitos-funcionales.md) | Matriz de cobertura `RF01`–`RF12`, mapa de 6 pantallas (`S01`–`S06`), especificación atómica `RF-001`–`RF-016` con criterios `Dado / Cuando / Entonces` y contratos lógicos de comunicación/QR. |
| [04-requisitos-no-funcionales-y-despliegue.md](./04-requisitos-no-funcionales-y-despliegue.md) | Atributos de calidad obligatorios (`RNF01`–`RNF11`) aterrizados a StampGo, restricciones invalidantes del reto, estructura referencial del repositorio y alcance frente a desafíos opcionales. |
| [05-plan-de-pruebas.md](./05-plan-de-pruebas.md) | Protocolo obligatorio de pruebas de supervivencia (`P01`–`P10`) y pruebas críticas de dominio (`D01`–`D03`: doble escaneo QR offline, comisión 8% + rechazo simulado y aislamiento en logout). |
| [06-entregables-y-rubrica.md](./06-entregables-y-rubrica.md) | Plan de trabajo por fases, checklist de repositorio/APK (`README.md` de 14 puntos), guion de defensa en video (5–8 min, 13 puntos), PDF único de aula virtual y rúbrica oficial sobre 100%. |

---

## Próximos módulos documentales (una vez definido el stack)

| Módulo previsto | Propósito en la siguiente etapa |
| :--- | :--- |
| `docs/ADR/` | Formalizar la decisión entre **Ruta A (Flutter)**, **Ruta B (React Native)**, **Ruta C (Capacitor/Ionic)** o **Ruta D (PWA + APK)**, el motor de persistencia local en disco y el stack del backend. |
| `docs/SAD/` | Vistas C4 concretas, diagramas de secuencia y estado en Mermaid, esquema Entidad-Relación físico (remoto y local), endpoints REST detallados y configuración de despliegue. |
| `docs/wireframes/` | Wireframes de baja fidelidad y flujo detallado de navegación para las pantallas `S01`–`S06`. |
| `docs/planificacion/` | Asignación del equipo, matriz RACI por épicas/tickets y matriz de trazabilidad extremo a extremo (`Ticket ↔ RF ↔ RNF ↔ P01..P10 ↔ Rúbrica`). |

---

## Ficha sintética del reto y del producto

| Parámetro | Definición actual |
| :--- | :--- |
| **Nombre de la aplicación** | **StampGo** |
| **Compilación obligatoria** | **APK funcional para Android** (autónoma, sin servidor de desarrollo ni Expo Go) |
| **Rutas móviles permitidas** | Flutter · React Native · Capacitor / Ionic · PWA con APK (*pendiente de elección en ADR*) |
| **Niveles Offline First cubiertos** | Nivel 1 (Interfaz offline) · Nivel 2 (Lectura offline) · Nivel 3 (Check-in QR offline + cola de sincronización idempotente) |
| **Modelo de pagos en v1.0** | Eventos gratuitos (`$0`) y pagados con **comisión del 8%** pagada por el asistente mediante pasarela simbólica de tarjetas de prueba |
| **Control de acceso en v1.0** | Único punto de check-in por evento (cuenta creadora con padrón descargado tras cumplirse la fecha de corte) |
| **Entrega final** | Repositorio GitHub público + APK en Releases + Video de defensa (5–8 min) + PDF único (`GrupoXX_BeyondTheBrowser.pdf`) |

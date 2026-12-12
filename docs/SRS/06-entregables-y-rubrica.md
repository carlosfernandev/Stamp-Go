# 06. Organización, Entregables y Criterios de Evaluación

> **Fuentes:** [INDICACIONES-RETO/parte4.md](../../INDICACIONES-RETO/parte4.md) · [INDICACIONES-RETO/parte5.md](../../INDICACIONES-RETO/parte5.md) · **Índice:** [SRS/README.md](./README.md)

---

## 6.1 Organización sugerida del trabajo por fases

| Fase | Entregable interno | Alcance técnico principal |
| :--- | :--- | :--- |
| **Fase 1 · Especificación y Arquitectura** | `docs/SRS/`, `docs/ADR/`, `docs/SAD/`, `docs/wireframes/`, `docs/planificacion/` | Cierre del presente SRS agnóstico, selección justificada del stack móvil (Rutas A–D) y backend en `ADR`, modelo físico de datos/contratos en `SAD`, wireframes `S01`–`S06` y matrices RACI/trazabilidad. |
| **Fase 2 · Servicios Remotos (`backend/`)** | API funcional + BD remota + `.env.example` | Autenticación, CRUD de eventos con regla de fecha de corte (`±24 h`), motor simbólico de pago con comisión del 8%, emisión criptográfica de `qrToken`, endpoint de padrón cerrado y sincronización idempotente de check-ins. |
| **Fase 3 · Cliente Móvil Offline First (`mobile/`)** | Pantallas `S01`–`S06` + persistencia + cámara QR | Implementación en 4 capas (`RNF04`), `secure-session-store`, `local-store` transaccional en disco, visor QR offline del asistente, escáner QR offline del organizador, monitor `connectivity-probe` y cola `PENDING_SYNC`. |
| **Fase 4 · Empaquetado, Supervivencia y Entrega** | `stampgo.apk`, Release `v1.0.0`, `docs/evidencias/`, Video y PDF | Compilación de APK standalone (`RF01`, `RNF11`), ejecución y registro de pruebas `P01`–`P10` y `D01`–`D03`, redacción completa del `README.md`, grabación del video de defensa (5–8 min) y verificación en incógnito del PDF para el aula virtual. |

---

## 6.2 Entregables obligatorios del reto

### 1. Repositorio público en GitHub y GitHub Releases
El repositorio público deberá incluir el código fuente completo (`mobile/` y `backend/` o enlaces públicos a servicios reutilizados), configuraciones, `.env.example` sin secretos, diagramas de arquitectura, evidencias de pruebas y la **APK compilada lista para instalar** publicada preferentemente en **GitHub Releases (`v1.0.0`)**.

#### Lista de verificación del `README.md` principal (14 puntos obligatorios)
1. Nombre (**StampGo**) y descripción de la aplicación.
2. Integrantes del equipo.
3. Tecnologías utilizadas y justificación técnica de su selección.
4. Requisitos previos e instrucciones de instalación del entorno.
5. Instrucciones reproducibles de compilación y generación de la `APK`.
6. Configuración y puesta en marcha de los servicios remotos (`backend`).
7. Descripción y diagrama de la arquitectura implementada (`4 capas` + fuentes local/remota).
8. Mecanismos concretos de persistencia local en disco y almacén seguro de sesión.
9. Estrategia de funcionamiento Offline First (Niveles 1, 2 y 3 en check-in QR).
10. Manejo de errores, timeouts, diferenciación red vs. servidor y recuperación de conectividad.
11. Resultados documentados de las pruebas realizadas (`P01`–`P10` y `D01`–`D03`).
12. Limitaciones conocidas (ej. único punto de check-in en v1.0, pagos simbólicos) y funcionalidades adicionales.
13. Enlace público directo de descarga de la `APK`.
14. Enlace público al video de demostración y defensa técnica.

---

### 2. Video de demostración y defensa técnica (5 a 8 minutos)
Video real sobre la aplicación ejecutándose (no se aceptan presentaciones exclusivamente de diapositivas, capturas estáticas ni explicaciones puramente teóricas), con participación activa de **todos los integrantes del equipo**:

| Bloque sugerido | Puntos obligatorios a cubrir (`INDICACIONES-RETO §12`) |
| :--- | :--- |
| **0:00 – 1:15 · Contexto y Arquitectura** | (1) Presentación general de StampGo y problema de boletos físicos/check-in sin red; (2) tecnología seleccionada y justificación; (3) explicación de la arquitectura en capas y persistencia local. |
| **1:15 – 3:00 · Operación Online en Android** | (4) Demostración de la `APK` instalada en dispositivo Android; (5) autenticación y consumo real del backend (evento, pago simulado con comisión 8%, emisión QR y descarga de padrón tras fecha de corte); (6) explicación del almacenamiento persistente local. |
| **3:00 – 5:30 · Supervivencia Offline** | (7) Activación del modo avión (`P03`); (8) cierre total y reapertura sin conexión (`P04`); (9) consulta offline de eventos, visor QR del asistente y escaneo/invalidación QR en puerta + degradación controlada en compra remota (`P05`, `P06`, `D01`). |
| **5:30 – 7:15 · Reconexión y Caída de Backend** | (10) Recuperación de conectividad y sincronización de check-ins pendientes (`P07`, `P08`); (11) demostración de indisponibilidad del backend manteniendo Internet activo y posterior recuperación (`P09`, `P10`). |
| **7:15 – 8:00 · Cierre Técnico** | (12) Funcionalidades adicionales implementadas (escritura offline de check-in con cola persistente e idempotencia, más extras si aplica); (13) conclusiones técnicas y dificultades resueltas. |

---

### 3. Único archivo de entrega en el aula virtual (`PDF`)
En el aula virtual se cargará exclusivamente un documento PDF sugerido como `GrupoXX_BeyondTheBrowser.pdf` que centralice los recursos públicos:

1. Identificación de la asignatura.
2. Nombre del proyecto (**StampGo**).
3. Nombres completos de los integrantes.
4. Tecnología de desarrollo seleccionada.
5. Breve descripción de la solución.
6. Enlace público al repositorio de GitHub.
7. Enlace público de descarga de la `APK`.
8. Enlace público al video de demostración y defensa.
9. Enlace a ejecutables adicionales, si se desarrollaron.

> [!WARNING]
> **Protocolo obligatorio antes de subir el PDF:** todos los enlaces incluidos en `GrupoXX_BeyondTheBrowser.pdf` y en el `README.md` deben abrirse y descargarse desde una **ventana de navegación privada (incógnito)** o desde un dispositivo sin sesiones iniciadas de los miembros del equipo, confirmando que ningún recurso solicite permisos ni credenciales adicionales.

---

## 6.3 Criterios de evaluación y trazabilidad con el SRS (`100%`)

| Criterio oficial de evaluación | Ponderación | Cobertura en este SRS | Pruebas clave |
| :--- | :---: | :--- | :--- |
| **Desarrollo móvil, compilación e instalación de la APK** | **20%** | `RF-001`, `RF-002`, `RNF09`, `RNF11` ([03](./03-requisitos-funcionales/README.md), [04](./04-requisitos-no-funcionales-y-despliegue.md)) | `P01`, `P02` |
| **Funcionamiento y navegación sin conexión** | **25%** | `RF-004`, `RF-009`, `RF-012`, `RF-013`, `RNF01` ([02 §2.4](./02-arquitectura-y-componentes.md), [03](./03-requisitos-funcionales/README.md)) | `P03`, `P04`, `P05`, `D01` |
| **Persistencia local y actualización de información** | **20%** | `RF-008`, `RF-010`, `RF-011`, `RF-016`, `RNF08` ([02 §2.3](./02-arquitectura-y-componentes.md), [03](./03-requisitos-funcionales/README.md)) | `P05`, `P07`, `P08` |
| **Arquitectura, autenticación e integración con servicios remotos** | **15%** | `RF-003`, `RF-005`, `RF-006`, `RF-007`, `RF-011`, `RNF03`, `RNF04`, `RNF07` ([02](./02-arquitectura-y-componentes.md), [03 §3.3](./03-requisitos-funcionales/README.md)) | `P02`, `D02`, `D03` |
| **Resiliencia, gestión de fallos y recuperación** | **10%** | `RF-014`, `RF-015`, `RF-016`, `RNF02`, `RNF06`, `RNF10` ([03](./03-requisitos-funcionales/README.md), [04](./04-requisitos-no-funcionales-y-despliegue.md)) | `P06`, `P09`, `P10` |
| **Experiencia de usuario y organización de la aplicación** | **5%** | Mapa de 6 pantallas `S01`–`S06` (`RF-002`) y `RNF05` ([03 §3.2](./03-requisitos-funcionales/README.md), [04](./04-requisitos-no-funcionales-y-despliegue.md)) | `P02`, `P05`, `D01` |
| **Documentación, repositorio y defensa técnica** | **5%** | Estructura referencial, checklist de 14 puntos del `README.md`, guion de 13 puntos y PDF ([04 §4.3](./04-requisitos-no-funcionales-y-despliegue.md), [06 §6.2](./06-entregables-y-rubrica.md)) | Revisión integral de entrega |
| **TOTAL** | **100%** | | |

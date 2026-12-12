# 01. Introducción y Alcance

> **Fuentes:** [CONTEXTO.md](../../CONTEXTO.md) · [INDICACIONES-RETO](../../INDICACIONES-RETO/parte1.md) · **Índice:** [SRS/README.md](./README.md)

---

## 1.1 El desafío: Beyond the Browser

El desarrollo de sistemas distribuidos modernos exige experiencias funcionales fuera del navegador tradicional, capaces de operar en dispositivos móviles bajo condiciones de conectividad inestables o nulas. Construir un cliente móvil que funcione únicamente cuando todos los servicios remotos están disponibles es insuficiente para escenarios operativos reales; el desafío central consiste en responder:

> **¿Cómo garantizar que una aplicación móvil continúe siendo útil, íntegra y segura cuando el dispositivo pierde conexión a Internet o cuando el servidor remoto queda temporalmente fuera de servicio?**

---

## 1.2 Objetivos del reto aplicados al proyecto

Diseñar, desarrollar, compilar, empaquetar y validar en un dispositivo Android real (**APK standalone**) una aplicación móvil con enfoque **Offline First** que cumpla los siguientes objetivos de ingeniería:

1. **Independencia de ejecución:** operar en dispositivos Android físicos sin depender de servidores de desarrollo, entornos IDE o contenedores de prueba como Expo Go (`RF01`, `RNF11`).
2. **Integración distribuida real:** consumir y modificar información persistida en servicios remotos mediante contratos de comunicación explícitos y seguros (`RF03`, `RF04`, `RNF03`, `RNF07`).
3. **Persistencia local y supervivencia offline:** conservar sesión e información crítica en almacenamiento local persistente para soportar cierre total, reinicio en frío y consulta sin red (`RF05`, `RF06`, `RF07`).
4. **Resiliencia y degradación controlada:** distinguir entre pérdida de red del dispositivo e indisponibilidad del backend, informando el estado real y evitando confirmar operaciones que exigen validación del servidor (`RF08`, `RF11`, `RNF02`).
5. **Sincronización e integridad:** actualizar y reconciliar datos locales al restablecer la comunicación sin corromper registros ni exponer datos entre sesiones de distintos usuarios (`RF09`, `RF10`, `RF12`, `RNF08`).

---

## 1.3 El problema de negocio: StampGo — Tickets digitales y check-in QR offline

**StampGo** es una aplicación móvil de generación, distribución y validación de tickets digitales mediante códigos QR para fiestas privadas, conciertos, convenciones, concursos de disfraces y eventos independientes.

### Problema real que resuelve

En eventos pequeños y medianos, los boletos físicos obligan a imprimir y repartir talonarios manualmente, son propensos a extravío, falsificación o reutilización en puerta, y el control de ingreso manual carece de trazabilidad. A su vez, los recintos de eventos (sótanos, galpones, campus o locales con alta densidad de asistentes) suelen presentar cobertura móvil deficiente o nula en la puerta de acceso, lo que inutiliza boleterías digitales que dependen de consultas HTTP en tiempo real por cada escaneo.

### Roles de usuario en una cuenta unificada

Todo usuario registrado puede operar ambos roles desde su propia cuenta según su relación con cada evento:

| Rol | Responsabilidad en el dominio | Restricción de negocio |
| :--- | :--- | :--- |
| **Organizador** | Crea y administra sus eventos (gratuitos o pagados), define y ajusta la fecha de corte, consulta inscritos, descarga la lista cerrada de participantes y ejecuta el check-in QR en puerta. | Únicamente el usuario creador del evento está autorizado a descargar el padrón y realizar el check-in de ese evento desde su propia cuenta. |
| **Asistente** | Explora eventos abiertos, obtiene su ticket antes de la fecha de corte (con pago simulado y comisión cuando el evento es pagado) y presenta su código QR almacenado localmente en la entrada. | El ticket y su QR quedan persistidos en el dispositivo al momento de la emisión para garantizar su visualización sin Internet. |

### Flujo operativo extremo a extremo

El diseño del dominio elimina conflictos de escritura concurrente en puerta mediante dos reglas explícitas: una **fecha de corte (`cutoffAt`)** previa al control de acceso y un **único punto de check-in** (la cuenta del creador del evento).

1. **Publicación y fecha de corte:** el organizador crea el evento definiendo aforo opcional, tipo de entrada (gratuita o pagada) y una fecha/hora de corte (`cutoffAt`), ajustable dentro de un margen acotado (hasta 24 horas respecto a la fecha de corte original y siempre anterior al inicio del evento).
2. **Adquisición de tickets y pago simulado (comisión del 8%):** antes de cumplirse la fecha de corte, los asistentes obtienen su entrada:
   - **Evento gratuito:** emisión inmediata confirmada por el servidor.
   - **Evento pagado:** se aplica una **comisión de servicio del 8%** sobre el precio base del ticket, asumida por el asistente (`total = precio_base × 1.08`), inspirada en costos reales de pasarela e infraestructura. El módulo imita una transacción con tarjeta de prueba (tipo Visa/Mastercard) sin solicitar ni almacenar tarjetas reales ni mover dinero real; el ticket con QR se emite únicamente si el servidor aprueba la operación simulada.
3. **Cierre de lista y descarga del padrón (requiere conexión):** cumplida la fecha de corte, el servidor cierra el registro de nuevos tickets para el evento y habilita al organizador la descarga completa del padrón de participantes con sus identificadores QR únicos e impredecibles hacia el almacenamiento persistente del teléfono.
4. **Presentación y escaneo QR en puerta (100% offline):** el asistente abre StampGo sin conexión y muestra su QR persistido localmente. El organizador escanea el QR con la cámara del dispositivo y la aplicación lo valida contra el padrón local descargado.
5. **Invalidación local inmediata:** si el código QR pertenece al evento y figura como no utilizado (`ISSUED`), se marca localmente como utilizado (`USED`) registrando la marca temporal exacta del ingreso; cualquier intento posterior de escanear el mismo QR es rechazado de inmediato en puerta.
6. **Sincronización posterior:** cuando el dispositivo del organizador recupera conectividad con el servidor remoto, la aplicación sincroniza de forma idempotente los ingresos registrados localmente para consolidar la asistencia final en el backend.

| Dimensión del reto | Materialización en StampGo |
| :--- | :--- |
| **Nivel 1 · Interfaz offline** | Arranque en frío de la APK instalada con sesión previamente iniciada y navegación completa entre pantallas sin red (`RF01`, `RF02`, `RF06`). |
| **Nivel 2 · Lectura offline** | Consulta offline del catálogo cacheado, visualización del ticket/QR del asistente y consulta del padrón descargado por el organizador con marca `lastSyncedAt` (`RF05`, `RF07`, `RF10`). |
| **Nivel 3 · Escritura offline + sync** | Registro local persistente del check-in QR (`ISSUED → USED`) en puerta sin Internet y cola de sincronización posterior hacia el backend (`RF09`, desafío opcional integrado al núcleo del negocio). |
| **Degradación controlada** | Bloqueo explícito y sin falsos positivos en operaciones que exigen autoridad del servidor (registro/login inicial, creación de evento, pago simulado + emisión de ticket, descarga inicial del padrón) cuando no hay red o el backend no responde (`RF08`, `RF11`). |

---

## 1.4 Alcance de la primera versión (v1.0)

El alcance prioriza un producto acotado, verificable y centrado en la confiabilidad del flujo de tickets y check-in sin conexión.

| Incluido en v1.0 (Núcleo del proyecto) | Excluido en v1.0 (Fuera de alcance actual) |
| :--- | :--- |
| Registro, inicio y cierre seguro de sesión de usuarios (`RF03`, `RF12`). | Múltiples puntos o dispositivos simultáneos de check-in para un mismo evento. |
| Creación y administración de eventos gratuitos y pagados con fecha de corte ajustable. | Roles delegados de personal, porteros secundarios o colaboradores. |
| Pasarela simbólica con tarjetas de prueba, cálculo de comisión del 8% y simulación de aprobación/rechazo. | Procesamiento de pagos reales, integración bancaria o almacenamiento de PAN/CVV reales. |
| Emisión de tickets con identificador QR criptográficamente impredecible y persistencia local para el asistente. | Reventa, transferencia de entradas entre cuentas o reembolsos financieros. |
| Cierre por fecha de corte, descarga de padrón, escaneo/validación QR offline y sincronización de check-ins al reconectar. | Comunicación en tiempo real por WebSockets o notificaciones push obligatorias. |

---

## 1.5 Condiciones, restricciones generales y postura agnóstica de stack

- **Postura agnóstica de tecnología en el SRS:** el equipo aún no ha fijado el stack de implementación. Este SRS especifica **qué** debe hacer el sistema, sus reglas de dominio, invariantes de datos, contratos lógicos y pruebas de supervivencia, manteniéndose independiente de la ruta móvil (**Ruta A: Flutter**, **Ruta B: React Native**, **Ruta C: Capacitor / Ionic** o **Ruta D: PWA con APK**) y del lenguaje/motor del backend. La elección tecnológica se formalizará posteriormente mediante registros `ADR` y el documento `SAD`.
- **Compilación Android obligatoria:** independientemente de la ruta que se elija, el entregable debe incluir una **APK funcional e instalable** que opere sin servidor de desarrollo ni herramientas como Expo Go (`RF01`, `RNF11`).
- **Prohibición de simulaciones estáticas de red:** el pago con tarjeta es simbólico por regla de dominio, pero **toda comunicación cliente-servidor debe ser real** contra un backend desplegado o ejecutable; están prohibidos los arreglos estáticos en memoria como sustituto de APIs reales y los envoltorios WebView de sitios remotos (`INDICACIONES-RETO §07`).
- **Transparencia e integridad académica:** el uso de asistentes de IA está permitido como apoyo técnico, manteniendo la obligación de que todos los integrantes comprendan, verifiquen y defiendan la arquitectura, la persistencia local y el manejo de fallos durante la evaluación.

---

## 1.6 Resultado esperado

Al concluir la implementación guiada por este SRS, el equipo demostrará una aplicación móvil Android instalable (`StampGo.apk`) conectada a un backend real, capaz de gestionar el ciclo completo de boletería digital con QR, sobrevivir a cortes totales de red y caídas del servidor sin pantallas en blanco ni estados engañosos, y ejecutar el control de acceso en puerta de principio a fin en modo avión con sincronización posterior verificable.

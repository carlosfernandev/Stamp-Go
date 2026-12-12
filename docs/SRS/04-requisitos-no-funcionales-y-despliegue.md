# 04. Requisitos No Funcionales, Restricciones y Estructura

> **Fuentes:** [INDICACIONES-RETO/parte2.md](../../INDICACIONES-RETO/parte2.md) · [INDICACIONES-RETO/parte3.md](../../INDICACIONES-RETO/parte3.md) · [INDICACIONES-RETO/parte4.md](../../INDICACIONES-RETO/parte4.md) · **Relacionado:** [02-arquitectura-y-componentes.md](./02-arquitectura-y-componentes.md)

---

## 4.1 Requisitos no funcionales obligatorios (`RNF01`–`RNF11`)

Cada atributo de calidad exigido por el reto se aterriza con criterios de verificación objetivos e independientes del stack tecnológico:

| ID | Atributo de calidad | Criterio obligatorio del reto | Criterio verificable en StampGo |
| :--- | :--- | :--- | :--- |
| **RNF01** | **Disponibilidad local** | Mantener disponibles las funcionalidades locales ante pérdida de comunicación remota. | El inicio con sesión activa (`RF-004`), la consulta de eventos cacheados (`S02`/`S04`), el visor QR del asistente (`S05`) y el escáner/validador de check-in sobre padrón descargado (`S06`) operan sin degradación en modo avión o con el backend caído. |
| **RNF02** | **Resiliencia** | Gestionar fallos de red, respuestas inválidas, errores del servidor y timeouts sin cierres ni bloqueos permanentes. | Toda llamada HTTP captura excepciones de socket, DNS, TLS, timeout, JSON malformado y códigos `4xx`/`5xx`, liberando el estado de carga y presentando mensajes accionables sin cerrar la app ni dejar pantallas en blanco. |
| **RNF03** | **Interoperabilidad** | Comunicarse con servicios remotos mediante contratos y formatos claramente definidos. | Intercambio cliente-servidor sobre contratos HTTP/JSON versionados (`/api/v1/...`), esquemas de solicitud/respuesta documentados, marcas temporales en `ISO-8601 UTC` y montos monetarios expresados en unidades enteras (centavos) para evitar errores de punto flotante en el cálculo del `8%`. |
| **RNF04** | **Mantenibilidad** | Separar interfaz, lógica de aplicación, comunicación remota y persistencia local. | Organización modular estricta en cuatro capas (`mobile-ui`, `app-domain`, `offline-repository`, adaptadores `local-store`/`remote-api`). Ninguna pantalla invoca clientes HTTP ni sentencias de almacenamiento directamente. |
| **RNF05** | **Usabilidad** | Interfaz coherente, adaptable a móviles, con navegación comprensible y retroalimentación clara. | Diseño adaptable a pantallas verticales Android, acceso en máximo 2 interacciones a `Mis Tickets (QR)` y `Check-in`, diferenciación visual inequívoca entre QR aprobado (`USED` nuevo) y QR rechazado (duplicado o inválido), y avisos explícitos de entorno de pago simulado. |
| **RNF06** | **Rendimiento** | Evitar solicitudes innecesarias, cargas indefinidas y bloqueos de UI; configurar timeouts finitos. | Lectura inmediata desde `local-store` al abrir vistas cacheadas; timeouts máximos finitos configurados en cliente (ej. `4 s` para sonda de salud y `8 s` para transacciones); decodificación y búsqueda local de `qrToken` en padrón indexado sin bloquear el hilo gráfico. |
| **RNF07** | **Seguridad** | Proteger credenciales/tokens, usar HTTPS en despliegue público y no exponer secretos en código. | Almacenamiento de tokens exclusivamente en `secure-session-store` del sistema operativo; tráfico remoto bajo `HTTPS`; `qrToken` opaco con `>= 128 bits` de entropía generada en servidor; prohibición de tarjetas reales; secretos fuera de Git (`.env.example` limpio). |
| **RNF08** | **Integridad de datos** | Evitar pérdida o corrupción local en actualizaciones fallidas y diferenciar datos locales de confirmados por servidor. | Escrituras locales atómicas/transaccionales (si falla la descarga de eventos o padrón, se conserva intacta la versión previa); separación explícita de estados `CONFIRMED_SERVER` / `SYNCED` frente a `PENDING_SYNC`. |
| **RNF09** | **Portabilidad** | Emplear tecnología móvil/multiplataforma y documentar destinos adicionales y limitaciones de dependencias. | Generación obligatoria de `APK` Android funcional y documentación en `SAD`/`README.md` de plataformas adicionales soportadas por la ruta seleccionada (iOS, escritorio o Web/PWA) indicando restricciones de permisos nativos de cámara y almacenamiento seguro. |
| **RNF10** | **Observabilidad** | Registrar errores remotos, lecturas locales, actualizaciones y eventos relevantes sin filtrar datos sensibles. | Bitácora estructurada en cliente y servidor con nivel, marca temporal, operación (`CACHE_READ`, `REMOTE_ERROR`, `ROSTER_DOWNLOAD`, `QR_CHECKIN_LOCAL`, `CHECKIN_SYNC`) y causa de fallo, enmascarando tokens de sesión, contraseñas y números de tarjeta de prueba. |
| **RNF11** | **Independencia de ejecución** | Ejecutar la aplicación compilada sin requerir IDE, servidor de desarrollo ni Expo Go. | La `APK` de release empaqueta todos los activos estáticos, hojas de estilo y lógica compilada, ejecutándose de forma autónoma en cualquier teléfono Android compatible. |

---

## 4.2 Restricciones de implementación (soluciones inválidas a prevenir)

De conformidad con `INDICACIONES-RETO §07`, cualquier decisión de diseño o implementación en `SAD` y código deberá garantizar que **no** se incurra en ninguna de las siguientes prácticas descalificatorias:

| Restricción del reto | Salvaguarda de diseño en StampGo |
| :--- | :--- |
| Encapsular una web remota dentro de un `WebView`. | Todos los recursos de interfaz de `S01`–`S06` residen empaquetados dentro de la `APK` local (`RF-001`, `RNF11`). |
| Depender de un servidor de desarrollo, IDE o Expo Go para iniciar. | Distribución obligatoria como `APK` standalone de producción en GitHub Releases (`P01`). |
| Interfaz incapaz de iniciar sin Internet tras su inicialización. | Arranque en frío verificado con sesión local y activos locales en modo avión (`RF-004`, `P04`). |
| Sustituir servicios reales por arreglos estáticos o mocks locales en la app. | Solo la pasarela bancaria es simbólica por regla de negocio (`CONTEXTO.md`), pero su evaluación, persistencia de eventos/tickets y sincronización ocurren realmente en `remote-api` y `remote-db` (`RF04`). |
| Almacenar datos únicamente en memoria RAM temporal. | Uso obligatorio de motor de persistencia en disco no volátil (`local-store`) que sobrevive al cierre forzado del proceso y reinicio del teléfono (`RF05`, `P04`, `P05`). |
| Pantallas en blanco, cierres inesperados o cargas infinitas ante fallos de red. | Timeouts finitos obligatorios, manejo estructurado de errores y fallback automático a datos locales (`RNF02`, `RNF06`, `P06`, `P09`). |
| Exponer contraseñas, claves privadas, tokens o credenciales en el repositorio. | Variables externalizadas con plantilla `.env.example` sin valores sensibles y reglas estrictas en `.gitignore` (`RNF07`). |

---

## 4.3 Estructura referencial del repositorio y configuración

Siguiendo la estructura exigida en `INDICACIONES-RETO §11` y la organización documental modular del proyecto:

```text
Stamp-Go/
├── mobile/                      # Código fuente completo de la aplicación móvil (Ruta A/B/C/D a definir en ADR)
├── backend/                     # Código fuente del servicio remoto (remote-api) y migraciones/esquema
├── docs/
│   ├── SRS/                     # Especificación de Requisitos de Software (presente módulo, agnóstico al stack)
│   ├── SAD/                     # Documento de Arquitectura de Software (se elabora al fijar el stack)
│   ├── ADR/                     # Registros de Decisiones Arquitectónicas (selección de ruta móvil, BD local, backend)
│   ├── wireframes/              # Diseño de baja fidelidad y mapa de navegación S01–S06
│   ├── planificacion/           # Matriz RACI y Matriz de Trazabilidad de Requisitos y Pruebas
│   └── evidencias/              # Evidencias reproducibles de ejecución del protocolo P01–P10
├── assets/                      # Recursos gráficos, íconos y capturas para documentación
├── .env.example                 # Plantilla documentada de variables de entorno (sin secretos reales)
├── .gitignore                   # Exclusión de binarios locales, .env, claves de firma Android y cachés
└── README.md                    # Documentación integral del repositorio (14 secciones obligatorias)
```

---

## 4.4 Exclusiones explícitas y relación con desafíos opcionales

### Exclusiones de alcance en v1.0
- Publicación en Google Play Store o Apple App Store (la distribución se realiza mediante `APK` pública en GitHub Releases).
- Pasarelas de cobro con dinero real o cumplimiento PCI-DSS bancario (el pago con comisión del 8% opera estrictamente sobre datos de prueba simbólicos).
- Sincronización multi-maestro entre varios dispositivos escaneando en distintas puertas de un mismo evento (en v1.0 solo la cuenta creadora ejecuta el check-in).

### Cobertura de desafíos opcionales del reto (`INDICACIONES-RETO §09`)
- **Integrados al diseño funcional de StampGo por naturaleza del negocio:**
  - Registro y modificación de estado local sin conexión (`ISSUED → USED` durante el check-in en puerta, `RF-013`).
  - Cola persistente en disco de operaciones pendientes (`PENDING_SYNC`).
  - Sincronización automática/manual al recuperar conectividad con garantías de **idempotencia** (`RF-016`).
  - Integración de capacidades nativas del dispositivo (cámara para lectura de códigos QR).
- **Candidatos voluntarios sujetos a la futura elección de stack (`ADR`):**
  - Compilación adicional de ejecutable nativo de escritorio (Windows/Linux/macOS) o versión Web/PWA complementaria.

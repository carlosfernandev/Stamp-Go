# 03. Catálogo de Issues para GitHub (`STG-01`–`STG-20`)

> **Referencias:** [README.md](./README.md) · [01-matriz-raci.md](./01-matriz-raci.md) · [02-matriz-trazabilidad.md](./02-matriz-trazabilidad.md) · [SRS](../SRS/README.md) · [SAD](../SAD/README.md)

Este documento centraliza la especificación de los **20 issues** correspondientes a las épicas `EP-01`–`EP-05`, listos para su seguimiento en GitHub (`carlosfernandev/Stamp-Go`). Cada issue mantiene trazabilidad directa hacia el SRS, SAD/ADR, pruebas (`P01`–`P10`, `D01`–`D03`) y su responsable único (`A`) definido en la matriz RACI.

---

## Índice de Issues publicados (`STG-01`–`STG-20`)

| Ticket | Épica / Etiqueta | Título del Issue | Responsable (`A`) | Depende de | Issue GitHub |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`STG-01`** | `EP-01-infra` | `[STG-01] Configurar docker-compose.yml (stampgo-net) y .env.example` | Carlos | Ninguna (inicio paralelo) | [#1](https://github.com/carlosfernandev/Stamp-Go/issues/1) |
| **`STG-02`** | `EP-01-infra` | `[STG-02] Implementar modelos SQLAlchemy 2.0 y migraciones Alembic` | Carlos | #1 | [#2](https://github.com/carlosfernandev/Stamp-Go/issues/2) |
| **`STG-03`** | `EP-01-infra` | `[STG-03] Configurar núcleo FastAPI (JWT/bcrypt, HTTP 422 y /health)` | Paulo | #1, #2 | [#3](https://github.com/carlosfernandev/Stamp-Go/issues/3) |
| **`STG-04`** | `EP-02-backend` | `[STG-04] Implementar endpoints /api/v1/auth/* y pruebas pytest` | Paulo | #2, #3 | [#4](https://github.com/carlosfernandev/Stamp-Go/issues/4) |
| **`STG-05`** | `EP-02-backend` | `[STG-05] Implementar CRUD de eventos, ajuste de corte ±24 h y /roster` | Carlos | #2, #3, #4 | [#5](https://github.com/carlosfernandev/Stamp-Go/issues/5) |
| **`STG-06`** | `EP-02-backend` | `[STG-06] Implementar emisión gratuita, pago simulado +8% y qr_token 256-bit` | Paulo | #2, #3, #4, #5 | [#6](https://github.com/carlosfernandev/Stamp-Go/issues/6) |
| **`STG-07`** | `EP-02-backend` | `[STG-07] Implementar POST /api/v1/events/{id}/checkins/sync idempotente` | Angel | #2, #3, #4, #5 | [#7](https://github.com/carlosfernandev/Stamp-Go/issues/7) |
| **`STG-08`** | `EP-03-mobile-core` | `[STG-08] Inicializar proyecto Flutter 3 en 4 capas (go_router, dio, tokens)` | Carlos | Ninguna (inicio paralelo) | [#8](https://github.com/carlosfernandev/Stamp-Go/issues/8) |
| **`STG-09`** | `EP-03-mobile-core` | `[STG-09] Implementar sqflite (stampgo_local.db) y flutter_secure_storage` | Angel | #8 | [#9](https://github.com/carlosfernandev/Stamp-Go/issues/9) |
| **`STG-10`** | `EP-03-mobile-core` | `[STG-10] Implementar ConnectivityProbe dual, banner global y lastSyncedAt` | Angel | #8 (y #3 para pruebas) | [#10](https://github.com/carlosfernandev/Stamp-Go/issues/10) |
| **`STG-11`** | `EP-03-mobile-core` | `[STG-11] Implementar S01 (Auth/Registro, RF-015 y arranque en frío offline)` | Paulo | #4, #8, #9, #10 | [#11](https://github.com/carlosfernandev/Stamp-Go/issues/11) |
| **`STG-12`** | `EP-04-mobile-flows` | `[STG-12] Implementar S02 (Eventos) y S03 (Crear/Corte/Padrón)` | Carlos | #5, #8, #9, #10, #11 | [#12](https://github.com/carlosfernandev/Stamp-Go/issues/12) |
| **`STG-13`** | `EP-04-mobile-flows` | `[STG-13] Implementar S04 (Detalle, cálculo 8%, tarjeta prueba y bloqueo offline)` | Paulo | #6, #8, #9, #10, #11, #12 | [#13](https://github.com/carlosfernandev/Stamp-Go/issues/13) |
| **`STG-14`** | `EP-04-mobile-flows` | `[STG-14] Implementar S05 (Mis Tickets y Visor QR qr_flutter 100% offline)` | Angel | #8, #9, #11, #13 | [#14](https://github.com/carlosfernandev/Stamp-Go/issues/14) |
| **`STG-15`** | `EP-04-mobile-flows` | `[STG-15] Implementar S06 (Escáner mobile_scanner offline, D01 y sync)` | Angel | #7, #8, #9, #10, #12 | [#15](https://github.com/carlosfernandev/Stamp-Go/issues/15) |
| **`STG-16`** | `EP-05-qa-entrega` | `[STG-16] Compilar stampgo.apk standalone y validar instalación física (P01)` | Carlos | #1, #11, #12, #13, #14, #15 | [#16](https://github.com/carlosfernandev/Stamp-Go/issues/16) |
| **`STG-17`** | `EP-05-qa-entrega` | `[STG-17] Ejecutar y documentar evidencias P01–P06 y D03` | Paulo | #16 (y #1-#6 levantados) | [#17](https://github.com/carlosfernandev/Stamp-Go/issues/17) |
| **`STG-18`** | `EP-05-qa-entrega` | `[STG-18] Ejecutar y documentar evidencias P07–P10, D01 y D02` | Angel | #16 (y #1-#7 levantados) | [#18](https://github.com/carlosfernandev/Stamp-Go/issues/18) |
| **`STG-19`** | `EP-05-qa-entrega` | `[STG-19] Redactar README.md (14 puntos) y publicar Release v1.0.0 con APK` | Carlos | #16, #17, #18 | [#19](https://github.com/carlosfernandev/Stamp-Go/issues/19) |
| **`STG-20`** | `EP-05-qa-entrega` | `[STG-20] Grabar video (5–8 min, 3 voces) y generar PDF único de entrega` | Carlos | #16, #17, #18, #19 | [#20](https://github.com/carlosfernandev/Stamp-Go/issues/20) |

---

---

---

## Especificación detallada por Issue

### `STG-01` · Configurar `docker-compose.yml` (`stampgo-net`) y `.env.example`
- **Épica:** `EP-01` · **Responsable (`A`):** Carlos · **Requisitos:** `RNF03`, `RNF07` · **Pruebas:** `P02`, `P09`, `P10`
- **Depende de:** Ninguna (inicio paralelo)
- **Rama sugerida:** `chore/stg-01-docker-compose-env-example` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SAD/04-despliegue-observabilidad-y-seguridad.md §4.1–4.2`, `docs/ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md`

## Qué debe cumplir
Levantar con un solo comando el entorno remoto completo de StampGo: base de datos PostgreSQL 16 y API, resolviéndose entre sí por nombre interno sin direcciones IP fijas, más un perfil opcional y efímero solo para compilar la APK en hosts sin SDK local. La plantilla de variables debe servir para reproducir el entorno sin contener ningún secreto real.

## Contratos e invariantes
- Servicios `stampgo-db` y `stampgo-api`; la API solo arranca contra una base sana y el orden de arranque es observable y repetible desde cero.
- Red interna `stampgo-net`: la API alcanza la base por DNS interno en el puerto del servicio, sin IP hardcodeada.
- Perfil `build` opcional y de un solo uso: compila el binario móvil y termina; nunca corre la app como contenedor web en producción.
- `.env.example` documenta cada variable necesaria (base, API, secreto de firma, expiración, nivel de log, origen de la app) con valores de ejemplo no válidos para producción.
- Ningún secreto real, contraseña productiva ni clave de firma puede quedar versionado (RNF07).

## Casos borde a cubrir
- Arranque desde una base vacía y desde una ya inicializada: ambos deben converger sin intervención manual.
- Caída y reinicio del servicio de API: la recuperación (P10) no exige recrear la base ni borrar datos.
- Falta una variable obligatoria: el fallo debe ser evidente al arrancar, no silencioso a media operación.

## Pruebas asociadas
P02 (consumo remoto real), P09 (backend caído con Internet activo: detener la API debe ser un escenario reproducible) y P10 (recuperación sin reinstalar nada).

## Definition of Done
- `docker compose up -d` desde limpio deja base y API sanas y comunicadas por DNS interno.
- `.env.example` completo y sin secretos; el perfil de compilación existe y es opcional.

### `STG-02` · Implementar modelos SQLAlchemy 2.0 y migraciones Alembic
- **Épica:** `EP-01` · **Responsable (`A`):** Carlos · **Requisitos:** `RF04`, `RNF08` · **Pruebas:** `P02`, `P07`, `D02`
- **Depende de:** #1
- **Rama sugerida:** `feat/stg-02-modelos-alembic` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SAD/03-datos-y-contratos.md §3.1`, `docs/ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md`

## Qué debe cumplir
Persistir en PostgreSQL 16, vía migraciones versionadas, las cinco entidades del dominio (usuarios, eventos, pagos simulados, tickets y operaciones de sincronización de check-in) con sus relaciones e invariantes declarativas. Toda regla de negocio numérica o temporalizable debe poder violarse solo rompiendo una restricción, nunca por un registro válido mal formado.

## Contratos e invariantes
- Un correo = una cuenta; un asistente = máximo un ticket por evento; cada token QR es único en todo el sistema.
- Evento gratuito con precio cero y evento pagado con precio mínimo en centavos; cupo emitido nunca supera el aforo ni baja de cero.
- La fecha de corte nunca supera el inicio del evento, y su desplazamiento respecto a la fecha original respeta el margen de ±24 h de la regla dueña.
- Todo monto en centavos enteros: el total de un pago simulado es siempre base más comisión del 8 % (regla y redondeo: fuente dueña en SAD/03 y skill de validación).
- El registro de operaciones de sincronización deduplica por identificador de operación (clave de la idempotencia RF-016).
- Cero columnas para datos de tarjeta real: ni número completo ni código de seguridad se persisten (RN-17). Solo marca de prueba y últimos dígitos simbólicos.

## Casos borde a cubrir
- Migración sobre base vacía y migración repetida (idempotencia del despliegue) sin errores ni pérdida de datos.
- Intentos de violar cada invariante (duplicados, cupo excedido, corte fuera de margen, montos inconsistentes) rechazados por la base.
- Borrado o corte a mitad de migración: el esquema queda en el estado anterior completo, nunca a medias.

## Pruebas asociadas
P02 (los datos reales del consumo remoto persisten), P07 (la sincronización encuentra su registro de deduplicación) y D02 (los montos del pago simulado cuadran al centavo).

## Definition of Done
- La migración inicial aplica y revierte limpiamente sobre PostgreSQL 16 vacío.
- Cada invariante listada queda verificada con un caso que la viola y es rechazado.

### `STG-03` · Configurar núcleo FastAPI (`JWT/bcrypt`, `HTTP 422` y `/health`)
- **Épica:** `EP-01` · **Responsable (`A`):** Paulo · **Requisitos:** `RNF02`, `RNF03`, `RNF07`, `RNF10` · **Pruebas:** `P02`, `P09`, `P10`
- **Depende de:** #1, #2
- **Rama sugerida:** `feat/stg-03-nucleo-fastapi-health-422` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SAD/03-datos-y-contratos.md §3.3`, `docs/SAD/04-despliegue-observabilidad-y-seguridad.md §4.2–4.4`, `.agents/skills/data-validation/SKILL.md`

## Qué debe cumplir
Dejar el núcleo de la API listo para que los tickets siguientes solo agreguen dominio: configuración por entorno, emisión/verificación de sesiones con JWT HS256 y contraseñas con hash robusto, respuesta de salud pública y un único formato de error de validación para toda la API. Los registros operativos correlacionables nunca exponen secretos.

## Contratos e invariantes
- `GET /api/v1/health` público responde 200 solo cuando la API está realmente operativa (es la sonda que el móvil usa para distinguir P09 de P03).
- Toda violación de validación, en cualquier endpoint presente o futuro, responde HTTP 422 con un único sobre de error por campo (formato exacto: SAD/03 §3.3, Ejemplo 3).
- La sesión emitida identifica al usuario y su expiración (72 h por defecto según SAD/04 §4.3); la contraseña jamás se guarda ni se registra en texto plano.
- Logs estructurados correlacionables por petición y sanitizados: prohibidos contraseñas, tokens de sesión, tokens QR completos, números de tarjeta de prueba completos y códigos de seguridad (RNF10).
- Configuración exclusivamente por variables de entorno de la plantilla de STG-01; sin valores productivos quemados en el código.

## Casos borde a cubrir
- Petición mal formada en cualquier campo: 422 por campo, sin filtrar detalles internos ni stack traces al cliente.
- API caída o en timeout con red activa del cliente: el móvil debe clasificarlo como servidor no disponible (P09), no como falta de red (P03).
- Secreto de firma ausente en entorno: arranque detenido y evidente, nunca firma con un valor por defecto inseguro.

## Pruebas asociadas
P02 (base autenticable del consumo remoto), P09 (la sonda de salud es la que permite al móvil decir «servidor no disponible») y P10 (al recuperarse la API, la sonda vuelve a 200 sin reinstalar nada).

## Definition of Done
- La sonda responde 200 en sano y deja de responder visiblemente al detener la API.
- Un payload inválido de demostración devuelve el sobre 422 estándar por campo.
- Revisión de logs de una sesión completa sin ningún dato prohibido.

### `STG-04` · Implementar endpoints `/api/v1/auth/*` y pruebas `pytest`
- **Épica:** `EP-02` · **Responsable (`A`):** Paulo · **Requisitos:** `RF03`, `RF12`, `RF-003`, `RF-005` · **Pruebas:** `P02`, `D03`
- **Depende de:** #2, #3
- **Rama sugerida:** `feat/stg-04-auth-endpoints-pytest` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/03-requisitos-funcionales/B1-base-movil-y-sesion.md (RF-003, RF-005)`, `docs/SAD/03-datos-y-contratos.md §3.3`, `.agents/skills/data-validation/SKILL.md`

## Qué debe cumplir
Registro, inicio y cierre de sesión reales contra la API: una cuenta nueva queda creada con contraseña protegida y sesión emitida; unas credenciales válidas abren sesión; un correo ya registrado se rechaza sin duplicar la cuenta; y el cierre remoto es best-effort porque la limpieza local del móvil ocurre siempre (RF-005).

## Contratos e invariantes
- `POST /api/v1/auth/register` → 201 con perfil y sesión · 409 si el correo ya existe · 422 por campo si la entrada viola la regla dueña.
- `POST /api/v1/auth/login` → 200 con sesión y expiración · 401 credenciales inválidas · 422 entrada mal formada.
- `POST /api/v1/auth/logout` autenticado → 204; su fallo de red nunca impide el borrado local en el cliente.
- Toda regla de formato/longitud de campos se rige por la fuente dueña (SAD/03 y skill de validación: doble validación, cliente y servidor); este ticket no inventa reglas nuevas.
- Ninguna respuesta ni log expone la contraseña ni el hash (RNF10).

## Casos borde a cubrir
- Registro duplicado consecutivo: el segundo intento es 409 y no crea una segunda cuenta ni altera la primera.
- Login con contraseña errada tras un registro correcto: 401 sin emitir sesión.
- Campos vacíos, correo mal formado o contraseña fuera de política: 422 identificado por campo, sin crear cuenta.

## Pruebas asociadas
P02 (la autenticación real es la puerta del consumo remoto) y D03 (el cierre que este ticket expone es la mitad remota del aislamiento multiusuario).

## Definition of Done
- La suite automatizada del backend cubre 201/200/204 y los rechazos 401/409/422 con casos por campo.
- Está prohibido dar por cerrado el ticket con mocks o cuentas sembradas a mano fuera del flujo de registro.

### `STG-05` · Implementar CRUD de eventos, ajuste de corte `±24 h` y `/roster`
- **Épica:** `EP-02` · **Responsable (`A`):** Carlos · **Requisitos:** `RF04`, `RF-006`–`RF-009` · **Pruebas:** `P02`, `P08`
- **Depende de:** #2, #3, #4
- **Rama sugerida:** `feat/stg-05-eventos-corte-roster` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/03-requisitos-funcionales/B2-gestion-eventos-y-padron.md (RF-006 a RF-008)`, `docs/SAD/03-datos-y-contratos.md §3.3`, `.agents/skills/data-validation/SKILL.md`

## Qué debe cumplir
Gestión completa de eventos del organizador: crear eventos gratuitos o pagados fijando su fecha de corte original, listar y ver detalle siempre con el estado recalculado a la hora actual, ajustar la fecha de corte dentro del margen permitido y, llegado el corte, entregar el padrón cerrado completo para operación en puerta sin red.

## Contratos e invariantes
- `GET /api/v1/events` autenticado → 200; un evento cuya hora actual ya alcanzó su corte se devuelve `CUTOFF_CLOSED` aunque nadie lo haya tocado.
- `POST /api/v1/events` → 201 · 422 por campo; al crear, la fecha de corte original y la vigente nacen iguales. Gratuito = precio cero; pagado = precio en centavos sobre el mínimo de la fuente dueña; cupo mínimo 1.
- `GET /api/v1/events/{id}` → 200 con cupos restantes y desglose +8 % cuando pagado · 404 si no existe.
- `PATCH /api/v1/events/{id}/cutoff` solo del creador → 200 · 403 si no es el creador · 422 si el nuevo corte viola la regla ±24 h respecto al original o supera el inicio · 409 si ya hay check-ins registrados.
- `GET /api/v1/events/{id}/roster` solo del creador y solo con el corte cumplido → 200 padrón completo con los datos de puerta de cada ticket · 403 ajeno · 409 antes del corte.
- Todas las fechas viajan en ISO-8601 UTC y todo monto en centavos enteros (fuente dueña SAD/03).

## Casos borde a cubrir
- Ajuste de corte en el borde exacto del margen permitido (aceptado) y un minuto fuera (422 por campo).
- Pedir el padrón un instante antes del corte (409) y en el corte (200): la transición es por hora actual, no por un botón manual.
- Organizador ajeno intentando ajustar el corte o descargar el padrón: 403 sin filtrar contenido.
- Evento que se llena o vence: pasa a no emitir, pero su padrón sigue descargable por su creador.

## Pruebas asociadas
P02 (eventos y padrón reales consumidos por el móvil) y P08 (un ajuste de corte hecho en servidor se refleja al refrescar el móvil).

## Definition of Done
- La suite automatizada cubre creación FREE/PAID, recálculo automático de CUTOFF_CLOSED, ajuste fuera de margen y padrón completo post-corte.
- Ningún caso de éxito depende de sembrar datos fuera de los contratos.

### `STG-06` · Implementar emisión gratuita, pago simulado `+8%` y `qr_token` 256-bit
- **Épica:** `EP-02` · **Responsable (`A`):** Paulo · **Requisitos:** `RF04`, `RF-010`, `RF-011`, `RNF07` · **Pruebas:** `P02`, `D02`
- **Depende de:** #2, #3, #4, #5
- **Rama sugerida:** `feat/stg-06-tickets-pago-simulado-qr` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/03-requisitos-funcionales/B3-catalogo-pagos-y-tickets-qr.md (RF-010, RF-011)`, `docs/SAD/03-datos-y-contratos.md §3.3–3.4`, `docs/ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md`, `.agents/skills/data-validation/SKILL.md`

## Qué debe cumplir
Emisión de tickets con autoridad de servidor: gratuita en eventos abiertos sin costo y con pago simulado del 8 % en eventos pagados, usando solo los perfiles deterministas de tarjeta de prueba de la fuente dueña. Solo una aprobación crea el ticket; todo rechazo deja cupo, emisión y saldos intactos. El token QR nace en servidor con 256 bits de entropía criptográfica y jamás puede adivinarse.

## Contratos e invariantes
- `POST /api/v1/events/{id}/tickets/free` → 201 en evento gratuito y abierto · 409 si está cerrado, sin cupo o el asistente ya tiene ticket · 422 entrada inválida.
- `POST /api/v1/events/{id}/tickets/purchase` → 201 solo si el perfil de prueba aprueba, con pago registrado en centavos enteros (base, comisión 8 % y total según la regla dueña, sin redondeos flotantes) · 402 si el perfil de prueba rechaza · 409 en los mismos supuestos de cierre/cupo/duplicado · 422 número fuera del catálogo de prueba.
- `GET /api/v1/tickets/me` → 200 solo con los tickets confirmados del usuario autenticado (RF-012).
- Un ticket máximo por asistente y evento, y emisión transaccionalmente segura bajo concurrencia: dos compras simultáneas por el último cupo producen exactamente un ticket.
- El ticket emitido nace ISSUED, con su payload QR v:1 (evento, ticket y secreto opaco) y código corto legible; nada de datos de tarjeta real se persiste ni se registra (RN-17).

## Casos borde a cubrir
- Tarjeta de prueba de rechazo: 402, sin ticket y cupo intacto, lista para reintentar con otra (escenario D02).
- Número real o inventado fuera del catálogo: 422 aunque «parezca» una tarjeta válida.
- Doble compra del mismo asistente, compra tras el corte o sin cupo: 409 sin crear pago aprobado ni ticket.
- El total esperado por el cliente no coincide con el calculado en servidor: manda el cálculo del servidor o se rechaza, nunca se acepta el del cliente.

## Pruebas asociadas
P02 (adquisición real gratuita y pagada) y D02 (comisión exacta al centavo y rechazo sin ticket ni descuento de cupo).

## Definition of Done
- La suite automatizada verifica la comisión entera en bordes de redondeo, la unicidad asistente-evento y la atomicidad cupo/ticket/pago.
- Ninguna aprobación puede emitirse sin pasar por la evaluación del perfil de prueba en servidor.

### `STG-07` · Implementar `POST /api/v1/events/{id}/checkins/sync` idempotente
- **Épica:** `EP-02` · **Responsable (`A`):** Angel · **Requisitos:** `RF09`, `RF-016`, `RNF08` · **Pruebas:** `P07`, `P10`
- **Depende de:** #2, #3, #4, #5
- **Rama sugerida:** `feat/stg-07-checkins-sync-idempotente` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/03-requisitos-funcionales/B4-checkin-offline-resiliencia-y-sync.md (RF-016)`, `docs/SAD/02-flujos-offline-y-resiliencia.md §2.1, §2.3 y §2.4`, `docs/ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md`

## Qué debe cumplir
Reconciliar en servidor, de forma idempotente y en una sola operación, el lote de ingresos capturados en puerta sin red: reenviar el mismo lote N veces produce exactamente el mismo resultado que enviarlo una — cada ticket pasa a USED una única vez conservando la hora del primer ingreso, y los duplicados se reportan como ya procesados en vez de fallar.

## Contratos e invariantes
- `POST /api/v1/events/{id}/checkins/sync` → 200 lote reconciliado · 403 solo el creador del evento puede sincronizar · 422 lote mal formado.
- La respuesta distingue por registro: aplicados en esta vez, ya procesados en una entrega anterior, y rechazados con su motivo — el cliente usa eso para vaciar su cola sin adivinar.
- La deduplicación es por identificador de operación del cliente (contrato SAD/03 §3.3, Ejemplo 2) y por la transición monotónica ISSUED → USED: el primer `checkedInAt` gana siempre.
- Un registro inválido (ticket ajeno, token que no corresponde, hora mal formada) se rechaza individualmente sin invalidar los registros válidos del lote ni dejar mutaciones parciales silenciosas.
- La operación es segura ante reintentos tras microcortes de red (P07/P10): repetir nunca duplica ingresos ni mueve la hora original.

## Casos borde a cubrir
- Mismo lote dos y tres veces: la segunda entrega reporta todo como ya procesado y la base no cambia (verificable por conteo).
- Lote mezclado válido + ajeno + mal formado: los válidos se aplican, los demás se reportan rechazados con motivo.
- Organizador ajeno sincronizando: 403 y cero mutaciones.
- Primer ingreso offline a las 21:14 sincronizado tarde: en servidor consta 21:14, no la hora de sincronización.

## Pruebas asociadas
P07 (la cola PENDING_SYNC se vacía al reconectar) y P10 (la recuperación del backend procesa pendientes sin reinstalar ni reloguear).

## Definition of Done
- La suite automatizada envía el mismo lote repetido y prueba el lote mixto, verificando estado final y horas preservadas.
- El contrato de respuesta (aplicados / ya procesados / rechazados) queda cubierto caso por caso.

### `STG-08` · Inicializar proyecto Flutter 3 en 4 capas (`go_router`, `dio`, tokens)
- **Épica:** `EP-03` · **Responsable (`A`):** Carlos · **Requisitos:** `RF02`, `RNF04`, `RNF05`, `RNF06` · **Pruebas:** `P01`, `P04`
- **Depende de:** Ninguna (inicio paralelo)
- **Rama sugerida:** `feat/stg-08-flutter-4-capas-base` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/ADR/ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md`, `.agents/skills/mobile-offline-architecture/SKILL.md`, `.agents/skills/mobile-ui-design/SKILL.md + references/screen-specs.md`, `docs/prototipo/index.html`

## Qué debe cumplir
La base navegable de la app: proyecto Flutter 3 en 4 capas estrictas con las seis pantallas S01–S06 alcanzables por navegación, tiempos de espera finitos en toda comunicación remota, dirección del servidor configurable al compilar (sin IPs quemadas) y el sistema de diseño con la paleta pura ciruela/hielo ya aprobada. Este ticket no implementa flujos: deja el esqueleto sobre el que STG-09 a STG-15 construyen sin romper capas.

## Contratos e invariantes
- Separación de capas observable: ninguna pantalla invoca red ni persistencia directamente; toda comunicación y almacenamiento pasa por las capas de dominio/repositorio (RNF04).
- Las 6 rutas existen y retornan a inicio sin calleones; el arranque en frío muestra S01 o la sesión vigente según STG-11, nunca una pantalla en blanco (P04).
- Timeouts finitos obligatorios: sonda de conectividad ≤ 4 s y transacciones ≤ 8 s (regla dueña SAD/02; la espera nunca congela la navegación, RNF06).
- Paleta pura de marca (fuente `docs/wireframes/Tecnología-Ciruela-Gris-Hielo/HEX.txt`): ciruela oscura `#2F0C24`, ciruela `#592046`, gris hielo `#BFC6CF`, hielo `#E9EDF2`, blanco `#FFFFFF` — consumida solo como tokens semánticos, con contraste AA y objetivo táctil ≥ 48 dp definidos desde el inicio (skill de UI móvil).
- La dirección del servidor se inyecta al compilar; cambiar de entorno no requiere tocar código.

## Casos borde a cubrir
- Compilar apuntando a un servidor inexistente: la app arranca igual y clasifica el fallo (la clasificación visible llega en STG-10); nunca cuelga esperando.
- Rotación de pantalla y teclado abierto: el contenido de cada pantalla base no se desborda ni pierde su acción primaria.

## Pruebas asociadas
P01 (la app instalada muestra S01 con todos sus recursos locales) y P04 (arranque en frío sin depender del servidor).

## Definition of Done
- Análisis estático limpio y navegación completa S01–S06 demostrada con marcadores visuales.
- Revisión de capas: cero acceso directo a red/persistencia desde la capa de presentación.

### `STG-09` · Implementar `sqflite` (`stampgo_local.db`) y `flutter_secure_storage`
- **Épica:** `EP-03` · **Responsable (`A`):** Angel · **Requisitos:** `RF05`, `RF06`, `RF12`, `RNF07`, `RNF08` · **Pruebas:** `P04`, `P05`, `D03`
- **Depende de:** #8
- **Rama sugerida:** `feat/stg-09-persistencia-local-keystore` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md`, `docs/SAD/03-datos-y-contratos.md §3.2`, `.agents/skills/mobile-offline-architecture/SKILL.md`

## Qué debe cumplir
La persistencia local que hace posible todo lo offline: catálogo cacheado, tickets propios, padrón cerrado, cola de sincronización pendiente y metadatos de última sincronización guardados en disco de forma atómica; la sesión cifrada solo en el almacenamiento seguro del sistema; y la purga completa al cerrar sesión. Ninguna escritura local puede dejar la instantánea anterior a medias.

## Contratos e invariantes
- Esquema local equivalente al de la fuente dueña (SAD/03 §3.2): eventos cacheados, tickets propios, entradas del padrón, cola de check-ins con su estado y metadatos de sincronización.
- La validación en puerta contra el padrón es instantánea incluso con miles de filas: existe como mucho una entrada por token y evento, y la búsqueda es por ese par exacto.
- Toda escritura de sincronización/descarga es atómica: si se corta a mitad (proceso muerto, error de parseo, red caída), sobrevive la instantánea anterior completa con su sello de última sincronización real (RNF08).
- Solo la sesión (token, identidad, expiración) vive en almacenamiento seguro del sistema operativo; nunca en preferencias planas ni junto a los datos del dominio. Sin datos sensibles en claro en disco.
- Al cerrar sesión: se borra la sesión segura y todo dato privado del usuario anterior; si había ingresos PENDING_SYNC sin confirmar, se advierte el conteo exacto antes de purgar (RF-005, D03).

## Casos borde a cubrir
- Descarga interrumpida al 90 %: al reabrir, se ve la instantánea vieja íntegra, no una mezcla vieja/nueva.
- Cerrar sesión con pendientes y volver a entrar con otro usuario: el segundo no ve QR, padrones ni contadores del primero (D03).
- Arranque en frío con sesión vigente sin red: los datos locales están completos sin tocar el servidor (P04/P05).

## Pruebas asociadas
P04 (arranque en frío offline), P05 (consulta local offline) y D03 (aislamiento multiusuario tras logout).

## Definition of Done
- Pruebas automatizadas de atomicidad ante fallo simulado a mitad de escritura y de purga total al cerrar sesión.
- Ningún dato privado sobrevive a un logout ni se filtra al siguiente usuario.

### `STG-10` · Implementar `ConnectivityProbe` dual, banner global y `lastSyncedAt`
- **Épica:** `EP-03` · **Responsable (`A`):** Angel · **Requisitos:** `RF08`, `RF10`, `RF-014`, `RNF02` · **Pruebas:** `P03`, `P09`, `P10`
- **Depende de:** #8 (y #3 para pruebas)
- **Rama sugerida:** `feat/stg-10-sonda-conectividad-banner` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SAD/02-flujos-offline-y-resiliencia.md §2.1 y §2.4`, `.agents/skills/mobile-offline-architecture/SKILL.md`, `.agents/skills/mobile-ui-design/SKILL.md`

## Qué debe cumplir
La sonda dual de conectividad con su banner global: el móvil debe distinguir siempre tres mundos — en línea con servidor sano, sin red en el teléfono (modo avión) y con red pero servidor caído o en timeout — y mostrar en S02–S06, de forma no bloqueante, ese estado junto con la fecha/hora de última actualización. Cambiar de mundo nunca congela ni cierra la app.

## Contratos e invariantes
- Tres estados mutuamente excluyentes y observables: ONLINE, OFFLINE_NO_NETWORK (sin interfaz de red) y REMOTE_UNAVAILABLE (hay red, pero la sonda al servidor falla, expira o devuelve 5xx).
- Tiempos finitos de la fuente dueña: la sonda no espera más del límite corto y las operaciones no más del largo (SAD/02 §2.4); al vencer, la UI se libera con el estado degradado correcto.
- Banner visible en S02–S06 con ícono + texto (nunca solo color, contraste AA): «Sin conexión — Modo local» ≠ «Servidor no disponible».
- Sello de última actualización visible y tabular en las vistas con datos; solo avanza tras una sincronización real exitosa, nunca por un intento fallido.
- La detección reacciona sola a cambios de red y a la recuperación del servidor (P10), sin exigir reiniciar la app.

## Casos borde a cubrir
- Modo avión a mitad de una carga remota: la carga termina, el banner dice sin red, y los datos locales siguen navegables (P03).
- Wi-Fi activo con la API detenida (P09): el banner dice servidor no disponible, jamás «sin conexión», y S05/S06 siguen operando.
- Servidor que vuelve (P10): el estado retorna a en línea y el sello avanza solo tras refrescar de verdad.

## Pruebas asociadas
P03 (modo avión), P09 (caída del backend con Internet activo) y P10 (recuperación sin reinstalar).

## Definition of Done
- Pruebas de widget/transición que prueban P03 y P09 como estados visuales distintos.
- Ninguna espera de red deja la interfaz bloqueada más allá de los límites finitos.

### `STG-11` · Implementar `S01` (Auth/Registro, `RF-015` y arranque en frío offline)
- **Épica:** `EP-03` · **Responsable (`A`):** Paulo · **Requisitos:** `RF03`, `RF06`, `RF11`, `RF-003`, `RF-004` · **Pruebas:** `P02`, `P04`, `P06`
- **Depende de:** #4, #8, #9, #10
- **Rama sugerida:** `feat/stg-11-s01-acceso-sesion` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/03-requisitos-funcionales/B1-base-movil-y-sesion.md (RF-003 a RF-005)`, `docs/SAD/03-datos-y-contratos.md §3.3`, `.agents/skills/data-validation/SKILL.md y .agents/skills/mobile-ui-design/SKILL.md`, `docs/prototipo/index.html (pantalla S01)`

## Qué debe cumplir
La pantalla de acceso: registro e inicio de sesión con validación en línea por campo y mapeo de los errores del servidor al campo exacto sin borrar lo escrito; arranque en frío que restaura la sesión vigente sin red; y degradación controlada que impide autenticar por primera vez sin servidor, sin fingir éxito (RF-015).

## Contratos e invariantes
- Login/Registro con validación preventiva en cliente y autoritativa en servidor (doble validación de la fuente dueña); errores 422 por campo, 401 credenciales inválidas y 409 correo duplicado visibles en su campo.
- Sin red o sin servidor: el alta de sesión nueva se bloquea con aviso claro de que requiere confirmación del servidor; cero cuentas «creadas» solo en local.
- Con sesión vigente no expirada en almacenamiento seguro, el arranque en frío sin red entra directo a la zona autenticada (≤ 2 s, P04) con S02/S05 operativos; una sesión expirada no se restaura.
- Cierre de sesión disponible desde S01/sesión activa: siempre limpia lo local (STG-09) aunque el servidor no responda.
- Ergonomía del skill de UI: objetivos ≥ 48 dp, desplazamiento ante teclado, estados loading/empty/error-degraded observables además del ready.

## Casos borde a cubrir
- Registro offline como primer uso: bloqueo explicado, sin pantalla de éxito falsa (P06).
- Error 422 del servidor con el formulario ya llenado: el texto del usuario permanece y solo se marca el campo señalado.
- Matar la app en modo avión y reabrirla: la sesión vigente sigue abierta (P04); con la sesión expirada a propósito, vuelve a S01.

## Pruebas asociadas
P02 (autenticación real), P04 (arranque en frío offline con sesión) y P06 (degradación en escritura remota).

## Definition of Done
- Pruebas automatizadas de login/registro, bloqueo offline y restauración en frío.
- Ningún camino de esta pantalla confirma una identidad sin respuesta del servidor.

### `STG-12` · Implementar `S02` (Eventos) y `S03` (Crear/Corte/Padrón)
- **Épica:** `EP-04` · **Responsable (`A`):** Carlos · **Requisitos:** `RF04`, `RF07`, `RF-006`–`RF-009` · **Pruebas:** `P02`, `P05`, `P08`
- **Depende de:** #5, #8, #9, #10, #11
- **Rama sugerida:** `feat/stg-12-s02-s03-eventos-padron` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/03-requisitos-funcionales/B2-gestion-eventos-y-padron.md (RF-006 a RF-008) y B3…/B3-catalogo-pagos-y-tickets-qr.md (RF-009)`, `docs/SAD/03-datos-y-contratos.md §3.3`, `.agents/skills/data-validation/SKILL.md y .agents/skills/mobile-ui-design/SKILL.md`, `docs/prototipo/index.html (pantallas S02 y S03)`

## Qué debe cumplir
Las dos caras del organizador y del asistente en el catálogo: S02 para explorar eventos y ver los propios — en línea refresca y persiste, sin red lee la instantánea con su sello — y S03 para crear eventos, ajustar su corte dentro del margen y descargar el padrón cerrado que habilita la puerta offline. Toda escritura sin servidor se degrada de forma controlada (RF-015).

## Contratos e invariantes
- S02: pestañas Explorar / Organizados por mí y buscador; cada tarjeta muestra precio (Gratis o monto en centavos formateado) y estado OPEN/CUTOFF_CLOSED recalculado; sin servidor se navega la caché completa con banner y `lastSyncedAt` (RF-014).
- Un refresco fallido conserva la instantánea anterior íntegra y su sello real; un refresco exitoso actualiza lo visible y persiste el cambio (P08).
- S03 crear: reglas de la fuente dueña (gratuito precio cero, pagado sobre el mínimo, cupo ≥ 1, corte ≤ inicio y futuro) validadas en cliente y servidor, con 422 mapeado por campo y sin perder lo digitado.
- S03 ajustar corte: solo el creador, margen ±24 h respecto al original y nunca tras el inicio; fuera de regla se explica por campo (422) o por conflicto (409 con check-ins ya iniciados).
- S03 descargar padrón: solo el creador y solo tras cumplirse el corte; la descarga es atómica — si falla, la app no queda con un padrón parcial (STG-09).
- Sin servidor: crear, ajustar y la descarga inicial del padrón se bloquean con causa real; consultar un padrón ya descargado sigue funcionando offline.

## Casos borde a cubrir
- Evento creado en otra sesión aparece al refrescar en S02 y persiste tras volver al modo avión (P08).
- Intentar crear/descargar en modo avión: degradación controlada sin éxitos falsos (P06).
- Descargar el padrón antes del corte o con otra cuenta: el servidor lo rechaza (409/403) y la UI lo explica sin filtrar datos.

## Pruebas asociadas
P02 (consumo remoto real de eventos y padrón), P05 (navegación y consulta offline en S02/S03) y P08 (cambio en servidor reflejado al refrescar).

## Definition of Done
- Pruebas que recorren S02 en línea→offline→refresco y S03 crear/ajustar/descargar con sus rechazos.
- La descarga del padrón queda demostrada como todo-o-nada.

### `STG-13` · Implementar `S04` (Detalle, cálculo `8%`, tarjeta prueba y bloqueo offline)
- **Épica:** `EP-04` · **Responsable (`A`):** Paulo · **Requisitos:** `RF04`, `RF11`, `RF-010`, `RF-011`, `RF-015` · **Pruebas:** `P02`, `P06`, `D02`
- **Depende de:** #6, #8, #9, #10, #11, #12
- **Rama sugerida:** `feat/stg-13-s04-pago-simulado` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/03-requisitos-funcionales/B3-catalogo-pagos-y-tickets-qr.md (RF-009 a RF-011)`, `docs/ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md`, `.agents/skills/data-validation/SKILL.md y .agents/skills/mobile-ui-design/SKILL.md`

## Qué debe cumplir
El detalle del evento y la única puerta de emisión: lectura del detalle cacheado sin red, desglose visible en centavos enteros de base + comisión 8 % = total, aviso permanente de entorno simulado, perfiles de tarjeta de prueba de la fuente dueña y bloqueo total de emisión gratuita o pagada sin confirmación del servidor — ni un solo QR falso (RF-015).

## Contratos e invariantes
- Detalle legible offline desde caché con su estado OPEN/CUTOFF_CLOSED y cupos; en CUTOFF_CLOSED o sin cupo, la acción de emitir desaparece o se rechaza con causa (409 del servidor espejado en UI).
- El desglose se muestra siempre antes de pagar, en números tabulares y centavos enteros, idéntico al que el servidor cobrará (regla dueña SAD/03 §3.4 y skill de validación; este ticket no redefine el redondeo).
- Aviso destacado obligatorio: «Entorno de pago simulado — No ingresar tarjetas reales». Solo se aceptan los perfiles de prueba documentados; cualquier otro número es 422 y un perfil de rechazo es 402 sin ticket (D02).
- Emisión gratuita y pago simulado exigen servidor sano: sin red o con backend caído se bloquean con la causa real y no se crea ningún registro local confirmado (P06/P09).
- La aprobación (201) persiste el ticket localmente de inmediato para que S05 lo muestre offline; el rechazo deja la pantalla lista para reintentar sin perder el contexto del evento.

## Casos borde a cubrir
- Modo avión en S04 intentando pagar: bloqueo explicado y cero QR en S05 (P06).
- Tarjeta de prueba de rechazo y luego de aprobación sobre el mismo evento pagado: el desglose exhibido coincide al centavo con lo confirmado (D02).
- Evento que vence su corte con S04 abierto: al intentar emitir, el servidor rechaza y la UI lo refleja sin insistir.

## Pruebas asociadas
P02 (adquisición real desde S04 con su QR en S05), P06 (degradación sin red) y D02 (comisión exacta y rechazo de tarjeta de prueba).

## Definition of Done
- Pruebas del flujo completo: detalle cacheado, desglose, bloqueo offline, rechazo 402 y aprobación 201 con persistencia local.
- En ningún estado de red-server caído aparece un ticket no confirmado por el servidor.

### `STG-14` · Implementar `S05` (Mis Tickets y Visor QR `qr_flutter` 100% offline)
- **Épica:** `EP-04` · **Responsable (`A`):** Angel · **Requisitos:** `RF05`, `RF07`, `RF-012`, `RNF01`, `RNF05` · **Pruebas:** `P04`, `P05`
- **Depende de:** #8, #9, #11, #13
- **Rama sugerida:** `feat/stg-14-s05-visor-qr-offline` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/03-requisitos-funcionales/B3-catalogo-pagos-y-tickets-qr.md (RF-012)`, `docs/SRS/03-requisitos-funcionales/B1-base-movil-y-sesion.md (RF-004)`, `.agents/skills/mobile-ui-design/SKILL.md`, `docs/prototipo/index.html (pantalla S05)`

## Qué debe cumplir
Mis Tickets y el visor QR 100 % local: el asistente ve solo sus tickets confirmados, abre el detalle de cualquiera y presenta su código QR para puerta en modo avión, con tema oscuro del sistema o tras un arranque en frío — todo leído desde disco, sin una sola llamada de red en este camino.

## Contratos e invariantes
- La lista proviene de los tickets propios persistidos (solo confirmados por servidor); nunca incluye tickets de otro usuario del mismo teléfono (D03).
- El QR codifica el payload v:1 de la fuente dueña (evento, ticket y secreto opaco) y se renderiza sobre lienzo blanco de alto contraste con zona silenciosa ≥ 4 módulos, legible en puerta con baja luz aunque el resto de la app use tema oscuro.
- Junto al QR va siempre el código corto legible de respaldo y el estado visible del ticket (ISSUED/USED según la fuente local).
- El visor funciona con los tres estados de conectividad y tras matar/reabrir la app (P04/P05): ningún render depende de refrescar antes.
- Ergonomía del skill de UI: objetivo principal ≥ 48 dp, sin desbordes a 360 dp y etiquetas accesibles en las acciones del visor.

## Casos borde a cubrir
- Modo avión + cierre total + reapertura: el QR sigue visible y escaneable en S06 (P04/P05, abc de D01).
- Sistema en tema oscuro: el lienzo del QR permanece claro y con contraste óptico pleno.
- Cuenta distinta en el mismo teléfono: ningún QR del usuario anterior es visible (D03).

## Pruebas asociadas
P04 (el QR sobrevive al arranque en frío offline) y P05 (operación local completa en S05).

## Definition of Done
- Prueba en modo avión con tema oscuro que renderiza el visor desde disco.
- Verificación cruzada con STG-15: el QR exhibido en S05 es aceptado en S06 contra el padrón.

### `STG-15` · Implementar `S06` (Escáner `mobile_scanner` offline, `D01` y sync `PENDING_SYNC`)
- **Épica:** `EP-04` · **Responsable (`A`):** Angel · **Requisitos:** `RF09`, `RF-013`, `RF-016`, `RNF01`, `RNF08` · **Pruebas:** `P03`, `P05`, `P07`, `D01`
- **Depende de:** #7, #8, #9, #10, #12
- **Rama sugerida:** `feat/stg-15-s06-escaner-checkin` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/03-requisitos-funcionales/B4-checkin-offline-resiliencia-y-sync.md (RF-013, RF-014, RF-016)`, `docs/SAD/02-flujos-offline-y-resiliencia.md §2.3–2.4`, `.agents/skills/data-validation/SKILL.md (payload QR como entrada no confiable) y .agents/skills/mobile-offline-architecture/SKILL.md`, `docs/prototipo/index.html (pantalla S06)`

## Qué debe cumplir
El escáner de puerta offline: contra el padrón ya descargado, cada lectura de cámara se valida en local y produce un veredicto inmediato — ingreso válido que invalida el ticket al instante y lo encola para sincronizar, duplicado que se rechaza con la hora del primer ingreso, o inválido/ajeno que se rechaza sin tocar disco. Al volver la conectividad, la cola se reconcilia con el contrato idempotente de STG-07.

## Contratos e invariantes
- Requisito previo observable: sin padrón descargado para el evento, S06 no opera como si lo tuviera — lo informa y no inventa veredictos.
- Toda cadena leída de cámara es entrada no confiable: estructura, versión v:1, correspondencia de evento y formato del secreto se validan antes de consultar el padrón (reglas y límites: fuente dueña en el skill de validación); lo malformado o ajeno se clasifica TICKET INVÁLIDO sin excepción visible ni escritura.
- Primer escaneo válido: en una sola transacción local el ticket pasa ISSUED → USED conservando su hora de ingreso y entra a la cola PENDING_SYNC; los contadores Ingresados y Pendientes se actualizan en vivo.
- Segundo escaneo del mismo QR — incluso tras cerrar y reabrir la app: TICKET YA UTILIZADO mostrando la hora del primer ingreso, sin cerrar la cámara para el siguiente asistente (D01).
- En ONLINE, la sincronización del lote vacía la cola (PENDING_SYNC → SYNCED) y refresca el sello de última sincronización; en OFFLINE_NO_NETWORK o REMOTE_UNAVAILABLE la cola simplemente persiste (P07/P10).

## Casos borde a cubrir
- Escaneo válido en modo avión, muerte de la app y reapertura: el ticket sigue USED y el duplicado sigue rechazado (P03/P04/D01).
- QR de otro evento y QR corrupto/ilegible: rechazo INVÁLIDO con contador y padrón intactos.
- Reconectar con el servidor caído (P09) y luego levantarlo (P10): la cola sobrevive a ambos y converge sin reinstalar ni perder ingresos.

## Pruebas asociadas
P03 (operación en modo avión), P05 (escaneo offline persistido), P07 (sincronización al reconectar) y D01 (duplicado e inválido en puerta).

## Definition of Done
- Ciclo completo demostrado: válido offline → reinicio → duplicado rechazado → inválido rechazado → reconexión con SYNCED.
- Ningún veredicto depende de la red ni consume cupo/ticket fuera del padrón descargado.

### `STG-16` · Compilar `stampgo.apk` standalone y validar instalación física (`P01`)
- **Épica:** `EP-05` · **Responsable (`A`):** Carlos · **Requisitos:** `RF01`, `RNF09`, `RNF11` · **Pruebas:** `P01`, `P04`
- **Depende de:** #1, #11, #12, #13, #14, #15
- **Rama sugerida:** `chore/stg-16-apk-standalone-p01` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SAD/04-despliegue-observabilidad-y-seguridad.md §4.1–4.3`, `docs/ADR/ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md`, `docs/SRS/05-plan-de-pruebas.md (P01, P04)`

## Qué debe cumplir
El artefacto entregable: `stampgo.apk` release, autónoma e instalable en un Android físico sin IDE, sin servidor de desarrollo conectado por cable y sin frameworks de desarrollo en tiempo de ejecución. La dirección del servidor público viaja inyectada al compilar (HTTPS en despliegue público; LAN solo para pruebas locales), nunca quemada como IP en el código.

## Contratos e invariantes
- La APK se instala, pide el permiso de cámara cuando S06 lo necesita, muestra ícono/etiqueta propios y arranca en S01 con todos sus recursos locales (P01).
- La compilación es reproducible por la vía local o por el perfil efímero del builder (STG-01); el binario resultante no depende de ningún proceso de desarrollo vivo.
- Sin cable USB de depuración, sin bundler y sin recargar en caliente: el flujo completo S01→S05 en modo avión funciona igual que instalado desde cero (P04 como primer humo).
- Ningún secreto, clave de firma ni archivo de entorno real forma parte del artefacto versionado (RNF07); las claves de firma quedan fuera de git.
- El binario se obtiene por el canal de Release del repo (su publicación formal cierra en STG-19).

## Casos borde a cubrir
- Instalación limpia en un teléfono sin la app previa y con Wi-Fi apagado desde el primer arranque: llega a S01 sin pantallas blancas.
- Recompilación desde cero en un host sin Android Studio local, vía perfil efímero: mismo resultado instalable.

## Pruebas asociadas
P01 (instalación autónoma) y P04 (primer arranque en frío offline sobre el binario real).

## Definition of Done
- `stampgo.apk` release instalada y ejecutando en Android físico, sin asistencia de IDE.
- El procedimiento de compilación repetible queda documentado en el propio cambio, solo con comandos verificados (nada de pasos inventados).

### `STG-17` · Ejecutar y documentar evidencias `P01`–`P06` y `D03`
- **Épica:** `EP-05` · **Responsable (`A`):** Paulo · **Requisitos:** `RF01`–`RF12`, `RNF01`, `RNF02`, `RNF11` · **Pruebas:** `P01`–`P06`, `D03`
- **Depende de:** #16 (y #1-#6 levantados)
- **Rama sugerida:** `test/stg-17-evidencias-p01-p06-d03` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/05-plan-de-pruebas.md §5.1–5.3`, `.agents/skills/mobile-offline-architecture/SKILL.md`

## Qué debe cumplir
La evidencia auditable de la primera mitad del protocolo: ejecutar P01–P06 y D03 sobre la APK instalada en Android físico contra el backend real, y dejar en `docs/evidencias/` por cada prueba pasos reproducibles, capturas o fragmentos con marca temporal, estado observado en la interfaz, logs sanitizados y la verificación del estado persistido cuando aplique. Cada prueba parte de cuentas/eventos semilla identificables para que cupos y contadores sean auditables sin ambigüedad.

## Contratos e invariantes
- P01 instalación autónoma y P02 consumo remoto real (autenticación, eventos, ticket con QR en S05 y padrón post-corte en S03) evidenciados de punta a punta.
- P03 modo avión y P04 arranque en frío offline registrados como escenarios separados, con la sesión y los datos restaurados desde disco.
- P05 navegación/lectura offline S02–S06 y P06 degradación controlada sin éxito falso, con el antes/después observable en pantalla.
- D03 logout con purga y login con un segundo usuario en el mismo teléfono, demostrando que ningún QR ni padrón del primero queda accesible.
- Todo log adjunto cumple la sanitización RNF10 de STG-03: sin contraseñas, tokens completos, PAN ni CVV de prueba.
- El procedimiento de detención/recuperación de servicios para P09/P10 pertenece a STG-18; este ticket no lo anticipa ni lo suplanta.

## Casos borde a cubrir
- Una prueba que no puede reproducirse desde su bitácora se repite antes de cerrar, no se documenta como aprobada.
- Evidencia sobre emulador o navegador no sustituye al dispositivo físico exigido por el plan de pruebas.

## Pruebas asociadas
P01–P06 completas y D03, con su trazabilidad al plan de pruebas §5.3.

## Definition of Done
- `docs/evidencias/` contiene, por prueba, pasos, evidencia visual, estado observado y verificación de persistencia cuando corresponda.
- Un tercero puede repetir cada escenario desde la bitácora y obtener el mismo resultado esperado.

### `STG-18` · Ejecutar y documentar evidencias `P07`–`P10`, `D01` y `D02`
- **Épica:** `EP-05` · **Responsable (`A`):** Angel · **Requisitos:** `RF04`, `RF08`–`RF11`, `RNF02`, `RNF08` · **Pruebas:** `P07`–`P10`, `D01`, `D02`
- **Depende de:** #16 (y #1-#7 levantados)
- **Rama sugerida:** `test/stg-18-evidencias-p07-p10-d01-d02` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/05-plan-de-pruebas.md §5.1–5.3`, `docs/SAD/04-despliegue-observabilidad-y-seguridad.md §4.5`

## Qué debe cumplir
La evidencia auditable de resiliencia: sincronización al reconectar, propagación de cambios del servidor, caída del backend con Internet activo y su recuperación sin reinstalar, rechazo de QR duplicado/inválido en puerta y comisión exacta con rechazo de tarjeta de prueba. Todo sobre la APK instalada en Android físico con el entorno real levantado, dejando consultas y logs que prueben la convergencia de estados.

## Contratos e invariantes
- P07: ingresos en PENDING_SYNC pasan a SYNCED al volver la red, con verificación en la base remota de una sola fila USED por ticket y su hora original preservada.
- P08: un cambio hecho en servidor (evento nuevo, ajuste de corte dentro del margen o nuevo inscrito) se ve en el móvil al refrescar y sobrevive a un nuevo modo avión.
- P09/P10: con red del teléfono activa, detener la API produce el estado servidor-no-disponible sin congelar la app ni perder S02/S05/S06 locales; al reiniciarla, un refrescar/sincronizar desde la app ya abierta recupera sin reinstalar, borrar almacenamiento ni reloguear.
- D01: segundo escaneo offline del mismo QR rechazado con la hora del primer ingreso — incluso tras matar y reabrir la app — y QR ajeno rechazado como inválido.
- D02: sobre un evento pagado de ejemplo del plan de pruebas, desglose exhibido = cobrado al centavo; tarjeta de rechazo sin QR ni cupo descontado, tarjeta de aprobación con ticket y token únicos.
- Cada evidencia distingue explícitamente P03 (sin red) de P09 (red sí, servidor no), como exige el plan de pruebas.

## Casos borde a cubrir
- Si la sincronización requiere reinstalar o reloguear, la prueba se registra como fallida y vuelve al ticket dueño (STG-07/STG-10/STG-15), no se maquilla en la evidencia.
- Logs y consultas adjuntas pasan la sanitización RNF10 antes de publicarse.

## Pruebas asociadas
P07–P10 completas, D01 y D02, con su trazabilidad al plan de pruebas §5.3.

## Definition of Done
- `docs/evidencias/` permite reconstruir la convergencia PENDING_SYNC → SYNCED y la caída/recuperación del backend paso a paso.
- D01 y D02 quedan demostrados en video o capturas secuenciadas, no solo afirmados.

### `STG-19` · Redactar `README.md` (14 puntos) y publicar Release `v1.0.0` con APK
- **Épica:** `EP-05` · **Responsable (`A`):** Carlos · **Requisitos:** `RNF09`, `RNF10` · **Pruebas:** `P01`–`P10`
- **Depende de:** #16, #17, #18
- **Rama sugerida:** `docs/stg-19-readme-release-v1` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/06-entregables-y-rubrica.md`, `INDICACIONES-RETO/parte4.md`, `docs/SRS/05-plan-de-pruebas.md §5.3`

## Qué debe cumplir
El README raíz orientado a evaluador: cubre los 14 puntos obligatorios del reto (qué es StampGo, stack y arquitectura, cómo levantar el entorno, cómo compilar e instalar la APK, cómo ejecutar las pruebas y dónde está cada evidencia) y deja el binario publicado en el Release v1.0.0, descargable sin iniciar sesión. Todo comando citado debe ser real y ejecutado, no aspiracional.

## Contratos e invariantes
- Cada afirmación técnica del README es verificable en el repo: rutas, servicios y comandos existen tal cual se escriben (los comandos aún no verificados no se publican como hechos).
- El Release v1.0.0 adjunta `stampgo.apk` y enlaza el procedimiento de instalación de STG-16/P01 sin requerir cuenta ni permisos de colaborador.
- Las evidencias de STG-17/STG-18 quedan enlazadas prueba a prueba (P01–P10, D01–D03) desde el README o su índice de evidencias.
- Cero secretos en el texto ni en el historial: ni contraseñas de ejemplo productivas, ni claves de firma, ni `.env` real (RNF07/RNF10).

## Casos borde a cubrir
- Enlace al binario probado en ventana de incógnito: descarga e instala sin login.
- Un lector sin contexto del equipo levanta el entorno y compila siguiendo solo el README, sin preguntar fuera del repo.

## Pruebas asociadas
P01–P10 quedan alcanzables desde el README como ruta de evaluación (la ejecución formal vive en STG-17/STG-18).

## Definition of Done
- README con los 14 puntos y enlaces vivos verificados.
- Release `v1.0.0` público con la APK operativa en incógnito.

### `STG-20` · Grabar video (5–8 min, 3 voces) y generar PDF único de entrega
- **Épica:** `EP-05` · **Responsable (`A`):** Carlos (`R`: Paulo, Angel) · **Requisitos:** `RF01`–`RF12`, `RNF01`–`RNF11` · **Pruebas:** `P01`–`P10`, `D01`–`D03`
- **Depende de:** #16, #17, #18, #19
- **Rama sugerida:** `docs/stg-20-video-pdf-entrega` (crear una rama nueva desde `main` al iniciar el ticket; no trabajar sobre `main`).
- **Leer antes de implementar:** `docs/SRS/06-entregables-y-rubrica.md`, `INDICACIONES-RETO/parte4.md`, `INDICACIONES-RETO/parte5.md`, `docs/SRS/05-plan-de-pruebas.md`

## Qué debe cumplir
La defensa en vivo y el paquete final de aula: video de 5–8 minutos con participación de los tres integrantes cubriendo los 13 puntos obligatorios contra la APK real instalada (no una maqueta), y el PDF único de entrega con los 9 puntos exigidos y todos sus enlaces funcionando en navegación privada sin pedir acceso.

## Contratos e invariantes
- El video recorre, en orden demostrable, instalación autónoma (P01), consumo remoto (P02), modo avión y arranque en frío (P03/P04), operación offline S02–S06 (P05), degradación controlada (P06), sincronización y cambio remoto (P07/P08), caída y recuperación del backend (P09/P10), doble QR inválido (D01), comisión 8 % con tarjeta de prueba (D02) y logout multiusuario (D03) — en la medida en que el guion de 13 puntos los agrupe.
- Cada voz defiende su área: backend/infraestructura, persistencia-conectividad-sync y flujos móviles/QA, sin leer el README como guion.
- El PDF único sigue la estructura exigida por la fuente dueña (SRS/06 y parte5) y enlaza video, Release con la APK, evidencias y documentación.
- Ningún enlace del paquete exige permisos de colaborador ni sesión: todo se verifica en ventana de incógnito antes de entregar.

## Casos borde a cubrir
- Video que solo muestra código o el prototipo HTML no cumple: la demostración es sobre la `stampgo.apk` instalada.
- Cualquier enlace caído o con acceso restringido se corrige y se re-verifica; no se entrega «con un enlace pendiente».

## Pruebas asociadas
Cierre integral de P01–P10 y D01–D03 en formato de defensa (la evidencia primaria sigue viviendo en STG-17/STG-18).

## Definition of Done
- Video público o no listado, de 5–8 minutos y 3 voces, con los 13 puntos cubiertos.
- PDF único cargado en el aula virtual con todos los enlaces verificados en incógnito.

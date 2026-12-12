# 03. Requisitos Funcionales y Contratos Lógicos

> **Fuentes:** [CONTEXTO.md](../../CONTEXTO.md) · [INDICACIONES-RETO/parte1.md](../../INDICACIONES-RETO/parte1.md) · **Relacionado:** [02-arquitectura-y-componentes.md](./02-arquitectura-y-componentes.md) · [05-plan-de-pruebas.md](./05-plan-de-pruebas.md)

Este documento especifica los dieciséis requisitos funcionales atómicos de **StampGo** (`RF-001` a `RF-016`), redactados sobre comportamiento observable sin prescribir frameworks ni motores de implementación, junto con su trazabilidad directa hacia los doce requisitos obligatorios del reto (`RF01`–`RF12`), el mapa mínimo de pantallas y los contratos lógicos de datos.

---

## 3.1 Matriz de cobertura general (Reto `RF01`–`RF12` ↔ Dominio `RF-001`–`RF-016`)

| ID Reto | Requisito obligatorio del reto | Requisitos atómicos en StampGo | Bloque funcional |
| :--- | :--- | :--- | :--- |
| **RF01** | Aplicación móvil instalable (APK Android autónoma) | `RF-001` | A. Base móvil y sesión |
| **RF02** | Navegación funcional (mínimo 5 pantallas coherentes) | `RF-002` (6 pantallas conectadas) | A. Base móvil y sesión |
| **RF03** | Autenticación integrada con backend y gestión de sesión | `RF-003` | A. Base móvil y sesión |
| **RF04** | Integración remota real (consultas y modificaciones) | `RF-006`, `RF-007`, `RF-008`, `RF-009`, `RF-010`, `RF-011`, `RF-016` | B, C y D |
| **RF05** | Persistencia local tras cierre y reinicio | `RF-008`, `RF-009`, `RF-010`, `RF-011`, `RF-012`, `RF-013` | B, C y D |
| **RF06** | Inicio sin conexión respetando políticas de sesión | `RF-004` | A. Base móvil y sesión |
| **RF07** | Consulta y navegación offline de listados y detalles | `RF-009`, `RF-012`, `RF-013` | C y D |
| **RF08** | Estado de conectividad e indisponibilidad remota | `RF-014` | D. Offline, resiliencia y sync |
| **RF09** | Actualización de información al restablecer conexión | `RF-016` | D. Offline, resiliencia y sync |
| **RF10** | Visualización de fecha y hora de última actualización | `RF-014`, `RF-016` | D. Offline, resiliencia y sync |
| **RF11** | Degradación controlada sin confirmar éxitos inexistentes | `RF-015` (aplicado en `RF-003`, `RF-006`, `RF-007`, `RF-008`, `RF-010`, `RF-011`) | D. Offline, resiliencia y sync |
| **RF12** | Cierre de sesión e invalidación/aislamiento local | `RF-005` | A. Base móvil y sesión |

---

## 3.2 Mapa de pantallas funcionales mínimas (`RF02`)

El sistema supera el mínimo exigido de cinco pantallas mediante seis vistas funcionales interconectadas:

| Código | Pantalla | Actor principal | Modo Offline | Requisitos asociados |
| :--- | :--- | :--- | :--- | :--- |
| **S01** | **Acceso y Registro de Cuenta** | Usuario no autenticado | Solo validación local informativa; exige red para autenticar por primera vez | `RF-002`, `RF-003`, `RF-015` |
| **S02** | **Explorar Eventos y Mis Eventos Creados** | Asistente / Organizador | Lectura completa de instantánea persistida + banner red + `lastSyncedAt` | `RF-002`, `RF-009`, `RF-014`, `RF-016` |
| **S03** | **Crear y Administrar Evento (Corte y Padrón)** | Organizador (creador) | Consulta de padrón descargado offline; creación, ajuste de corte y descarga inicial exigen servidor | `RF-006`, `RF-007`, `RF-008`, `RF-015` |
| **S04** | **Detalle de Evento y Obtención / Pago Simulado (8%)** | Asistente | Consulta de detalle cacheado offline; reserva gratuita y pago simulado exigen confirmación remota | `RF-009`, `RF-010`, `RF-011`, `RF-015` |
| **S05** | **Mis Tickets y Visor de Código QR** | Asistente | **100% operativo sin conexión** sobre tickets emitidos y guardados localmente | `RF-004`, `RF-012` |
| **S06** | **Escáner y Control de Check-in en Puerta** | Organizador (creador) | **100% operativo sin conexión** contra padrón local descargado + cola de sincronización | `RF-013`, `RF-014`, `RF-016` |

---

## 3.3 Especificación detallada de requisitos funcionales (`RF-001` a `RF-016`)

### Bloque A — Base móvil, navegación, autenticación y ciclo de sesión

---

#### RF-001 — Instalar y ejecutar aplicación móvil autónoma
- **ID:** `RF-001`
- **Título:** Instalar y ejecutar aplicación móvil autónoma en Android
- **Descripción:** El sistema debe permitir que un usuario instale y ejecute el paquete compilado (`APK`) en un dispositivo Android físico para utilizar la aplicación sin depender de herramientas ni servidores del entorno de desarrollo.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El dispositivo Android cuenta con permisos habilitados para instalar paquetes APK y espacio de almacenamiento disponible.
  - *Postcondición:* La aplicación queda instalada en el sistema operativo, inicia su pantalla inicial con recursos empaquetados localmente y crea su estructura de almacenamiento local.
- **Flujo principal:**
  1. El usuario descarga o transfiere el archivo `APK` de StampGo al dispositivo Android.
  2. El usuario ejecuta el instalador del sistema operativo y confirma la instalación.
  3. El usuario abre StampGo desde el cajón de aplicaciones del dispositivo.
  4. El sistema carga los recursos gráficos y de navegación locales y verifica si existe una sesión persistida activa.
- **Flujos alternativos y excepciones:**
  - *E1 — Dispositivo sin conexión durante el primer arranque:* El sistema carga igualmente la pantalla `S01` de acceso e informa la ausencia de conectividad sin presentar pantallas en blanco ni cierres inesperados.
- **Reglas de negocio:**
  - **RN-01:** El paquete compilado debe incluir la totalidad de activos necesarios para renderizar la interfaz sin requerir IDE, servidor local de desarrollo ni contenedores externos de prueba.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un dispositivo Android sin entorno de desarrollo conectado, **cuando** el usuario instala la APK de StampGo y abre la aplicación, **entonces** el sistema inicia en menos de 5 segundos y muestra la interfaz principal funcional.
  - *Caso de error/sin red inicial:* **Dado** un dispositivo Android recién instalado en modo avión y sin sesión previa, **cuando** el usuario abre StampGo, **entonces** el sistema renderiza la pantalla `S01`, informa que no hay conexión disponible y deshabilita el envío remoto sin cerrarse.
- **Dependencias y trazabilidad:** Cumple `RF01`, `RNF09`, `RNF11` · Verificado en `P01`, `P04`.

---

#### RF-002 — Navegar entre pantallas funcionales del sistema
- **ID:** `RF-002`
- **Título:** Navegar entre las pantallas funcionales de la aplicación
- **Descripción:** El sistema debe permitir que un usuario autenticado se desplace entre al menos seis pantallas funcionales (`S01`–`S06`) coherentes con su rol en cada evento para completar los flujos de consulta, emisión y control de tickets.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* La aplicación se encuentra en ejecución en el dispositivo.
  - *Postcondición:* El sistema presenta la vista solicitada preservando el estado de sesión y el indicador global de conectividad.
- **Flujo principal:**
  1. Sin sesión activa, el sistema presenta únicamente la pantalla `S01` (Acceso y Registro).
  2. Tras autenticarse o restaurar una sesión válida, el sistema habilita la navegación principal hacia `S02` (Eventos) y `S05` (Mis Tickets).
  3. Desde `S02`, el usuario accede a `S04` (Detalle y Obtención/Pago Simulado de un evento abierto) o a `S03` (Creación/Administración de un evento propio).
  4. Desde `S03`, si el usuario es creador del evento y descargó el padrón cerrado, accede a `S06` (Escáner y Control de Check-in).
- **Flujos alternativos y excepciones:**
  - *E1 — Intento de acceso a administración o check-in por un no creador:* Si un usuario distinto del creador intenta abrir las acciones de gestión o `S06` sobre un evento ajeno, el sistema oculta o bloquea la ruta y redirige al detalle de asistente (`S04`).
- **Reglas de negocio:**
  - **RN-02:** Las transiciones de navegación entre pantallas ya cargadas o respaldadas por datos locales no deben bloquearse por ausencia de Internet.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un usuario con sesión activa, **cuando** navega secuencialmente por `S02`, `S03`, `S04`, `S05` y `S06` (en un evento propio con padrón descargado), **entonces** cada pantalla carga sus controles y permite retornar sin pérdida de contexto.
  - *Caso de restricción de acceso:* **Dado** un usuario autenticado que no creó el evento `E-10`, **cuando** consulta `E-10`, **entonces** el sistema muestra `S04` sin habilitar controles de edición de corte, descarga de padrón ni acceso a `S06`.
- **Dependencias y trazabilidad:** Depende de `RF-001` · Cumple `RF02`, `RNF05` · Verificado en `P02`, `P05`.

---

#### RF-003 — Registrar cuenta e iniciar sesión de usuario
- **ID:** `RF-003`
- **Título:** Registrar cuenta e iniciar sesión contra el servicio remoto
- **Descripción:** El sistema debe permitir que un usuario se registre e inicie sesión validando sus credenciales contra el servicio remoto para obtener acceso autenticado y almacenar su sesión de forma protegida en el dispositivo.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El dispositivo dispone de comunicación activa con el servicio remoto (`remote-api`).
  - *Postcondición:* El servidor emite una credencial/token de sesión con vigencia definida, el dispositivo la guarda en el almacén seguro (`secure-session-store`) asociada al identificador del usuario y redirige a `S02`.
- **Flujo principal:**
  1. En `S01`, el usuario selecciona iniciar sesión (o crear cuenta ingresando nombre completo, correo electrónico y contraseña).
  2. El sistema valida localmente el formato de los campos requeridos (correo válido y longitud mínima de contraseña de 8 caracteres).
  3. El sistema envía la solicitud de autenticación o registro al servicio remoto sobre canal seguro.
  4. El servicio remoto verifica las credenciales (o registra la nueva cuenta) y retorna el perfil básico del usuario junto con el token de sesión.
  5. El sistema persiste el token en el almacén seguro del dispositivo, registra el perfil activo localmente y navega a `S02`.
- **Flujos alternativos y excepciones:**
  - *E1 — Credenciales inválidas o correo ya registrado:* El servidor responde con código de rechazo (`401` o `409`); el sistema muestra el motivo exacto sin almacenar sesión.
  - *E2 — Sin conexión o servidor no disponible:* El sistema aplica degradación controlada (`RF-015`), cancela la espera tras agotar el tiempo límite configurado e informa que la autenticación inicial requiere conexión con el servidor.
- **Reglas de negocio:**
  - **RN-03:** Una misma cuenta habilita al usuario para crear eventos propios (rol Organizador) y adquirir tickets en eventos de terceros (rol Asistente).
  - **RN-04:** Las contraseñas en texto plano nunca se almacenan en el dispositivo móvil.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un usuario con correo y contraseña válidos y servidor disponible, **cuando** envía el formulario de inicio de sesión en `S01`, **entonces** el sistema recibe confirmación del servidor, guarda la sesión protegida localmente y muestra `S02`.
  - *Caso de error de credenciales:* **Dado** un usuario que ingresa una contraseña incorrecta, **cuando** solicita iniciar sesión, **entonces** el sistema rechaza el ingreso, muestra mensaje de credenciales inválidas y permanece en `S01`.
  - *Caso de error por falta de servicio:* **Dado** el dispositivo sin red o con el backend detenido, **cuando** un usuario sin sesión previa intenta iniciar sesión, **entonces** el sistema informa que no es posible verificar credenciales con el servidor y no concede acceso.
- **Dependencias y trazabilidad:** Depende de `RF-001` · Cumple `RF03`, `RF04`, `RNF07` · Verificado en `P02`, `P06`, `P09`.

---

#### RF-004 — Iniciar aplicación sin conexión con sesión activa
- **ID:** `RF-004`
- **Título:** Restaurar sesión válida e iniciar aplicación sin conexión a Internet
- **Descripción:** El sistema debe permitir que un usuario previamente autenticado cierre por completo la aplicación y vuelva a abrirla sin conexión a Internet para acceder de inmediato a sus funcionalidades y datos locales.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario completó previamente al menos un inicio de sesión exitoso (`RF-003`), no ha cerrado sesión (`RF-005`) y su credencial local no ha superado su fecha de expiración offline.
  - *Postcondición:* La aplicación arranca en frío sin realizar peticiones exitosas al servidor, restaura el contexto del usuario autenticado y carga `S02` con acceso a `S05` y padrones descargados en `S03`/`S06`.
- **Flujo principal:**
  1. El usuario cierra completamente StampGo desde el selector de aplicaciones de Android mientras el dispositivo carece de conexión.
  2. El usuario abre nuevamente StampGo.
  3. El sistema lee el almacén seguro local (`secure-session-store`) y verifica la existencia y vigencia de la sesión almacenada.
  4. El sistema carga el perfil e información persistida del usuario desde `local-store`, activa el indicador de modo sin conexión (`RF-014`) y presenta `S02`.
- **Flujos alternativos y excepciones:**
  - *E1 — Sesión local expirada o inexistente:* Si no existe token local o su vigencia offline caducó, el sistema redirige a `S01` e indica que se requiere conexión para reautenticarse.
- **Reglas de negocio:**
  - **RN-05:** El fallo o ausencia de red durante el arranque nunca debe invalidar ni borrar una sesión local vigente.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un usuario autenticado con tickets y eventos almacenados localmente, **cuando** activa el modo avión, fuerza el cierre total de la aplicación y la vuelve a iniciar, **entonces** el sistema abre directamente en `S02` con su sesión activa y sus datos disponibles.
  - *Caso de sesión expirada:* **Dado** un dispositivo en modo avión cuya credencial local superó su fecha de vigencia, **cuando** el usuario inicia la aplicación, **entonces** el sistema bloquea el acceso a datos privados, muestra `S01` e informa que debe reconectarse para iniciar sesión.
- **Dependencias y trazabilidad:** Depende de `RF-003` · Cumple `RF05`, `RF06`, `RNF01` · Verificado en `P03`, `P04`.

---

#### RF-005 — Cerrar sesión y limpiar datos de usuario en el dispositivo
- **ID:** `RF-005`
- **Título:** Finalizar sesión e invalidar credenciales y datos privados locales
- **Descripción:** El sistema debe permitir que el usuario autenticado finalice su sesión en cualquier momento para eliminar sus credenciales locales e impedir que otro usuario del mismo dispositivo acceda a sus tickets o padrones.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* Existe una sesión activa en el dispositivo (con o sin conexión a Internet).
  - *Postcondición:* Las credenciales de `secure-session-store` y los datos privados del usuario en `local-store` (tickets QR propios y padrones de organizador) quedan eliminados, y la aplicación retorna a `S01` bloqueando el retroceso.
- **Flujo principal:**
  1. El usuario selecciona la acción de cerrar sesión desde el menú de cuenta.
  2. El sistema verifica si existen registros locales de check-in en estado `PENDING_SYNC`.
  3. Si no existen registros pendientes (o tras confirmación explícita en caso de advertencia), el sistema notifica la revocación al servidor si hay conectividad disponible, sin bloquear el cierre local si falla la red.
  4. El sistema elimina el token del almacén seguro, limpia los registros privados asociados al usuario en el almacenamiento local y redirige a `S01`.
- **Flujos alternativos y excepciones:**
  - *E1 — Check-ins pendientes de sincronizar al cerrar sesión:* Si el organizador posee ingresos locales sin sincronizar (`PENDING_SYNC`), el sistema muestra una advertencia indicando la cantidad exacta de ingresos que se perderían si fuerza el cierre sin sincronizar primero, permitiendo cancelar el cierre o confirmar bajo responsabilidad explícita.
- **Reglas de negocio:**
  - **RN-06:** Tras ejecutar el cierre de sesión, reiniciar la aplicación con o sin red debe exigir obligatoriamente una nueva autenticación en `S01`.
  - **RN-07:** Un segundo usuario que inicie sesión en el mismo teléfono no debe visualizar tickets, pagos simulados ni padrones pertenecientes al usuario anterior.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** el usuario `U1` con sesión activa y tickets guardados localmente, **cuando** ejecuta cerrar sesión, **entonces** el sistema borra sus credenciales y tickets locales, navega a `S01` e impide volver atrás; si luego inicia sesión `U2`, `U2` solo visualiza sus propios registros.
  - *Caso de protección de cola pendiente:* **Dado** un organizador en modo avión con 4 ingresos en estado `PENDING_SYNC`, **cuando** pulsa cerrar sesión, **entonces** el sistema advierte que existen 4 ingresos sin sincronizar antes de ejecutar el borrado local.
- **Dependencias y trazabilidad:** Depende de `RF-003` · Cumple `RF12`, `RNF07`, `RNF08`.

---

### Bloque B — Gestión de eventos, fecha de corte y padrón (Organizador)

---

#### RF-006 — Crear evento gratuito o pagado con fecha de corte
- **ID:** `RF-006`
- **Título:** Crear evento gratuito o pagado definiendo fecha de corte
- **Descripción:** El sistema debe permitir que un usuario autenticado cree un evento gratuito o pagado definiendo título, descripción, lugar, fecha/hora del evento, fecha/hora de corte, cupo máximo y precio base para habilitar la emisión controlada de tickets.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario tiene sesión activa y conectividad disponible con el servicio remoto.
  - *Postcondición:* El evento queda persistido en `remote-db` bajo la propiedad del usuario creador (rol Organizador), se almacena en la caché local y queda disponible en el catálogo hasta su fecha de corte.
- **Flujo principal:**
  1. En `S02`, el usuario selecciona crear nuevo evento y abre el formulario de `S03`.
  2. El usuario ingresa título, descripción, ubicación, fecha/hora de inicio (`startsAt`), fecha/hora de corte (`cutoffAt`), cupo máximo (`capacity >= 1`) y modalidad (`FREE` con precio `0` o `PAID` con precio base mayor a `0`).
  3. Si selecciona modalidad `PAID`, el sistema muestra de forma informativa la comisión del `8%` que asumirá cada asistente sobre el precio base.
  4. El usuario envía la solicitud; el servicio remoto valida las reglas temporales y persiste el evento en estado `OPEN`.
  5. El sistema actualiza `local-store` con el evento confirmado y su sello `lastSyncedAt`.
- **Flujos alternativos y excepciones:**
  - *E1 — Fechas incoherentes o valores fuera de rango:* Si `cutoffAt` no es futura o es posterior a `startsAt`, o si el precio en un evento pagado es menor o igual a cero, el sistema rechaza la operación indicando el campo inválido.
  - *E2 — Sin conexión o fallo del servidor:* El sistema aplica degradación controlada (`RF-015`) e impide guardar el evento como creado hasta recibir confirmación del servidor.
- **Reglas de negocio:**
  - **RN-08:** Todo evento tiene un único creador inmutable, quien es el único actor autorizado para administrarlo y realizar su check-in.
  - **RN-09:** La fecha de corte (`cutoffAt`) debe ser estrictamente anterior o igual a la fecha de inicio del evento (`startsAt`).
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un usuario autenticado con conexión al servidor, **cuando** registra en `S03` un evento pagado con precio base `$10.00`, cupo `50` y `cutoffAt` anterior a `startsAt`, **entonces** el servidor persiste el evento con estado `OPEN`, retorna su identificador y el evento aparece en `S02`.
  - *Caso de error de validación:* **Dado** un formulario donde `cutoffAt` es posterior a `startsAt`, **cuando** el organizador intenta crear el evento, **entonces** el sistema rechaza el envío e informa que la fecha de corte debe anteceder al inicio del evento.
  - *Caso de error sin servidor:* **Dado** el dispositivo en modo avión o con el backend caído, **cuando** el organizador intenta publicar un evento, **entonces** el sistema informa indisponibilidad remota y no inserta un evento confirmado ficticio.
- **Dependencias y trazabilidad:** Depende de `RF-003`, `RF-015` · Cumple `RF04`, `RF11` · Verificado en `P02`, `P06`, `P08`, `P09`.

---

#### RF-007 — Ajustar fecha de corte del evento dentro del margen permitido
- **ID:** `RF-007`
- **Título:** Modificar la fecha de corte de un evento dentro de un margen acotado
- **Descripción:** El sistema debe permitir que el organizador creador mueva la fecha de corte de su evento dentro de un margen máximo de 24 horas respecto a la fecha de corte original para adaptar el cierre de inscripciones ante imprevistos operativos.
- **Prioridad:** Media
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario autenticado es el creador del evento, el evento no ha iniciado check-in en puerta y existe conexión con el servidor remoto.
  - *Postcondición:* El servidor actualiza `cutoffAt` (y reabre o cierra el estado `OPEN` / `CUTOFF_CLOSED` según la hora actual del servidor) y el dispositivo actualiza su copia local.
- **Flujo principal:**
  1. El organizador abre la administración de su evento en `S03` y selecciona ajustar fecha de corte.
  2. El organizador elige una nueva fecha/hora de corte.
  3. El servicio remoto verifica que la diferencia absoluta respecto al `originalCutoffAt` sea menor o igual a `24 horas` y que la nueva fecha no supere `startsAt`.
  4. El servidor persiste el cambio, recalcula el estado de inscripción del evento y retorna el evento actualizado.
  5. La aplicación actualiza `local-store` y `lastSyncedAt`.
- **Flujos alternativos y excepciones:**
  - *E1 — Ajuste fuera del margen de ±24 horas o posterior al evento:* El servidor rechaza la actualización con código `422` detallando el límite permitido.
  - *E2 — Padrón ya con check-ins registrados:* Si ya existen ingresos registrados o sincronizados para el evento, el servidor bloquea la reapertura de la fecha de corte para preservar la integridad del padrón cerrado.
  - *E3 — Fallo de red o servidor:* Se aplica degradación controlada (`RF-015`) manteniendo intacto el `cutoffAt` previo.
- **Reglas de negocio:**
  - **RN-10:** El margen máximo acumulado para desplazar `cutoffAt` es de `±24 horas` respecto al `originalCutoffAt` registrado al crear el evento, sin sobrepasar `startsAt`.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un evento propio sin check-ins iniciados cuya fecha de corte original es `2026-12-20T18:00Z` y cuyo inicio es `2026-12-21T20:00Z`, **cuando** el organizador solicita mover el corte a `2026-12-21T12:00Z` (`+18 h`), **entonces** el servidor confirma el cambio y actualiza el evento local.
  - *Caso de error fuera de margen:* **Dado** el mismo evento, **cuando** el organizador intenta desplazar el corte `+36 horas`, **entonces** el sistema rechaza la operación e informa que excede el margen máximo de 24 horas.
- **Dependencias y trazabilidad:** Depende de `RF-006`, `RF-015` · Cumple `RF04`, `RF11`, `RNF08` · Verificado en `P08`.

---

#### RF-008 — Descargar y persistir lista cerrada de participantes tras el corte
- **ID:** `RF-008`
- **Título:** Cerrar lista por fecha de corte y descargar padrón de participantes al dispositivo
- **Descripción:** El sistema debe permitir que el organizador creador descargue y almacene persistentemente en su teléfono la lista definitiva de tickets emitidos una vez cumplida la fecha de corte para habilitar la consulta y el check-in sin conexión en puerta.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario autenticado es el creador del evento, la hora actual del servidor alcanzó o superó `cutoffAt` (estado `CUTOFF_CLOSED`) y existe conexión con el servicio remoto.
  - *Postcondición:* El padrón completo de participantes y sus identificadores QR válidos queda almacenado de forma atómica en `local-store` junto con la marca `rosterDownloadedAt`, habilitando la pantalla `S06` sin conexión.
- **Flujo principal:**
  1. Al cumplirse `cutoffAt`, el servidor bloquea toda nueva emisión de tickets para el evento y expone el evento en estado `CUTOFF_CLOSED`.
  2. El organizador abre `S03` con conexión a Internet, visualiza el total de participantes inscritos y pulsa descargar lista para check-in offline.
  3. El servidor verifica que el solicitante sea el creador del evento y que la lista esté cerrada, y retorna el padrón completo (`ticketId`, `qrToken`, nombre/correo del asistente, estado actual `ISSUED` o `USED` y `checkedInAt` si existiera).
  4. La aplicación guarda el padrón completo en una transacción local en disco, preserva cualquier ingreso local `PENDING_SYNC` no enviado aún y actualiza `rosterDownloadedAt` y `lastSyncedAt`.
- **Flujos alternativos y excepciones:**
  - *E1 — Intento de descarga definitiva antes de la fecha de corte:* Antes de `cutoffAt`, el organizador puede consultar en línea los inscritos parciales, pero el sistema indica que la descarga del padrón definitivo para check-in offline requiere que se cumpla la fecha de corte (o que el organizador adelante el corte a la hora actual dentro del margen de `RF-007`).
  - *E2 — Interrupción de red a mitad de la descarga:* Si la petición falla o queda truncada, la escritura local se aborta sin corromper ni borrar una descarga válida previa (`RNF08`).
- **Reglas de negocio:**
  - **RN-11:** Ningún ticket nuevo puede emitirse después de que el evento entra en estado `CUTOFF_CLOSED`, garantizando que el padrón descargado por el organizador contenga el 100% de entradas válidas existentes.
  - **RN-12:** Solo el usuario creador del evento puede descargar el padrón con los `qrToken` de validación.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un evento propio cuya fecha de corte ya se cumplió con 25 tickets emitidos y conexión activa, **cuando** el organizador descarga el padrón en `S03`, **entonces** los 25 registros quedan persistidos en disco, se muestra la fecha/hora exacta de descarga y `S06` queda habilitada en modo avión.
  - *Caso de error antes del corte:* **Dado** un evento cuya fecha de corte aún no se cumple, **cuando** el organizador intenta descargar el padrón cerrado de puerta, **entonces** el sistema bloquea la descarga definitiva e informa la fecha y hora restantes para el cierre.
- **Dependencias y trazabilidad:** Depende de `RF-006`, `RF-015` · Cumple `RF04`, `RF05`, `RF10`, `RNF08` · Verificado en `P02`, `P05`.

---

### Bloque C — Consulta de eventos, pago simulado (8%) y tickets QR (Asistente)

---

#### RF-009 — Consultar catálogo y detalle de eventos con respaldo local
- **ID:** `RF-009`
- **Título:** Consultar listado y detalle de eventos en línea y sin conexión
- **Descripción:** El sistema debe permitir que cualquier usuario autenticado consulte el listado de eventos y el detalle completo de cada evento, obteniendo datos frescos del servidor cuando hay conexión o leyendo la última copia persistida en el dispositivo cuando no existe comunicación remota.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario tiene sesión activa; para consulta offline, debe haberse ejecutado al menos una sincronización exitosa previa.
  - *Postcondición:* El sistema muestra el listado (`S02`) y el detalle (`S04`/`S03`) indicando modalidad gratuita/pagada, precio base, comisión aplicable, fecha del evento, fecha de corte, estado y sello `lastSyncedAt`.
- **Flujo principal:**
  1. El usuario accede a `S02`.
  2. Si el servicio remoto está disponible, el repositorio obtiene la lista actualizada de eventos, la guarda de forma atómica en `local-store` con el nuevo `lastSyncedAt` y la renderiza.
  3. El usuario selecciona un evento para abrir su detalle en `S04` (o `S03` si es su creador).
- **Flujos alternativos y excepciones:**
  - *E1 — Dispositivo sin red o servidor inalcanzable:* El repositorio detecta la falla o ausencia de red dentro del timeout configurado, recupera los listados y detalles directamente desde `local-store` sin bloquear la pantalla y muestra el indicador de modo offline junto con la última fecha/hora sincronizada (`RF-014`).
- **Reglas de negocio:**
  - **RN-13:** Una falla al refrescar el catálogo remoto nunca debe vaciar los eventos previamente almacenados en `local-store`.
- **Criterios de aceptación:**
  - *Caso feliz en línea:* **Dado** un usuario autenticado con conexión al backend, **cuando** abre `S02` y selecciona un evento, **entonces** visualiza los datos actuales del servidor y la información queda persistida en disco.
  - *Caso feliz sin conexión:* **Dado** que el catálogo fue consultado previamente con éxito, **cuando** el dispositivo pasa a modo avión (o se detiene el backend) y el usuario reabre la app y navega entre `S02` y `S04`, **entonces** visualiza el listado y el detalle completos desde el almacenamiento local sin solicitudes exitosas al servidor.
- **Dependencias y trazabilidad:** Depende de `RF-003`, `RF-004` · Cumple `RF04`, `RF05`, `RF07`, `RF10`, `RNF01`, `RNF08` · Verificado en `P02`, `P04`, `P05`, `P08`, `P09`.

---

#### RF-010 — Obtener ticket para evento gratuito antes de la fecha de corte
- **ID:** `RF-010`
- **Título:** Emitir y almacenar localmente ticket QR para evento gratuito
- **Descripción:** El sistema debe permitir que un asistente obtenga directamente un ticket digital con código QR único para un evento gratuito abierto antes de su fecha de corte, guardándolo de forma persistente en su teléfono.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario tiene sesión activa, conexión con el servidor, el evento es de modalidad `FREE`, se encuentra antes de `cutoffAt` (`OPEN`), posee cupo disponible y el asistente no posee ya un ticket emitido para ese mismo evento.
  - *Postcondición:* El servidor emite el ticket con un `qrToken` único e impredecible, descuenta un cupo disponible y el dispositivo persiste el ticket completo en `local-store`.
- **Flujo principal:**
  1. En `S04`, el asistente consulta un evento gratuito en estado `OPEN` y selecciona obtener entrada gratuita.
  2. La aplicación envía la solicitud de emisión al servicio remoto.
  3. El servidor verifica vigencia antes de `cutoffAt`, disponibilidad de cupo y unicidad por asistente/evento, genera el ticket con su `qrToken` criptográfico de alta entropía en estado `ISSUED` y lo persiste en `remote-db`.
  4. La aplicación recibe el ticket confirmado, lo almacena en `local-store` marcado como `CONFIRMED_SERVER` y navega al visor QR en `S05`.
- **Flujos alternativos y excepciones:**
  - *E1 — Fecha de corte vencida o cupos agotados:* El servidor rechaza la solicitud (`409`) informando que la lista de participantes ya cerró o que no quedan entradas disponibles.
  - *E2 — Ticket duplicado para el mismo usuario:* Si el asistente ya cuenta con un ticket para el evento, el servidor rechaza una nueva emisión y la app redirige al ticket existente.
  - *E3 — Sin conexión o fallo del servidor:* Se aplica degradación controlada (`RF-015`); no se genera ningún QR local provisional.
- **Reglas de negocio:**
  - **RN-14:** Cada asistente puede obtener como máximo un ticket por evento en la versión v1.0.
  - **RN-15:** En eventos gratuitos no se solicita formulario de tarjeta ni se aplica cargo ni comisión.
- **Criterios de aceptación:**
  - *Caso feliz:* **Dado** un evento gratuito en estado `OPEN` con cupo disponible y conexión activa, **cuando** el asistente solicita su ticket en `S04`, **entonces** el servidor emite el ticket sin pasos de pago, lo persiste localmente en el dispositivo y muestra su código QR en `S05`.
  - *Caso de error post-corte:* **Dado** un evento gratuito cuya `cutoffAt` ya expiró, **cuando** un asistente intenta obtener un ticket, **entonces** el sistema rechaza la emisión e informa que el registro del evento se encuentra cerrado.
- **Dependencias y trazabilidad:** Depende de `RF-009`, `RF-015` · Cumple `RF04`, `RF05`, `RF11` · Verificado en `P02`, `P06`.

---

#### RF-011 — Procesar pago simulado con comisión del 8% y emitir ticket QR
- **ID:** `RF-011`
- **Título:** Ejecutar pago simbólico con tarjeta de prueba, comisión del 8% y emisión de ticket QR
- **Descripción:** El sistema debe permitir que un asistente adquiera un ticket para un evento pagado antes de la fecha de corte mediante un módulo simbólico de pago con tarjeta de prueba que calcula una comisión del 8% sobre el precio base y emite el ticket QR únicamente si el servidor aprueba la transacción simulada.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario tiene sesión activa, conexión con el servidor, el evento es `PAID`, se encuentra en estado `OPEN` con cupo disponible y el asistente no posee ticket previo para el evento.
  - *Postcondición:* Si el pago simulado es aprobado por el servidor, se registra la transacción simbólica con desglose (`basePrice`, `feeAmount = 8%`, `totalAmount`), se emite el ticket con `qrToken` único y se persiste en `local-store`; si es rechazado, no se emite ticket ni se descuenta cupo.
- **Flujo principal:**
  1. En `S04`, el asistente selecciona obtener entrada en un evento pagado abierto.
  2. El sistema presenta el resumen económico explícito: precio base de la entrada, **comisión de servicio del 8%** asumida por el asistente y monto total a pagar, aclarando visiblemente que se trata de un **entorno de pago simulado** donde no deben ingresarse tarjetas reales.
  3. El asistente completa los datos de una tarjeta de prueba (marca tipo Visa/Mastercard, número de prueba, titular de prueba, vencimiento `MM/AA` y código de prueba) o selecciona un escenario de tarjeta de prueba documentado (aprobación / rechazo).
  4. La aplicación transmite la orden de compra simulada al servicio remoto sin persistir números completos de tarjeta en el teléfono ni en el servidor.
  5. El servidor valida fecha de corte y cupo, evalúa las reglas deterministas del motor de pago simulado y, si resulta `APPROVED`, registra la orden simbólica (conservando solo metadatos no sensibles como marca y últimos 4 dígitos de prueba) y emite atómicamente el ticket en estado `ISSUED` con su `qrToken`.
  6. La aplicación guarda el ticket confirmado en `local-store` y presenta el comprobante simbólico junto con el código QR en `S05`.
- **Flujos alternativos y excepciones:**
  - *E1 — Rechazo simulado de la tarjeta de prueba:* Si la tarjeta de prueba ingresada corresponde a un escenario de rechazo (fondos insuficientes simulados, tarjeta vencida o bloqueada), el servidor registra el intento como `DECLINED`, mantiene intacto el cupo del evento, no genera ticket y retorna el motivo de rechazo para que el asistente pueda reintentar.
  - *E2 — Sin conexión, timeout o caída del servidor durante el pago:* Se aplica degradación controlada (`RF-015`); el sistema informa que no se obtuvo confirmación del servidor y nunca emite un ticket ni comunica pago aprobado sin respuesta explícita del backend.
- **Reglas de negocio:**
  - **RN-16:** La comisión de servicio en eventos pagados es exactamente del **8%** sobre el precio base del ticket (`comisión = redondear_centavos(precio_base × 0.08)`, `total = precio_base + comisión`) y la paga el asistente.
  - **RN-17:** Queda prohibido solicitar, procesar o almacenar datos de tarjetas bancarias reales o mover dinero real; la interfaz debe etiquetar explícitamente los campos como **datos de prueba simbólicos**.
  - **RN-18:** Solo una transacción simulada confirmada como `APPROVED` por el servidor puede originar un ticket válido con código QR.
- **Criterios de aceptación:**
  - *Caso feliz (aprobado):* **Dado** un evento pagado abierto con precio base `$25.00` (`2500` centavos) y conexión activa, **cuando** el asistente ingresa una tarjeta de prueba válida de aprobación y confirma en `S04`, **entonces** el sistema cobra simbólicamente `$27.00` (`$25.00` base + `$2.00` de comisión del 8%), el servidor aprueba la orden, emite el ticket con su QR y el asistente lo visualiza persistido en `S05`.
  - *Caso de rechazo simulado:* **Dado** el mismo evento pagado abierto, **cuando** el asistente utiliza una tarjeta de prueba configurada para rechazo, **entonces** el servidor responde `DECLINED`, no se descuenta cupo, no se crea ningún ticket QR y la pantalla informa el rechazo del pago simulado.
  - *Caso sin conectividad:* **Dado** el dispositivo sin conexión o el backend detenido, **cuando** el asistente intenta enviar el pago simulado en `S04`, **entonces** el sistema bloquea o informa fallo de comunicación sin confirmar compra ni generar QR.
- **Dependencias y trazabilidad:** Depende de `RF-009`, `RF-015` · Cumple `RF04`, `RF05`, `RF11`, `RNF07`, `RNF08` · Verificado en `P02`, `P06`, `P09`.

---

#### RF-012 — Consultar tickets propios y visualizar código QR sin conexión
- **ID:** `RF-012`
- **Título:** Consultar listado y detalle de tickets propios con código QR en modo offline
- **Descripción:** El sistema debe permitir que el asistente consulte sus tickets adquiridos y visualice en pantalla el código QR de ingreso sin requerir conexión a Internet ni solicitudes exitosas al servidor.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El asistente obtuvo previamente al menos un ticket confirmado (`RF-010` o `RF-011`) mientras tenía conexión y mantiene su sesión activa en el dispositivo (`RF-004`).
  - *Postcondición:* El sistema renderiza el listado de tickets del asistente y el código QR escaneable a partir de los datos guardados en `local-store`.
- **Flujo principal:**
  1. El asistente abre `S05` (Mis Tickets), incluso con el dispositivo en modo avión o tras haber cerrado y reabierto la aplicación sin red.
  2. El sistema consulta `local-store` filtrando por el identificador del usuario autenticado y muestra sus tickets con nombre del evento, fecha, lugar, estado conocido (`ISSUED` o `USED`) y sello `lastSyncedAt`.
  3. El asistente selecciona un ticket y el sistema genera/renderiza localmente en pantalla la imagen del código QR a partir del payload persistido, junto con el código legible de respaldo del ticket.
- **Flujos alternativos y excepciones:**
  - *E1 — Usuario sin tickets almacenados:* El sistema muestra un estado vacío informativo indicando que aún no posee entradas registradas en el dispositivo.
- **Reglas de negocio:**
  - **RN-19:** El renderizado gráfico del código QR debe ejecutarse 100% en el cliente móvil a partir del token almacenado localmente, sin depender de APIs externas de generación de imágenes QR.
- **Criterios de aceptación:**
  - *Caso feliz offline:* **Dado** un asistente que obtuvo un ticket y luego activó el modo avión, cerró completamente StampGo y volvió a abrirla, **cuando** ingresa a `S05` y selecciona su entrada, **entonces** el sistema muestra el detalle del evento y renderiza el código QR completo y escaneable sin realizar peticiones exitosas a la red.
  - *Caso sin entradas:* **Dado** un usuario autenticado sin tickets adquiridos que navega en modo avión a `S05`, **cuando** carga la pantalla, **entonces** visualiza el mensaje de lista vacía sin errores ni bloqueos.
- **Dependencias y trazabilidad:** Depende de `RF-004`, `RF-010`, `RF-011` · Cumple `RF05`, `RF06`, `RF07`, `RNF01` · Verificado en `P04`, `P05`.

---

### Bloque D — Check-in QR offline, conectividad, degradación controlada y sincronización

---

#### RF-013 — Validar e invalidar código QR en puerta sin conexión
- **ID:** `RF-013`
- **Título:** Escanear, validar y marcar como usado cada código QR contra el padrón local
- **Descripción:** El sistema debe permitir que el organizador creador del evento escanee los códigos QR de los asistentes en la puerta y los valide e invalide localmente sin conexión a Internet utilizando la lista cerrada descargada en su teléfono.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario autenticado es el creador del evento y descargó previamente el padrón cerrado (`RF-008`) en el almacenamiento persistente de su dispositivo.
  - *Postcondición:* Si el código QR es válido y no fue usado, su registro local cambia atómicamente a `USED` con marca temporal `checkedInAt` y se encola un evento local `PENDING_SYNC`; si ya fue usado o es inválido, se rechaza el acceso sin alterar estados previos.
- **Flujo principal:**
  1. El organizador abre `S06` (Escáner y Control de Check-in) sobre su evento con padrón descargado, con o sin conexión a Internet.
  2. La pantalla muestra los contadores locales en tiempo real: total en padrón, asistentes ingresados (`USED`), pendientes por ingresar (`ISSUED`) e ingresos pendientes de sincronizar (`PENDING_SYNC`).
  3. El organizador apunta la cámara al código QR presentado por el asistente.
  4. El sistema decodifica localmente el payload del QR y busca el `qrToken` dentro del padrón local de ese evento específico.
  5. Al encontrar el registro en estado `ISSUED`, el sistema ejecuta una transacción local en disco: cambia el estado a `USED`, registra `checkedInAt` (ISO-8601 UTC), inserta la operación en la cola persistente `PENDING_SYNC` y muestra confirmación visual/sonora de **INGRESO VÁLIDO** con el nombre del asistente.
- **Flujos alternativos y excepciones:**
  - *E1 — Reutilización de código QR (doble escaneo):* Si el `qrToken` existe en el padrón local pero su estado ya es `USED`, el sistema rechaza inmediatamente el ingreso mostrando alerta de **TICKET YA UTILIZADO** junto con el nombre del titular y la hora exacta (`checkedInAt`) en que ingresó previamente.
  - *E2 — Código QR inexistente, adulterado o de otro evento:* Si el payload no coincide con ningún `qrToken` del padrón local del evento activo, el sistema muestra alerta de **TICKET INVÁLIDO / NO PERTENECE AL EVENTO**.
  - *E3 — Cierre de la app tras escaneos offline:* Si la aplicación se cierra o el teléfono se reinicia antes de recuperar Internet, todos los tickets marcados como `USED` y la cola `PENDING_SYNC` se conservan intactos en disco.
- **Reglas de negocio:**
  - **RN-20:** Solo existe un punto autorizado de check-in por evento (la sesión del usuario creador en su dispositivo con el padrón descargado), eliminando condiciones de carrera entre múltiples porteros.
  - **RN-21:** Un ticket marcado como `USED` no puede volver al estado `ISSUED`.
- **Criterios de aceptación:**
  - *Caso feliz (primer escaneo offline):* **Dado** el dispositivo del organizador en modo avión con el padrón descargado y un ticket `T-01` en estado `ISSUED`, **cuando** el organizador escanea el QR de `T-01` en `S06`, **entonces** el sistema muestra ingreso aprobado con el nombre del asistente, persiste `T-01` como `USED` en disco e incrementa el contador de ingresados y de pendientes de sincronización.
  - *Caso de error por reutilización (segundo escaneo):* **Dado** que `T-01` ya fue escaneado y marcado como `USED` en el padrón local, **cuando** se vuelve a escanear el mismo QR (incluso tras cerrar y reabrir la app sin conexión), **entonces** el sistema rechaza el ingreso e informa que el ticket ya fue utilizado indicando la hora del primer ingreso.
  - *Caso de error por QR ajeno o falso:* **Dado** un código QR arbitrario o emitido para otro evento distinto, **cuando** el organizador lo escanea en `S06`, **entonces** el sistema rechaza el acceso informando que el código no pertenece al padrón del evento.
- **Dependencias y trazabilidad:** Depende de `RF-004`, `RF-008` · Cumple `RF05`, `RF07`, Nivel 3 Offline First, `RNF01`, `RNF08` · Verificado en `P03`, `P04`, `P05`, `P07`.

---

#### RF-014 — Notificar estado de conectividad, disponibilidad remota y última actualización
- **ID:** `RF-014`
- **Título:** Mostrar estado actual de conectividad/servidor y fecha de última actualización exitosa
- **Descripción:** El sistema debe permitir que el usuario identifique en todo momento si el dispositivo carece de conexión a Internet, si el servicio remoto se encuentra fuera de servicio y cuál es la fecha y hora exactas de la última actualización exitosa de la información consultada.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* La aplicación se encuentra activa en cualquiera de las pantallas `S01`–`S06`.
  - *Postcondición:* La interfaz exhibe un indicador no bloqueante del estado de comunicación (`ONLINE`, `OFFLINE_NO_NETWORK` o `REMOTE_UNAVAILABLE`) y, en toda vista de datos (`S02`, `S03`, `S04`, `S05`, `S06`), muestra el sello legible `Última actualización: YYYY-MM-DD HH:mm:ss` más el estado de confirmación (`Confirmado por servidor` vs. `Pendiente de sincronizar`).
- **Flujo principal:**
  1. El monitor `connectivity-probe` observa cambios en las interfaces de red del dispositivo y el resultado de salud/operaciones hacia `remote-api`.
  2. Cuando hay red y el backend responde dentro del umbral configurado, la interfaz refleja estado en línea y muestra la marca temporal de la última sincronización exitosa de cada vista.
  3. Cuando el dispositivo entra en modo avión o pierde Wi-Fi y datos móviles, la interfaz muestra de inmediato el indicador **Sin conexión a Internet — Modo local activo**.
  4. Cuando el dispositivo tiene Internet activo pero `remote-api` devuelve error de conexión, timeout o estado `5xx`, la interfaz diferencia explícitamente la condición mostrando **Servidor temporalmente no disponible — Operando con datos locales**.
- **Flujos alternativos y excepciones:**
  - *E1 — Recurso nunca sincronizado previamente:* Si una vista aún no tiene ninguna descarga previa en `local-store`, el sello indica `Sin sincronización previa`.
- **Reglas de negocio:**
  - **RN-22:** El sistema debe diferenciar visualmente entre datos confirmados por el servidor (`CONFIRMED_SERVER` / `SYNCED`) y registros locales aún no confirmados (`PENDING_SYNC`), cumpliendo `RNF08`.
- **Criterios de aceptación:**
  - *Caso pérdida de red del dispositivo:* **Dado** el usuario navegando en `S02` con datos previamente sincronizados, **cuando** activa el modo avión, **entonces** la aplicación muestra el banner de ausencia de conexión a Internet y conserva visible la fecha y hora exacta de la última actualización exitosa.
  - *Caso caída del backend con Internet activo:* **Dado** el dispositivo conectado a Wi-Fi o datos móviles mientras el servicio backend está detenido, **cuando** la aplicación intenta comunicarse con el servidor, **entonces** informa específicamente que el servicio remoto no está disponible y mantiene accesibles los datos locales con su sello de última actualización.
- **Dependencias y trazabilidad:** Depende de `RF-001` · Cumple `RF08`, `RF10`, `RNF02`, `RNF08` · Verificado en `P03`, `P09`.

---

#### RF-015 — Aplicar degradación controlada en operaciones que requieren servidor
- **ID:** `RF-015`
- **Título:** Gestionar con degradación controlada las operaciones dependientes de confirmación remota
- **Descripción:** El sistema debe impedir que las operaciones cuya autoridad reside en el servidor se presenten como exitosas cuando no existe conexión o cuando el backend falla, informando al usuario la causa real sin bloquear la interfaz ni corromper el estado local.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario intenta ejecutar una operación con autoridad remota: registro/login inicial (`RF-003`), creación de evento (`RF-006`), ajuste de fecha de corte (`RF-007`), descarga de padrón (`RF-008`) u obtención/compra simulada de ticket (`RF-010`, `RF-011`).
  - *Postcondición:* Ante ausencia de red, timeout finito agotado o respuesta de error del servidor, la operación queda rechazada/abortada limpiamente, el almacenamiento local permanece íntegro y el usuario recibe retroalimentación explícita con opción de reintentar cuando se recupere el servicio.
- **Flujo principal:**
  1. Si `connectivity-probe` detecta ausencia total de red en el dispositivo antes del envío, el sistema deshabilita o intercepta la acción remota e informa de inmediato que esa operación específica requiere conexión con el servidor, manteniendo habilitadas todas las consultas locales y el check-in offline.
  2. Si hay red aparente pero el servidor falla o no responde dentro del tiempo máximo de espera configurado (`timeout` finito, ej. `8 segundos`), el sistema cancela el indicador de carga, preserva el formulario sin cerrar la aplicación y notifica que el servidor no confirmó la operación.
- **Flujos alternativos y excepciones:**
  - *E1 — Respuesta inválida o malformada del servidor:* El cliente captura el error de validación de contrato, descarta la escritura local parcial y registra el incidente en el log local sin exponer secretos (`RNF02`, `RNF10`).
- **Reglas de negocio:**
  - **RN-23:** Ninguna operación de emisión de ticket, pago simulado con comisión del 8% o creación/modificación de evento puede mostrar mensaje de éxito ni generar registros locales confirmados sin haber recibido confirmación HTTP `2xx` válida del servidor.
- **Criterios de aceptación:**
  - *Caso intento de compra simulada sin conexión:* **Dado** un asistente en modo avión consultando en `S04` un evento pagado cacheado localmente, **cuando** intenta adquirir un ticket con pago simulado, **entonces** el sistema informa que la compra y emisión del QR requieren confirmación del servidor y no genera ningún ticket ni cargo simulado exitoso.
  - *Caso caída del backend durante creación de evento:* **Dado** el dispositivo con Internet activo pero el backend detenido, **cuando** un organizador envía el formulario de nuevo evento en `S03`, **entonces** el indicador de carga finaliza al cumplirse el timeout finito, se informa la indisponibilidad del servidor y no aparece ningún evento falso en `S02`.
- **Dependencias y trazabilidad:** Depende de `RF-014` · Cumple `RF11`, `RNF02`, `RNF06`, `RNF08` · Verificado en `P06`, `P09`.

---

#### RF-016 — Actualizar datos locales y sincronizar check-ins al restablecer conexión
- **ID:** `RF-016`
- **Título:** Sincronizar ingresos offline pendientes y refrescar datos locales al recuperar comunicación
- **Descripción:** El sistema debe permitir actualizar los datos locales desde el servidor y sincronizar de forma automática o manual los registros de check-in capturados offline cuando se restablezca la comunicación con el servicio remoto.
- **Prioridad:** Alta
- **Precondiciones / Postcondiciones:**
  - *Precondición:* El usuario tiene sesión activa y se restablece la comunicación entre el dispositivo y `remote-api`.
  - *Postcondición:* Los registros de check-in en estado `PENDING_SYNC` se persisten de forma idempotente en `remote-db` y pasan localmente a `SYNCED`; los listados y detalles locales de eventos y tickets reflejan los cambios del servidor y actualizan su sello `lastSyncedAt`.
- **Flujo principal:**
  1. Al detectarse recuperación de conectividad con el backend (o cuando el usuario acciona manualmente el control de actualizar/sincronizar en `S02`, `S03`, `S05` o `S06`), el coordinador `offline-repository` inicia el ciclo de reconciliación.
  2. Si existen registros de check-in en la cola local `PENDING_SYNC`, el sistema envía el lote al servidor incluyendo `eventId`, `ticketId`, `qrToken`, `checkedInAt` y `operationId`.
  3. El servidor procesa cada ingreso de manera **idempotente** (si un `ticketId` ya había sido sincronizado en un intento previo interrumpido, confirma sin error duplicado), actualiza `remote-db` y retorna el acuse de confirmación por ítem.
  4. La aplicación marca los ingresos confirmados como `SYNCED`, consulta la versión fresca de eventos/tickets/padrón desde el servidor, actualiza atómicamente `local-store` y refresca la marca `lastSyncedAt` visible en pantalla.
- **Flujos alternativos y excepciones:**
  - *E1 — Corte de red durante la sincronización:* Los ítems no confirmados permanecen en `PENDING_SYNC` en disco sin perderse ni duplicarse, listos para el siguiente reintento manual o automático.
- **Reglas de negocio:**
  - **RN-24:** El servidor debe conservar el timestamp `checkedInAt` real en que el asistente pasó por puerta, diferenciándolo del timestamp `syncedAt` en que llegó la sincronización.
  - **RN-25:** Reenviar el mismo lote de check-ins dos veces por reintento de red debe producir exactamente el mismo estado final en `remote-db` (idempotencia).
- **Criterios de aceptación:**
  - *Caso feliz de sincronización de puerta y refresco:* **Dado** un organizador que registró 10 ingresos QR en modo avión (`PENDING_SYNC`) y un cambio efectuado en un evento en el servidor, **cuando** desactiva el modo avión (o acciona actualizar con el backend restablecido), **entonces** los 10 ingresos pasan a `SYNCED` en el servidor y en la app, los cambios del servidor se reflejan en `local-store` y se actualiza la fecha/hora `lastSyncedAt`.
  - *Caso de reconexión tras caída del backend:* **Dado** que el backend estuvo detenido (`P09`) y vuelve a estar operativo (`P10`), **cuando** el usuario pulsa actualizar en la aplicación sin reinstalarla, **entonces** la comunicación se restablece y los datos locales se sincronizan con éxito.
- **Dependencias y trazabilidad:** Depende de `RF-008`, `RF-009`, `RF-013`, `RF-014` · Cumple `RF09`, `RF10`, `RNF02`, `RNF08` · Verificado en `P07`, `P08`, `P10`.

---

## 3.4 Contratos lógicos de comunicación y modelos de dominio (agnósticos al stack)

Estos contratos definen las operaciones e invariantes de intercambio entre el cliente móvil y el servicio remoto (`RNF03`). Las rutas definitivas de versionado HTTP, cabeceras específicas y esquemas físicos de tablas se detallarán en el `SAD` una vez seleccionado el stack.

### Operaciones remotas principales

| Operación lógica | Método / Semántica | Actor | Efecto en servidor | Política ante falta de servidor |
| :--- | :--- | :--- | :--- | :--- |
| `Auth.Register` / `Auth.Login` | Escritura / Lectura autenticada | Usuario | Crea cuenta o valida credenciales; emite token de sesión. | Bloqueada con degradación controlada (`RF-015`). |
| `Auth.Logout` | Escritura | Usuario autenticado | Revoca token remoto (best-effort); el borrado local ocurre siempre (`RF-005`). | Limpieza local inmediata aunque falle la red. |
| `Events.List` / `Events.GetDetail` | Consulta | Usuario autenticado | Retorna catálogo y detalle con `cutoffAt`, precio, comisión 8% y estado (`OPEN` / `CUTOFF_CLOSED`). | Fallback transparente a `local-store` + `lastSyncedAt` (`RF-009`). |
| `Events.Create` | Escritura | Organizador | Crea evento gratuito o pagado con `originalCutoffAt = cutoffAt`. | Bloqueada con degradación controlada (`RF-015`). |
| `Events.UpdateCutoff` | Escritura | Organizador creador | Actualiza `cutoffAt` validando `\|newCutoff - originalCutoff\| <= 24h` y `<= startsAt`. | Bloqueada con degradación controlada (`RF-015`). |
| `Events.DownloadClosedRoster` | Consulta protegida | Organizador creador | Si `now >= cutoffAt`, cierra inscripción y entrega el padrón completo de tickets y `qrToken`. | Descarga inicial bloqueada offline; padrón ya descargado se lee desde disco (`RF-008`). |
| `Tickets.IssueFree` | Escritura transaccional | Asistente | Verifica `OPEN` y cupo; emite ticket gratuito con `qrToken` único. | Bloqueada con degradación controlada (`RF-015`). |
| `Tickets.PurchaseSimulated` | Escritura transaccional | Asistente | Calcula comisión `8%`, evalúa tarjeta de prueba simbólica (`APPROVED`/`DECLINED`) y emite ticket solo si aprueba. | Bloqueada con degradación controlada (`RF-015`). |
| `Tickets.ListMine` | Consulta | Asistente | Retorna tickets confirmados pertenecientes al usuario autenticado. | Lectura y renderizado QR 100% desde `local-store` (`RF-012`). |
| `Checkins.SyncBatch` | Escritura idempotente | Organizador creador | Registra en bloque los tickets escaneados (`ISSUED → USED`) preservando `checkedInAt`. | Permanece en cola persistente `PENDING_SYNC` hasta reconectar (`RF-016`). |
| `Health.Ping` | Consulta liviana | Sistema móvil | Confirma disponibilidad operativa real de `remote-api` (`P09`/`P10`). | Clasifica estado como `REMOTE_UNAVAILABLE` (`RF-014`). |

### Estructura lógica del payload QR del ticket

Cada código QR representa un objeto o cadena compacta verificable contra el padrón local sin llamadas de red, cuyo núcleo mínimo contiene:

```json
{
  "v": 1,
  "eventId": "evt_01J...",
  "ticketId": "tkt_01J...",
  "qrToken": "32-bytes-high-entropy-opaque-secret-encoded"
}
```

- **Propiedad de no adivinabilidad (`CONTEXTO.md`):** `qrToken` debe generarse en el servidor con al menos **128 a 256 bits de entropía criptográfica** (nunca identificadores secuenciales `1, 2, 3` ni datos predecibles del correo del asistente), evitando que alguien fabrique un QR válido sin estar en el padrón descargado.

### Contrato lógico de sincronización de check-ins (`Checkins.SyncBatch`)

```json
{
  "eventId": "evt_01J...",
  "clientSyncedAttemptAt": "2026-12-20T23:45:10Z",
  "records": [
    {
      "operationId": "op_uuid_v4",
      "ticketId": "tkt_01J...",
      "qrToken": "32-bytes-high-entropy-opaque-secret-encoded",
      "checkedInAt": "2026-12-20T21:14:03Z"
    }
  ]
}
```

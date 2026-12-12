# Bloque B1 · Base Móvil, Navegación, Autenticación y Ciclo de Sesión

> **Índice del capítulo 03:** [03-requisitos-funcionales/README.md](./README.md) · **Siguiente bloque:** [B2 — Gestión de Eventos y Padrón](./B2-gestion-eventos-y-padron.md)

## Resumen del bloque (`RF-001` a `RF-005`)

| ID | Título | Actor principal | Cobertura del reto | Pruebas |
| :--- | :--- | :--- | :--- | :--- |
| **RF-001** | Instalar y ejecutar aplicación móvil autónoma en Android | Usuario | `RF01`, `RNF09`, `RNF11` | `P01`, `P04` |
| **RF-002** | Navegar entre las pantallas funcionales de la aplicación | Usuario autenticado | `RF02`, `RNF05` | `P02`, `P05` |
| **RF-003** | Registrar cuenta e iniciar sesión contra el servicio remoto | Usuario | `RF03`, `RF04`, `RNF07` | `P02`, `P06`, `P09` |
| **RF-004** | Restaurar sesión válida e iniciar aplicación sin conexión a Internet | Usuario autenticado | `RF05`, `RF06`, `RNF01` | `P03`, `P04` |
| **RF-005** | Finalizar sesión e invalidar credenciales y datos privados locales | Usuario autenticado | `RF12`, `RNF07`, `RNF08` | `D03` |

---

## RF-001 — Instalar y ejecutar aplicación móvil autónoma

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

## RF-002 — Navegar entre pantallas funcionales del sistema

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

## RF-003 — Registrar cuenta e iniciar sesión de usuario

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

## RF-004 — Iniciar aplicación sin conexión con sesión activa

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

## RF-005 — Cerrar sesión y limpiar datos de usuario en el dispositivo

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
- **Dependencias y trazabilidad:** Depende de `RF-003` · Cumple `RF12`, `RNF07`, `RNF08` · Verificado en `D03`.

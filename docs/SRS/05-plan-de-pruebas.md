# 05. Plan de Pruebas de Supervivencia y Dominio

> **Fuentes:** [INDICACIONES-RETO/parte3.md](../../INDICACIONES-RETO/parte3.md) · [CONTEXTO.md](../../CONTEXTO.md) · **Relacionado:** [03-requisitos-funcionales/README.md](./03-requisitos-funcionales/README.md) · [04-requisitos-no-funcionales-y-despliegue.md](./04-requisitos-no-funcionales-y-despliegue.md)

Todo el protocolo experimental obligatorio del reto (`P01`–`P10`) deberá ejecutarse y evidenciarse sobre la **APK compilada e instalada en un dispositivo Android** interactuando con el servicio backend real (`remote-api`), complementado por tres escenarios críticos propios de las reglas de negocio de **StampGo** (`D01`–`D03`).

---

## 5.1 Protocolo obligatorio de pruebas de supervivencia (`P01`–`P10`)

| Prueba | Escenario del reto | Procedimiento concreto en StampGo | Resultado esperado verificable | Trazabilidad |
| :--- | :--- | :--- | :--- | :--- |
| **P01** | **Instalación de APK autónoma** | Descargar `stampgo.apk` desde GitHub Releases (o transferir el binario release) a un teléfono Android sin conexión a IDE ni servidor de desarrollo, instalarla y abrirla. | La APK se instala sin errores, arranca autónomamente y renderiza la pantalla `S01` con todos sus recursos locales. | `RF01`, `RF-001`, `RNF09`, `RNF11` |
| **P02** | **Autenticación y consumo remoto real** | Autenticarse en `S01`; consultar eventos reales en `S02`; adquirir un ticket en `S04` (gratuito o con pago simulado + comisión 8%) verificando su QR en `S05`; y, con cuenta de organizador sobre un evento con corte cumplido, descargar el padrón cerrado en `S03`. | El servidor autentica la sesión, persiste y retorna eventos, tickets QR y padrón reales, y el móvil los almacena en disco con sello `lastSyncedAt`. | `RF02`–`RF05`, `RF-002`, `RF-003`, `RF-006`–`RF-011` |
| **P03** | **Detección de modo avión** | Con la aplicación abierta y sesión activa, activar el **modo avión** en Android y confirmar que Wi-Fi y datos móviles estén desactivados. | StampGo detecta la pérdida de red, muestra el indicador no bloqueante **Sin conexión a Internet — Modo local activo** y mantiene la interfaz operativa. | `RF08`, `RF-014`, `RNF01`, `RNF02` |
| **P04** | **Cierre total y arranque en frío offline** | Manteniendo el modo avión activo, cerrar completamente StampGo desde el administrador de tareas de Android y volver a abrirla desde su ícono. | La aplicación inicia sin depender del servidor, restaura la sesión válida desde `secure-session-store` y carga `S02` sin pantallas en blanco ni errores fatales. | `RF05`, `RF06`, `RF-004`, `RNF01`, `RNF11` |
| **P05** | **Navegación y consulta/operación offline** | Sin conexión, navegar por `S02` y `S04` (listado y detalle de eventos), abrir `S05` como asistente para visualizar el código QR guardado, y abrir `S03`/`S06` como organizador para consultar el padrón descargado y escanear un QR válido marcándolo localmente como `USED`. | Los listados, detalles, códigos QR y padrón se consultan desde `local-store` con su fecha de última actualización; el escaneo QR persiste `USED` y `PENDING_SYNC` en disco sin tráfico de red. | `RF05`, `RF07`, `RF10`, `RF-009`, `RF-012`, `RF-013` |
| **P06** | **Degradación controlada en escritura remota** | Manteniendo el modo avión activo, intentar ejecutar en `S04` la compra/emisión de un nuevo ticket (o en `S03` la creación de un nuevo evento). | La aplicación bloquea o rechaza limpiamente la operación informando que requiere confirmación del servidor; **no** comunica éxito inexistente ni crea tickets o eventos falsos. | `RF11`, `RF-015`, `RNF02`, `RNF08` |
| **P07** | **Restablecimiento de red y sincronización** | Desactivar el modo avión para restablecer el acceso a Internet y observar la sincronización automática o accionar la actualización manual en la app. | Se restablece la comunicación con `remote-api`, los check-ins en cola `PENDING_SYNC` pasan a `SYNCED` en el servidor, se refrescan los datos locales y se actualiza `lastSyncedAt`. | `RF09`, `RF10`, `RF-016`, `RNF08` |
| **P08** | **Cambio en servidor reflejado localmente** | Modificar un dato en el servidor (ej. creación de un nuevo evento, ajuste de `cutoffAt` dentro del margen de ±24 h o nuevo participante inscrito desde otra sesión) y ejecutar actualización en StampGo. | El cambio remoto se descarga, se visualiza en la interfaz móvil y persiste en `local-store` (verificable desconectando nuevamente la red). | `RF04`, `RF05`, `RF09`, `RF-007`, `RF-009`, `RF-016` |
| **P09** | **Caída del backend con Internet activo** | Mantener Wi-Fi o datos móviles activos en el teléfono (con navegación a sitios externos operativa), detener el servicio `remote-api` y navegar/intentar refrescar o crear un evento en StampGo. | Al agotarse el timeout finito, la app diferencia el fallo mostrando **Servidor temporalmente no disponible**, no se cierra ni se congela, bloquea escrituras remotas sin falso éxito y mantiene disponibles `S02`, `S05` (QR) y `S06` (check-in local). | `RF07`, `RF08`, `RF11`, `RF-014`, `RF-015`, `RNF01`, `RNF02`, `RNF06` |
| **P10** | **Recuperación del backend sin reinstalar** | Volver a iniciar el servicio `remote-api` y accionar actualizar/sincronizar desde la aplicación ya abierta o instalada en el dispositivo. | La aplicación recupera la comunicación normal, procesa sincronizaciones pendientes y refresca datos sin requerir reinstalación, borrado de almacenamiento ni nuevo login forzado. | `RF09`, `RF-016`, `RNF02` |

> [!IMPORTANT]
> **Diferenciación obligatoria de fallos distribuidos (`P03` vs. `P09`):** contar con Wi-Fi o datos móviles en el teléfono no implica que el servidor esté operativo. La suite de evidencias debe demostrar explícitamente ambos escenarios por separado: pérdida de red del dispositivo (`OFFLINE_NO_NETWORK`) e indisponibilidad del backend remoto (`REMOTE_UNAVAILABLE`).

---

## 5.2 Escenarios complementarios del dominio StampGo (`D01`–`D03`)

Para certificar las reglas críticas de negocio definidas en [CONTEXTO.md](../../CONTEXTO.md) y `RF12`, el plan incorpora tres pruebas funcionales específicas del dominio:

| Prueba | Escenario de negocio | Procedimiento | Resultado esperado | Requisitos |
| :--- | :--- | :--- | :--- | :--- |
| **D01** | **Rechazo de QR duplicado e inválido en puerta (offline)** | En modo avión en `S06`, escanear por segunda vez un código QR ya validado (`USED`) —incluso tras cerrar y reabrir la app— y luego escanear un QR ajeno al evento. | En el segundo escaneo del ticket usado se rechaza el acceso mostrando alerta de **TICKET YA UTILIZADO** con la hora del primer ingreso; en el QR ajeno se rechaza como **TICKET INVÁLIDO**. | `RF-013`, `RNF08` |
| **D02** | **Comisión exacta del 8% y rechazo en pago simulado** | En línea en `S04` sobre un evento pagado (ej. `$10.00`), verificar desglose (`$10.00` + `$0.80` = `$10.80`), enviar primero una tarjeta de prueba de rechazo y luego una tarjeta de prueba de aprobación. | Con la tarjeta de rechazo el servidor responde `DECLINED` sin emitir QR ni descontar cupo; con la de aprobación confirma `$10.80`, emite el ticket con `qrToken` único y lo guarda para uso offline. | `RF-011`, `RNF03`, `RNF07` |
| **D03** | **Cierre de sesión y aislamiento multiusuario** | Con el usuario `U1` autenticado y tickets locales guardados, ejecutar cerrar sesión en la app y luego iniciar sesión con otro usuario `U2` en el mismo teléfono. | Al cerrar sesión se invalidan credenciales y se limpian los tickets/padrones locales de `U1`; `U2` no puede acceder a ningún QR ni padrón perteneciente a `U1`. | `RF12`, `RF-005`, `RNF07` |

---

## 5.3 Criterios de ejecución y registro de evidencias

1. **Dispositivo de validación:** las pruebas `P01`–`P10` deben evidenciarse sobre la `APK` compilada e instalada en Android (no sobre un navegador de escritorio ni ejecutando código en modo desarrollo conectado por cable al bundler).
2. **Trazabilidad y bitácora:** cada prueba ejecutada se documentará en `docs/evidencias/` (y su resumen en `README.md`) adjuntando capturas o fragmentos del video, marcas temporales, estado observado en la interfaz móvil, registros sanitizados de `RNF10` y verificación del estado persistido en `remote-db` tras la sincronización (`P07`, `P08`, `P10`).
3. **Aislamiento entre pruebas:** partir de cuentas y eventos de prueba con identificadores claros para que los conteos de cupo, estados de corte y contadores de check-in (`ISSUED`, `USED`, `PENDING_SYNC`, `SYNCED`) sean auditables sin ambigüedad.

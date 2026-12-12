# Especificación Visual y Estados de Pantallas Móviles (`S01`–`S06`)

> Referencia de soporte para `.agents/skills/mobile-ui-design/SKILL.md`. Mientras se elabora `docs/wireframes/WIREFRAMES.md`, esta guía fija los tokens semánticos y la anatomía obligatoria derivada del SRS.

## 1. Familia de tokens semánticos requeridos (agnóstica al framework)

Sea en ThemeData (Flutter), StyleSheet/Tokens (React Native) o CSS Variables (Capacitor/PWA), el sistema de diseño debe exponer estos roles semánticos sin colores literales en componentes:

- **Superficies:** `surface-bg` (fondo base), `surface-card` (tarjetas de evento/ticket), `surface-elevated` (hojas modales/resumen de pago), `surface-qr-safe` (blanco/marfil de alto contraste exclusivo para el lienzo del QR y su `quiet zone`).
- **Texto e iconografía:** `ink-primary` (contraste `>= 7:1`), `ink-secondary` (`>= 4.5:1`), `ink-muted` (solo metadatos complementarios, nunca menor a `4.5:1` en sellos `lastSyncedAt`), `border-control` (`>= 3:1`).
- **Estados semánticos (acompañados siempre de ícono + etiqueta textual, nunca solo color):**
  - `status-online`: conectado y confirmado por servidor.
  - `status-offline`: sin red en dispositivo (`OFFLINE_NO_NETWORK`) — operación local activa.
  - `status-remote-down`: red activa pero servidor no disponible (`REMOTE_UNAVAILABLE`).
  - `status-pending-sync`: check-in guardado en disco local pendiente de sincronizar (`PENDING_SYNC`).
  - `verdict-valid`: ingreso QR aprobado en primera lectura (`ISSUED → USED`).
  - `verdict-duplicate`: rechazo por ticket ya utilizado (destaca `checkedInAt` previo).
  - `verdict-invalid`: rechazo por QR desconocido o de otro evento.

## 2. Anatomía y controles clave por pantalla (`RF-002`)

| Pantalla | Jerarquía superior | Contenido central | Barra / Acción primaria inferior (Thumb Zone) |
| :--- | :--- | :--- | :--- |
| **S01 · Acceso y Registro** | Marca StampGo + chip estado de red | Selector Login/Registro, campos con validación en línea (`correo`, `contraseña`, `nombre`) | Botón primario `>= 48dp` (deshabilitado con aviso claro si no hay conexión) |
| **S02 · Explorar y Mis Eventos** | Banner conectividad + `Última actualización` + acción refrescar/logout | Pestañas `Explorar` / `Organizados por mí`, tarjetas con precio (`Gratis` o `$X.XX`), estado (`OPEN` / `CUTOFF_CLOSED`) | Navegación inferior `Eventos` ↔ `Mis Tickets` + acción `Crear evento` |
| **S03 · Crear / Administrar Evento** | Estado del evento + reloj/fecha de corte (`cutoffAt`) | Formulario de creación o panel del organizador: inscritos, ajuste de corte (`±24 h`), estado del padrón local (`rosterDownloadedAt`) | `Guardar` / `Descargar padrón cerrado` / `Abrir escáner Check-in (S06)` |
| **S04 · Detalle y Pago Simulado (8%)** | Sello de estado (`OPEN`/`CUTOFF_CLOSED`) + banner de pago simbólico | Datos del evento, tabla `tabular-nums` (`Base` + `Comisión 8%` = `Total`) y campos/perfiles de tarjeta de prueba | `Obtener ticket gratuito` o `Simular pago y emitir QR` (sujeto a `RF-015`) |
| **S05 · Mis Tickets y Visor QR** | Banner offline-ready + `Última actualización` | Lista de entradas propias y vista detalle con tarjeta de boleto, lienzo `surface-qr-safe`, código corto legible y estado (`ISSUED`/`USED`) | Acción rápida de brillo / cierre de vista detalle (100% funcional en modo avión) |
| **S06 · Escáner Check-in Offline** | Contadores en vivo (`Ingresados / Total` + chip `Pendientes sync: N`) | Visor de cámara con marco guía + tarjeta inferior inmediata del último veredicto (`VÁLIDO`, `YA UTILIZADO a las HH:mm`, `INVÁLIDO`) | Botón `Sincronizar ahora` (activo al detectar servidor) + pausa/linterna de cámara |

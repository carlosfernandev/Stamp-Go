---
name: mobile-ui-design
description: "Trigger: diseño móvil, mobile UI, pantallas S01-S06, UX táctil, design tokens, visor QR, wireframes. Design and style StampGo mobile screens."
license: Apache-2.0
metadata:
  author: "carlosfernandev"
  version: "1.0"
---

## Activation Contract

Carga esta skill al diseñar wireframes, definir tokens visuales, maquetar o estilizar cualquiera de las pantallas móviles de **StampGo** (`S01`–`S06`), componentes táctiles, banners de estado offline, visor de código QR (`S05`) o interfaz del escáner de puerta (`S06`).

## Hard Rules

- Centraliza colores, tipografía, espaciado, radios y elevación en **design tokens semánticos**; prohibido escribir valores hexadecimales sueltos en pantallas o crear hojas de estilo monolíticas (> 120 líneas por archivo de estilos).
- Diseña para operación móvil real a una mano (`RNF05`): áreas táctiles mínimas de `48x48 dp`, separación mínima de `8 dp` entre acciones destructivas/primarias, respeto estricto de `SafeArea` (notch, barra de estado, gestos inferiores) y desplazamiento automático ante teclado virtual.
- Garantiza contraste WCAG AA: texto normal `>= 4.5:1`, controles/bordes interactivos `>= 3:1`, y aplica números tabulares (`tabular-nums`) en precios, desglose de comisión del `8%`, contadores de cupo/aforo (`USED / TOTAL`) y sellos `lastSyncedAt`.
- Renderiza siempre el código QR del asistente (`S05`) sobre un **contenedor claro de alto contraste con zona silenciosa (`quiet zone >= 4 módulos`)**, incluso cuando la interfaz general use tema oscuro, para asegurar lectura óptica inmediata en puertas con baja iluminación, acompañado del identificador legible de respaldo.
- Muestra de forma no bloqueante en todas las vistas de datos (`S02`–`S06`) el estado de comunicación (`En línea`, `Sin conexión — Modo local`, `Servidor no disponible`) junto con `Última actualización: YYYY-MM-DD HH:mm` y etiquetas diferenciadas entre `Confirmado` y `Pendiente de sincronizar` (`RF-014`, `RNF08`).
- En `S04` (pago simulado con comisión del `8%`), exhibe siempre el desglose explícito (`Precio base + Comisión 8% = Total`) y un aviso destacado: **"Entorno de pago simulado — No ingresar tarjetas reales"** (`RF-011`, `RN-17`).

## Decision Gates

| Pantalla / Escenario | Patrón visual obligatorio |
| :--- | :--- |
| `S06` · Escaneo QR válido (`ISSUED → USED`) | Panel de confirmación de alto contraste (**INGRESO VÁLIDO**), nombre del asistente, vibración/feedback háptico corto y actualización inmediata del contador `Ingresados` y `Pendientes de sync` |
| `S06` · Escaneo QR duplicado (`USED` previo, `D01`) | Panel de rechazo inconfundible (**TICKET YA UTILIZADO**), nombre del titular y hora exacta del ingreso anterior (`checkedInAt`), sin cerrar la cámara para el siguiente asistente |
| `S06` · Escaneo QR ajeno o malformado | Panel de rechazo (**TICKET INVÁLIDO / NO PERTENECE AL EVENTO**) con acción de continuar escaneando |
| Acción remota cuando `OFFLINE_NO_NETWORK` o `REMOTE_UNAVAILABLE` | Deshabilitar o interceptar CTA remoto explicando que requiere confirmación del servidor (`RF-015`), manteniendo activos los flujos locales (`S05`, `S06`, lectura `S02`/`S04`) |
| Carga remota en curso (`RNF06`) | Esqueleto o indicador de progreso acotado al control sin congelar la navegación; liberar siempre al vencer el timeout finito |

## Execution Steps

1. Consulta `docs/wireframes/WIREFRAMES.md` (cuando exista) y `references/screen-specs.md` para verificar jerarquía y estados de la pantalla objetivo (`S01`–`S06`).
2. Consume únicamente tokens semánticos del sistema de diseño móvil (`surface`, `ink`, `accent`, `status-online`, `status-offline`, `status-warning`, `status-valid`, `status-danger`).
3. Implementa los cinco estados visuales obligatorios de cada vista con datos: `loading`, `ready-online`, `ready-offline-cached`, `empty` y `error-degraded`.
4. Verifica accesibilidad táctil (`>= 48dp`), etiquetas para lectores de pantalla en botones de ícono/escáner y ausencia de desbordamientos en anchos móviles compactos (`360 dp`).

## Output Contract

Al crear o modificar pantallas/componentes móviles, reporta:
- Pantallas (`S01`–`S06`) y componentes reutilizables creados o actualizados.
- Tokens consumidos y cómo se resolvieron los estados `offline-cached`, `pending-sync` y `error-degraded`.
- Verificación de contraste (especialmente en `S05` QR y `S06` veredictos de puerta) y ergonomía táctil (`>= 48dp`).

## References

- `references/screen-specs.md` — anatomía funcional, tokens semánticos base y matriz de estados por pantalla `S01`–`S06`.
- `../../../docs/SRS/03-requisitos-funcionales/README.md` — mapa de pantallas `S01`–`S06` (§3.2) e índice de bloques `B1`–`B4` (`RF-002`, `RF-011`–`RF-015`).
- `../../../docs/SRS/04-requisitos-no-funcionales-y-despliegue.md` — criterios `RNF05` (usabilidad), `RNF06` (rendimiento UI) y `RNF08` (diferenciación visual de integridad).

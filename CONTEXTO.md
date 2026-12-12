# App de generación y gestión de tickets

Dec 10, 2026 · @Pau

## Descripción general

Aplicación móvil para generar y gestionar tickets digitales con código QR, que reemplaza a los tickets físicos. Un organizador crea su evento, los asistentes obtienen su QR en la app y en la entrada se escanea y se invalida, incluso sin internet.

Está pensada para quienes organizan fiestas privadas, conciertos, convenciones, concursos de disfraces u otros eventos. Todo el proceso lo puede gestionar la misma persona desde su cuenta.

**Problema que resuelve:** los tickets físicos hay que imprimirlos y repartirlos, se pierden y se pueden falsificar o reutilizar, y el control en la puerta es manual.

## Usuarios y funcionalidades

| Rol | Qué puede hacer |
| --- | --- |
| Organizador | Crear y administrar sus eventos, definir la fecha de corte, ver los participantes, descargar la lista y hacer el check-in |
| Asistente | Registrarse, obtener su ticket (con pago simulado si aplica) y consultar su código QR |

Solo el creador del evento puede hacer el check-in, desde su propia cuenta.

## Check-in y modo offline

El check-in funciona sin internet porque la lista de participantes se descarga antes, una vez cumplida la fecha de corte. El asistente también puede ver su QR sin internet, porque el ticket queda guardado en su teléfono al reservarlo.

1. El organizador crea el evento y define la fecha de corte, que luego puede mover dentro de un margen razonable (por ejemplo, 1 día).
2. Los asistentes obtienen su ticket antes de esa fecha.
3. Al llegar el corte se cierra la lista y el organizador la descarga en su teléfono (requiere internet).
4. En la puerta escanea cada QR y la app lo valida contra la lista local.
5. Un QR válido se marca como usado; si se escanea otra vez, se rechaza.
6. Al recuperar la conexión, la app sincroniza los ingresos con el servidor.

Como hay un solo punto de check-in, no hace falta resolver conflictos entre varios dispositivos. Cada QR debe contener un identificador único y difícil de adivinar.

## Pagos simulados y comisión

Habrá eventos gratuitos y pagados. En los gratuitos el ticket se emite directamente; en los pagados se cobra una comisión por gestionar el pago. La comisión es del 8 % sobre el precio del ticket y la paga el asistente, para cubrir el procesamiento con tarjeta (referencia: PayPhone cobra [5 % más IVA](https://www.payphone.app/business)) y mantener la infraestructura.

El módulo de pagos, incluida la comisión, es simbólico: imita de forma simplificada el pago con una tarjeta tipo Visa o Mastercard, sin mover dinero real.

- El asistente ingresa datos de una tarjeta de prueba.
- El sistema simula la aprobación o el rechazo.
- Solo si se aprueba, se genera el ticket con su QR.
- No se piden ni se guardan datos de tarjetas reales.

## Alcance de la primera versión

El objetivo es una app pequeña y simple, centrada en que el check-in funcione bien sin conexión.

| Incluido | Fuera por ahora |
| --- | --- |
| Creación y gestión de eventos gratuitos y pagados | Varios puntos o personas de check-in |
| Tickets con QR | Roles de personal o colaboradores |
| Lista descargable y escaneo offline | Pagos reales |
| Pago simulado con comisión |  |

### Decisiones pendientes

- [ X ] Nombre definitivo de la aplicación. -> se va a llamar StampGo

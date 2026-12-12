---
name: data-validation
description: "Trigger: validación de datos, formularios, REST 422, payload QR, tarjeta de prueba, comisión 8%. Enforce client and server input validation."
license: Apache-2.0
metadata:
  author: "carlosfernandev"
  version: "1.0"
---

## Activation Contract

Carga esta skill al implementar o revisar formularios móviles (`S01`, `S03`, `S04`), decodificación del escáner QR (`S06`), DTOs/esquemas de entrada en `backend/`, cálculo de comisión del `8%`, reglas de fecha de corte o manejo de respuestas de validación (`HTTP 422`).

## Hard Rules

- Aplica **doble validación obligatoria** derivada de una única fuente contractual (`docs/SRS/03-requisitos-funcionales/README.md` y bloques `B1`–`B4`, junto con `docs/SAD/03-datos-y-contratos.md`):
  1. **Preventiva en cliente móvil:** normaliza entradas (`trim`), restringe teclados móviles (`email`, `numeric`) y valida rangos antes de enviar.
  2. **Autoritativa en `remote-api`:** revalida el `100%` de campos, tipos, rangos y permisos antes de tocar `remote-db`, devolviendo `HTTP 422` estructurado por campo ante cualquier violación.
- Representa y calcula todo monto monetario en **centavos enteros (`int >= 0`)**, nunca en coma flotante binaria: `feeAmountCents = round_half_up(basePriceCents * 8 / 100)` y `totalAmountCents = basePriceCents + feeAmountCents` (`RN-16`, `RNF03`).
- Bloquea y descarta números de tarjetas reales (`RN-17`): el módulo de pago simulado acepta únicamente tarjetas/perfiles de prueba documentados, no persiste PAN completo ni CVV en disco local, logs ni base de datos remota (como máximo marca de prueba y últimos 4 dígitos simbólicos).
- En el escáner `S06`, trata toda cadena leída desde un código QR como **entrada externa no confiable**: valida longitud máxima, estructura JSON (`v`, `eventId`, `ticketId`, `qrToken`) y formato del token antes de consultar `local-store`, evitando excepciones no controladas ante QRs ajenos o maliciosos (`RNF02`).
- Verifica las invariantes temporales en servidor con reloj UTC: al crear evento `cutoffAt <= startsAt` y futura (`RN-09`); al mover corte `|newCutoffAt - originalCutoffAt| <= 24 horas`, `newCutoffAt <= startsAt` y cero check-ins iniciados (`RN-10`).

## Decision Gates

| Entrada evaluada | Criterio de aceptación / rechazo |
| :--- | :--- |
| Evento `FREE` vs. `PAID` (`RF-006`) | `FREE` exige `basePriceCents == 0`; `PAID` exige `basePriceCents > 0` y `capacity >= 1`. Rechazar combinaciones mixtas con `422` |
| Solicitud de emisión/compra (`RF-010`, `RF-011`) | Rechazar con `409` si `now >= cutoffAt` (`CUTOFF_CLOSED`), si no hay cupo o si el asistente ya posee ticket para ese `eventId` |
| Cadena decodificada por cámara en `S06` (`RF-013`) | Si no cumple el esquema de payload QR o `eventId` no coincide: clasificar como `TICKET INVÁLIDO` sin lanzar excepción ni tocar disco |
| Lote `Checkins.SyncBatch` (`RF-016`) | Validar propiedad del creador del evento, pertenencia de `ticketId`+`qrToken` y `checkedInAt` ISO-8601 UTC; procesar duplicados de forma idempotente |

## Execution Steps

1. Clasifica cada campo según el catálogo semántico de `references/validation-catalog.md`.
2. Declara el esquema de validación en el borde de `remote-api` con respuesta estándar `422` (`{ "message": "...", "errors": { "campo": ["motivo"] } }`) y su espejo en `app-domain` del cliente móvil.
3. Mapea en `mobile-ui` los errores `422` al campo exacto del formulario sin borrar lo que el usuario ya escribió.
4. Escribe pruebas unitarias para bordes numéricos/temporales (`8%` en centavos, `±24 h` de corte, QR malformado y rechazo `422`).

## Output Contract

Al implementar validaciones gobernadas por esta skill, reporta:
- Campos y reglas semánticas validadas en cliente móvil y en backend.
- Formato de error devuelto (`422` / `409` / veredicto local de escáner) y sanitización aplicada en logs (`RNF10`).
- Casos borde probados (montos en centavos, fechas de corte y payloads QR inválidos).

## References

- `references/validation-catalog.md` — tipos semánticos, fórmulas exactas en centavos, formato de `qrToken` y esquema `HTTP 422`.
- `../../../docs/SRS/03-requisitos-funcionales/README.md` — índice de bloques `B1`–`B4` (reglas `RN-01` a `RN-25`) y contratos lógicos (§3.3).

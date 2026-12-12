# Catálogo de Validación Semántica — StampGo

> Referencia de soporte para `.agents/skills/data-validation/SKILL.md`.

## 1. Reglas por tipo de dato semántico

| Tipo semántico | Campos en StampGo | Regla exacta (cliente y servidor) |
| :--- | :--- | :--- |
| **Nombre de persona** | `fullName` (`RF-003`) | `trim()`, letras Unicode, espacios simples, apóstrofe o guion; longitud `2..80`. |
| **Correo electrónico** | `email` (`RF-003`) | `trim()`, minúsculas normalizadas, formato RFC estándar, longitud `<= 120`. |
| **Contraseña** | `password` (`RF-003`) | Longitud `8..72` caracteres; nunca loguear ni almacenar en texto plano (`RN-04`, `RNF10`). |
| **Texto descriptivo** | `title` (`3..100`), `location` (`3..140`), `description` (`0..1000`) | `trim()`, sin caracteres de control invisibles excepto saltos de línea en `description`. |
| **Aforo (`capacity`)** | Cupo máximo del evento (`RF-006`) | Entero estricto `>= 1` y `<= 50000`. |
| **Montos en centavos** | `basePriceCents`, `feeAmountCents`, `totalAmountCents` | Entero no negativo. En `PAID`: `basePriceCents >= 50` (o mínimo definido en `SAD`); `feeAmountCents = (basePriceCents * 8 + 50) // 100`; `totalAmountCents = basePriceCents + feeAmountCents`. |
| **Fechas UTC** | `startsAt`, `cutoffAt`, `checkedInAt` | Cadena `ISO-8601` con zona UTC (`Z`). Al crear: `now < cutoffAt <= startsAt`. Al ajustar: `abs(newCutoffAt - originalCutoffAt) <= 86400 s`, `newCutoffAt <= startsAt`. |
| **Tarjeta simbólica** | Formulario de prueba (`RF-011`) | Aceptar únicamente prefijos/números de prueba documentados (aprobación/rechazo), `MM/AA` numérico válido y código de 3–4 dígitos; descartar en memoria tras evaluar y prohibir persistencia de PAN/CVV (`RN-17`). |
| **Payload QR (`S06`)** | `v`, `eventId`, `ticketId`, `qrToken` | Cadena `<= 512 bytes`, JSON válido con `v === 1`, IDs con formato esperado y `qrToken` opaco Base64URL/Hex de `>= 128 bits` (`>= 22` caracteres Base64URL). |
| **Enumeraciones** | `modality` (`FREE`/`PAID`), `eventStatus` (`OPEN`/`CUTOFF_CLOSED`), `ticketStatus` (`ISSUED`/`USED`) | Comparación exacta contra el conjunto cerrado del contrato; prohibido coercionamiento silencioso. |

## 2. Envoltorio estándar de rechazo de validación (`HTTP 422`)

```json
{
  "code": "VALIDATION_ERROR",
  "message": "Uno o más campos no cumplen las reglas del contrato.",
  "errors": {
    "cutoffAt": [
      "La fecha de corte no puede desplazarse más de 24 horas respecto a la fecha original."
    ]
  }
}
```

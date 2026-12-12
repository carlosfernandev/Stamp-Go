# ADR-004 · Tokens QR criptográficos de 256 bits y pasarela simbólica en centavos enteros (`+8%`)

- **Estado:** Aceptada
- **Fecha:** 2026-12-12
- **Alcance:** Núcleo obligatorio
- **Requisitos / Pruebas relacionadas:** `RF04`, `RF11`, `RF-006`, `RF-008`, `RF-010`–`RF-013`, `RF-015`, `RNF03`, `RNF07`, `RNF08`, `P02`, `P05`, `P06`, `D01`, `D02`

---

## 1. Contexto

Según [CONTEXTO.md](../../CONTEXTO.md), StampGo debe resolver dos problemas críticos del negocio real:
1. Evitar la falsificación, adivinación o reutilización de entradas durante el escaneo en puerta **sin conexión a Internet** (`RF-013`, `D01`).
2. Cobrar en eventos pagados una **comisión de servicio del `8%`** sobre el precio del ticket (asumida por el asistente) mediante un módulo simbólico de pago con tarjetas de prueba que imite aprobación y rechazo sin mover dinero real, sin pedir ni guardar datos de tarjetas reales (`RN-17`) y sin emitir jamás tickets falsos cuando no hay confirmación del servidor (`RF11` / `RF-015`).

## 2. Decisión

1. **Generación e invariante del código QR (`qr_token` opaco de 256 bits):**
   - Al emitir un ticket confirmado (`FREE` o `PAID` aprobado), `stampgo-api` genera `qr_token` usando el generador criptográfico del sistema operativo (`secrets.token_urlsafe(32)`, **256 bits de entropía**, 43 caracteres Base64URL sin padding) con índice `UNIQUE` en PostgreSQL.
   - El código QR renderizado offline por Flutter (`qr_flutter`) codifica un JSON compacto versionado: `{"v":1,"eventId":"<uuid>","ticketId":"<uuid>","qrToken":"<43-chars>"}`.
   - Tras cumplirse `cutoffAt`, el padrón descargado por el creador del evento (`RF-008`) incluye los `qr_token` válidos del evento en SQLite (`closed_roster_entries`), permitiendo validación offline exacta e instantánea sin exponer claves privadas de firma en los teléfonos de los asistentes.
2. **Aritmética monetaria entera en centavos (`+8%`):**
   - Todos los montos en PostgreSQL, SQLite, contratos JSON y lógica Dart/Python se expresan en **centavos enteros (`int >= 0`)**.
   - La comisión del `8%` se calcula de forma determinista con redondeo *half-up* al centavo más cercano mediante aritmética entera: `fee_amount_cents = (base_price_cents * 8 + 50) // 100` y `total_amount_cents = base_price_cents + fee_amount_cents`.
3. **Motor determinista y sin estado sensible para tarjetas de prueba:**
   - El endpoint `POST /api/v1/events/{event_id}/tickets/purchase` recibe un perfil/token o número de **tarjeta de prueba documentada** (por ejemplo, tarjetas simbólicas de prueba prefijadas para `APPROVED`, `DECLINED_INSUFFICIENT_FUNDS` y `DECLINED_EXPIRED`), evalúa la regla en memoria, descarta el número completo y el código de seguridad sin escribirlos en logs ni en disco, y persiste en `simulated_payments` únicamente `card_brand`, `card_last4_test`, `status`, `rejection_reason` y los tres montos en centavos.

## 3. Alternativas evaluadas

| Alternativa | Ventajas | Desventajas | Motivo de descarte / elección |
| :--- | :--- | :--- | :--- |
| **`qr_token` CSPRNG de 256 bits validado contra padrón local + centavos enteros** | Imposible de adivinar por fuerza bruta (`2^256`); verificación SQLite `O(1)` en puerta; cero claves criptográficas secretas distribuidas en la APK; cálculo exacto del `8%` sin errores `IEEE 754`. | Exige haber descargado el padrón cerrado tras la fecha de corte (`RF-008`). | **Elegida.** Se alinea 1:1 con el flujo de corte y padrón descargable definido en `CONTEXTO.md`. |
| **QR con ID secuencial o hash del correo del asistente** | Payload corto. | Trivial de falsificar o enumerar por un atacante generando QRs consecutivos en puerta offline. | Descartada por vulnerar `CONTEXTO.md` (*"difícil de adivinar"*) y `RNF07`. |
| **Montos en `float` / `double` y aprobación local optimista del pago** | Menos conversión visual a formato `$X.XX`. | Errores de redondeo binario (`19.99 * 0.08`) y violación directa de `RF11` (`P06`) si se aprueba un pago sin confirmación del servidor. | Descartada por comprometer precisión contable y degradación controlada. |

## 4. Consecuencias y compromisos

- **(+) Positivas:** seguridad real contra boletos falsificados o repetidos en modo avión; trazabilidad exacta al centavo entre precio base, comisión del `8%` y total cobrado simbólicamente; cumplimiento estricto de `RN-17` (cero PAN/CVV reales).
- **(-) Compromisos / Riesgos:** un asistente que intente falsificar o presentar un QR corrupto o de otra aplicación podría enviar basura arbitraria al decodificador de cámara en `S06`.
- **Mitigación:** el parser de `S06` valida tamaño (`<= 512 bytes`), estructura JSON y versión `v == 1` dentro de un bloque defensivo antes de consultar SQLite, traduciendo cualquier entrada ajena al veredicto controlado `TICKET INVÁLIDO` (`RNF02`).

## 5. Verificación y evidencia

- **`D01` y `P05`:** pruebas en modo avión con QR válido (aprobado en primera lectura), segundo escaneo del mismo QR (rechazado con timestamp previo) y QR externo/adulterado (rechazado sin excepción).
- **`D02` y `P06`:** prueba automatizada y funcional en `S04` comprobando cálculo exacto del `8%` en centavos, rechazo `DECLINED` sin emisión de ticket, aprobación `APPROVED` con emisión atómica de `qr_token` y bloqueo en modo avión sin éxito falso.

# Roadmap Paulo · Resolución de issues `owner:Paulo` y dependencias del equipo

**Responsable:** Paulo (`@Soulsilver-awsd` en GitHub) · **Issues propias:** #6, #11, #13, #17 (como `A/R`) y participación `R` en #18 y #20
**Referencias:** [03-issues-github.md](./03-issues-github.md) · [01-matriz-raci.md](./01-matriz-raci.md) · [02-matriz-trazabilidad.md](./02-matriz-trazabilidad.md) · `AGENTS.md`
**Origen:** versión original creada el 2026-12-15 y recuperada del stash `roadmap-paulo-fuera-de-stg03`; actualizada al estado real tras el merge del PR #26 (STG-05).
**Estado general:** 6 de 20 issues cerradas (#1, #2, #3, #4, #5, #8). Backend de base completo (infra, modelos, núcleo, auth, eventos); emisión de tickets y pago (`STG-06`) aún pendientes. Móvil solo inicializado (`STG-08`): existen los *stubs* de `S01`–`S06`, sin lógica real (`sqflite`, Keystore, sonda de conectividad y pantallas).

> Orden estricto por dependencias declaradas en cada issue. No se empieza un ticket si su criterio de entrada no está mergeado en `main` (o, como excepción operativa, en la rama del PR bloqueante, con rebase obligatorio al mergear). Los niveles (§2) indican qué issues pueden avanzar **en paralelo** y cuáles son **secuenciales**.

---

## 1. Estado actual del proyecto (snapshot 2026-12-15)

| Área | Hecho (`main`) | Pendiente |
| :--- | :--- | :--- |
| Infra/base | #1 Docker Compose + `.env.example`; #2 modelos SQLAlchemy/Alembic; #3 núcleo FastAPI (JWT/bcrypt, 422, `/health`) | — |
| Backend negocio | #4 `/auth/*`; #5 `/events/*`, corte ±24 h y `/roster` (PR #26) | #6 tickets + pago `+8%` + `qr_token`; #7 sync idempotente de check-ins |
| Móvil base | #8 Flutter 4 capas, `go_router`, `dio`, tokens, *stubs* `S01`–`S06` | #9 `sqflite` + Keystore; #10 `ConnectivityProbe` dual |
| Móvil flujos | — | #11 `S01`; #12 `S02/S03`; #13 `S04`; #14 `S05`; #15 `S06` |
| Entrega | — | #16 `stampgo.apk` + P01; #17/#18 evidencias; #19 README/release; #20 video/PDF |

## 2. Grafo de dependencias de las 14 issues restantes

| Nivel | Issue | Título (resumen) | Owner (`A`) | Depende de | Estado de desbloqueo |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **0 — Listas ya** | #6 `STG-06` | Emisión gratuita + pago simulado `+8%` + `qr_token` 256-bit | **Paulo** | #2, #3, #4, #5 | ✅ Todas cerradas → **empezar aquí** |
| **0 — Listas ya** | #7 `STG-07` | `POST /events/{id}/checkins/sync` idempotente | Angel | #2, #3, #4, #5 | ✅ Todas cerradas (paralelo a #6) |
| **0 — Listas ya** | #9 `STG-09` | `sqflite` + Keystore (`flutter_secure_storage`) | Angel | #8 | ✅ Cerrado (paralelo a #6/#7) |
| **0 — Listas ya** | #10 `STG-10` | `ConnectivityProbe` dual + banner + `lastSyncedAt` | Angel | #8 (+#3 en pruebas) | ✅ Cerrado (paralelo; junto a #9 desbloquea toda la UI) |
| 1 | #11 `STG-11` | Pantalla `S01` (auth, `RF-015`, arranque en frío) | **Paulo** | #4, #8, **#9, #10** | 🔒 Bloqueada por #9 y #10 (Angel) |
| 2 | #12 `STG-12` | Pantallas `S02`/`S03` (eventos, corte, padrón) | Carlos | #5, #8, #9, #10, **#11** | 🔒 Solo falta #11 tras #9/#10 |
| 3 | #13 `STG-13` | Pantalla `S04` (detalle, `8%`, tarjeta prueba, bloqueo offline) | **Paulo** | #6, #8, #9, #10, #11, **#12** | 🔒 Bloqueada por #6 (propia), #11 (propia), #12 (Carlos) y #9/#10 |
| 3 | #15 `STG-15` | Pantalla `S06` (escáner offline, `D01`, sync) | Angel | #7, #8, #9, #10, **#12** | 🔒 Paralela a #13 una vez cerrado #12 (no depende de #13) |
| 4 | #14 `STG-14` | Pantalla `S05` (Mis Tickets + visor QR offline) | Angel | #8, #9, **#11, #13** | 🔒 Espera a #11 y #13 (el QR de #13 alimenta S05) |
| 5 | #16 `STG-16` | `stampgo.apk` standalone + instalación física (P01) | Carlos | #1, #11, #12, #13, #14, #15 | 🔒 Requiere las 5 pantallas |
| 6 | #17 `STG-17` | Evidencias `P01`–`P06` + `D03` | **Paulo** | #16 (+ #1–#6 levantados) | 🔒 Tras la APK |
| 6 | #18 `STG-18` | Evidencias `P07`–`P10` + `D01`/`D02` | Angel (`R`: Paulo) | #16 (+ #1–#7 levantados) | 🔒 Tras la APK; **paralela a #17** |
| 7 | #19 `STG-19` | `README.md` 14 puntos + Release `v1.0.0` | Carlos | #16, #17, #18 | 🔒 Tras ambas evidencias |
| 8 | #20 `STG-20` | Video 5–8 min (3 voces) + PDF único | Carlos (`R`: Paulo, Angel) | #16, #17, #18, #19 | 🔒 Cierre final |

### Lectura del grafo

- **En paralelo ya mismo (Nivel 0):** #6 (Paulo), #7, #9 y #10 (Angel). Ninguno bloquea a otro; son 2 carriles backend + 2 de base móvil.
- **Cadena crítica secuencial:** #9/#10 → #11 → #12 → #13 (+#15 en paralelo) → #14 → #16 → #17/#18 → #19 → #20. Es la ruta más larga: cualquier retraso en #9/#10 (Angel) o #12 (Carlos) mueve todo el cierre.
- **Para Paulo:** su cadena es **#6 (ya) → #11 (tras Angel #9/#10) → #13 (tras #6+#11+#12) → #17 (tras #16)**, más su apoyo `R` en #18 y #20. Es decir: solo #6 es resoluble *hoy* en solitario; #11 depende de un solo par de issues ajenos (#9/#10) y conviene coordinarlas con Angel desde ya.
- **Excepción operativa** (definida en el roadmap original): si un bloqueo se demora, se puede trabajar desde la rama del PR bloqueante con rebase obligatorio al mergear; nunca commitear sobre `main`.

```mermaid
flowchart LR
  subgraph N0["Nivel 0 · desbloqueadas"]
    I6["#6 STG-06 · Paulo"]
    I7["#7 STG-07 · Angel"]
    I9["#9 STG-09 · Angel"]
    I10["#10 STG-10 · Angel"]
  end
  I9 --> I11["#11 STG-11 · Paulo"]
  I10 --> I11
  I11 --> I12["#12 STG-12 · Carlos"]
  I6 --> I13["#13 STG-13 · Paulo"]
  I12 --> I13
  I12 --> I15["#15 STG-15 · Angel"]
  I7 --> I15
  I13 --> I14["#14 STG-14 · Angel"]
  I11 --> I14
  I13 --> I16["#16 STG-16 APK · Carlos"]
  I14 --> I16
  I15 --> I16
  I12 --> I16
  I16 --> I17["#17 Evid. P01–P06 · Paulo"]
  I16 --> I18["#18 Evid. P07–P10 · Angel/R Paulo"]
  I17 --> I19["#19 README/Release · Carlos"]
  I18 --> I19
  I19 --> I20["#20 Video/PDF · Carlos/R Paulo"]
```

---

## 3. Fases de ejecución de Paulo (actualizadas)

### Fase 0 · Desbloqueo — ✅ cumplida en lo que afecta a backend/móvil base

- [x] #2 `STG-02` mergeado · [x] #8 `STG-08` mergeado · [x] #5 `STG-05` mergeado (PR #26)
- [ ] #9 `STG-09` y #10 `STG-10` (Angel) — **bloquean #11 y, en cascada, #12–#15**
- [ ] #12 `STG-12` (Carlos) — bloquea #13/#15 · [ ] #16 `STG-16` (Carlos) — bloquea #17/#18

### Fase 1 · Backend: núcleo — #3 `STG-03` ✅ Cerrado

- [x] Config por entorno (arranque detenido si falta `JWT_SECRET_KEY`); JWT HS256 72 h + bcrypt sin registrar texto plano
- [x] `GET /api/v1/health` 200 solo si API/DB responden
- [x] Sobre único de error HTTP 422 por campo (SAD/03 §3.3), sin stack traces al cliente
- [x] Logs estructurados correlacionables y sanitizados (RNF10)
- **Desbloqueó:** #4 (y las pruebas de #10).

### Fase 2 · Backend: auth — #4 `STG-04` ✅ Cerrado

- [x] `POST /auth/register` → 201 · 409 duplicado · 422 por campo
- [x] `POST /auth/login` → 200 + sesión/expiración · 401 inválido · 422 mal formado
- [x] `POST /auth/logout` autenticado → 204 best-effort
- [x] Suite `pytest` real (sin mocks ni cuentas sembradas fuera del flujo)
- **Desbloqueó:** #6 (directo) y la API que consumirá #11.

### Fase 3 · Backend: tickets y pago simulado — #6 `STG-06` ▶ Siguiente (Nivel 0)

- **Entrada:** #2, #3, #4 y #5 mergeados ✅ · **Rama:** `feat/stg-06-tickets-pago-simulado-qr`
- [ ] `POST /events/{id}/tickets/free` → 201 solo abierto/gratuito/con cupo/sin duplicado; 409 y 422 según contrato
- [ ] `POST /events/{id}/tickets/purchase` → 201 solo con perfil de prueba aprobado (402 rechazo, 422 fuera de catálogo, 409 cierre/cupo/duplicado); pago en **centavos enteros** (base + 8 % sin flotantes) y cálculo siempre del servidor
- [ ] `qr_token` CSPRNG 256-bit generado en servidor, ticket `ISSUED`, payload QR `v:1` y código corto; nada de tarjeta real persistida (RN-17)
- [ ] `GET /tickets/me` solo tickets confirmados del usuario autenticado
- [ ] Tests: comisión en bordes de redondeo, unicidad asistente-evento y atomicidad cupo/ticket/pago bajo concurrencia (dos compras por el último cupo = exactamente 1 ticket)
- **Salida/DoD:** suite verde de #6. **Desbloquea:** #13 (S04 consume estos endpoints) y libera el Nivel 0 backend junto a #7.

### Fase 4 · Mobile: S01 acceso/sesión — #11 `STG-11` (Nivel 1, tras #9/#10 de Angel)

- **Entrada:** #4 ✅, #8 ✅, #9 y #10 mergeados · **Rama:** `feat/stg-11-s01-acceso-sesion`
- [ ] Login/registro en 4 capas con doble validación; errores 422/401/409 mapeados al campo exacto sin borrar el texto
- [ ] Sin red/sin servidor: alta de sesión nueva bloqueada con aviso (RF-015, cero éxito falso, P06)
- [ ] Arranque en frío offline con sesión vigente (≤ 2 s, P04); sesión expirada vuelve a S01
- [ ] Logout siempre limpia lo local (STG-09) aunque el servidor no responda
- [ ] Tests: login/registro, bloqueo offline y restauración en frío. Ergonomía ≥ 48 dp y estados loading/empty/error
- **Salida/DoD:** ningún camino confirma identidad sin respuesta del servidor. **Desbloquea:** #12 (Carlos) y, en cascada, #13.

### Fase 5 · Mobile: S04 detalle y pago — #13 `STG-13` (Nivel 3, tras #6+#11+#12)

- **Entrada:** #6 ✅ (Fase 3), #8 ✅, #9, #10, #11 y #12 mergeados · **Rama:** `feat/stg-13-s04-pago-simulado`
- [ ] Detalle legible offline desde caché con estado `OPEN`/`CUTOFF_CLOSED` y cupos; acción de emitir bloqueada/ausente si no corresponde
- [ ] Desglose visible en centavos enteros (base + 8 % = total), idéntico al cobro del servidor, y aviso permanente «Entorno de pago simulado — No ingresar tarjetas reales»
- [ ] Emisión gratuita/pagada exige servidor sano: sin red/backend caído se bloquea con la causa real y **cero QR falsos** (RF-015/P06/P09); 402 no crea ticket, 201 persiste el ticket localmente al instante para S05
- [ ] Tests del flujo completo: detalle cacheado, desglose, bloqueo offline, rechazo 402 y aprobación 201 con persistencia
- **Salida/DoD:** en ningún estado de caída aparece ticket no confirmado por el servidor. **Desbloquea:** #14 (S05) y #16.

### Fase 6 · QA: evidencias — #17 `STG-17` (Nivel 6, tras #16; apoyo `R` en #18)

- **Entrada:** todo lo anterior + #16 (APK instalada en Android físico) y backend real levantado · **Rama:** `test/stg-17-evidencias-p01-p06-d03`
- [ ] Preparar **antes** (en paralelo a las Fases 4–5) la plantilla/bitácora por prueba en `docs/evidencias/`; la ejecución solo vale sobre dispositivo físico
- [ ] Ejecutar y documentar **P01–P06 y D03**: pasos reproducibles, capturas/fragmentos con marca temporal, estado observado, logs sanitizados (RNF10) y verificación de persistencia por prueba, con cuentas/eventos semilla identificables
- [ ] P03, P04, P05 y P06 como escenarios separados; D03 con segundo usuario en el mismo teléfono sin acceso a QR/padrón del primero
- **Salida/DoD:** una tercera persona repite cada escenario desde la bitácora y obtiene el mismo resultado. P07–P10/D01/D02 quedan en #18 (Angel `A`, Paulo `R`), no se anticipan aquí.

---

## 4. Resumen de orden

```text
Nivel 0 (ya, en paralelo):   #6 Paulo · #7 Angel · #9 Angel · #10 Angel
Cadena crítica:              #9/#10 ─► #11 ─► #12 ─► #13 ─► #14 ─► #16 ─► #17/#18 ─► #19 ─► #20
En paralelo a mitad:         #15 (tras #12, sin esperar a #13)
Cadena de Paulo:             #6 ─► #11 ─► #13 ─► #17   (+ apoyo R en #18 y #20)
```

**Reglas de cierre (todas las fases):** rama propia desde `main` (o desde la rama del PR bloqueante, con rebase al mergear), nunca commitear sobre `main`; PR que asigna al responsable y referencia su issue (`Closes #N`); DoD verificado con tests/evidencia (no con mocks); secretos solo en `.env`; y actualización de `.agents/STATE.md` al cerrar cada ticket.

# Guion de Video y Defensa Técnica · StampGo (`STG-20`)

> **Duración objetivo:** `6:30 – 7:30 min` (rango exigido: `5–8 min`) · **Participación:** 3 voces (**Carlos**, **Paulo**, **Angel**)  
> **Orden de montaje final:** `1. Carlos (Inicio)` → `2. Paulo` → `3. Angel` → `4. Carlos (Cierre)`  
> **Referencias:** [docs/SRS/06-entregables-y-rubrica.md](../SRS/06-entregables-y-rubrica.md) · [docs/planificacion/README.md](./README.md) · [docs/SRS/05-plan-de-pruebas.md](../SRS/05-plan-de-pruebas.md)

Cada integrante graba su bloque desde su casa sobre **`stampgo.apk` instalada en Android físico** y su instancia local de **`docker compose --env-file .env.example up -d`** (sin mostrar contraseñas, tokens completos ni tarjetas reales en pantalla, conforme a `RNF10`).

---

## Bloque 1 · Contexto, Arquitectura e Instalación (`0:00 – 1:45` · **Carlos**)

- **Puntos obligatorios cubiertos:** `(1)` problema y dominio StampGo, `(2)` tecnología y justificación, `(3)` arquitectura en 4 capas + persistencia local, `(4)` `stampgo.apk` instalada sin USB ni IDE (`P01`).
- **Acciones en pantalla (qué hacer mientras hablás):**
  1. Mostrar brevemente el repositorio en GitHub (`README.md` y diagrama de 4 capas en `docs/SAD/`).
  2. Pasar al teléfono Android físico (sin cable USB conectado): mostrar el ícono y etiqueta **StampGo** en el launcher, abrir la app y dejar visible **`S01 · Acceso StampGo`** con el banner **`En línea`** y la pill `P01 · P02 · P04`.
  3. *(Opcional rápido)* Mostrar la estructura `mobile/lib/` (`presentation` → `domain` → `data/repositories` → `data/datasources`) para reforzar `RNF04`.
- **Guion hablado + frase puente de salida:**
  > *"Hola, soy Carlos. Presentamos **StampGo**, una aplicación móvil Offline First para emitir tickets digitales con código QR y validar el ingreso en puerta sin conexión a Internet. Elegimos **Flutter 3** compilado a APK nativa Android con **FastAPI y PostgreSQL 16** en Docker Compose."*
  >
  > *"En el cliente móvil aplicamos una **arquitectura estricta en 4 capas** (`RNF04`): primero **Presentation** (`S01`–`S06`), que solo dibuja la interfaz y nunca llama directo a red ni a disco; segundo **Domain**, con las entidades inmutables, validaciones preventivas y reglas como el cálculo del `8 %` en centavos; tercero **Repositories**, que coordinan si leer de caché o servidor y manejan la cola `PENDING_SYNC`; y cuarto **Datasources**, con `sqflite` en disco, **Android Keystore** para el JWT y `dio` con timeouts finitos de `4` y `8` segundos. Aquí ven `stampgo.apk` instalada de forma autónoma en un Android físico, sin cable USB ni servidor de desarrollo."*
  >
  > *"Con la APK instalada y operativa, le doy el pase a **Paulo** para que demuestre el registro real, el pago simulado del 8 % y el comportamiento en modo avión."*

---

## Bloque 2 · Consumo Real, Pago `8%` y Degradación Controlada (`1:45 – 3:45` · **Paulo**)

- **Puntos obligatorios cubiertos:** `(5)` autenticación y consumo real (`P02`), `(6)` almacenamiento seguro en Keystore/SQLite, `(7)` activación de modo avión (`P03`), `(9)` degradación controlada (`P06`), `D02` y `D03`.
- **Acciones en pantalla (qué hacer mientras hablás):**
  1. **Registro / Login real (`S01`, `P02`):** ingresar en **`S01`** con una cuenta real contra `stampgo-api` → entrar a **`S02 · Eventos`**.
  2. **Pago simulado +8 % (`S04`, `D02`):** abrir un evento pagado en **`S04`**, mostrar el desglose tabular `Precio base + Comisión 8% = Total` y el aviso *"Entorno de pago simulado — No ingresar tarjetas reales"*.
     - Probar primero la **tarjeta de rechazo** `4000 0000 0000 0002` → mostrar el rechazo `402` sin descontar cupo ni emitir QR.
     - Luego aprobar con `4111 1111 1111 1111` → confirmar navegación a **`S05`** con el QR generado.
  3. **Modo Avión y degradación controlada (`P03`, `P06`):** bajar la barra de Android y activar **Modo Avión** → mostrar el cambio al banner **`Sin conexión — Modo local`**. Volver a **`S04`** (o intentar login en `S01`) y mostrar que la compra/emisión queda bloqueada explicando la causa real (`RF-015`), sin éxito falso.
  4. **Aislamiento multiusuario (`D03`):** tocar menú de cuenta → **`Cerrar sesión`**, volver a **`S01`**, quitar Modo Avión, entrar con otro usuario y mostrar que en **`S05`** no aparece ningún ticket del usuario anterior.
- **Guion hablado + frases puente:**
  > *"Gracias, Carlos. Soy **Paulo**. Primero vemos el consumo real contra FastAPI y PostgreSQL (`P02`): inicio sesión en `S01` y abro un evento pagado en `S04`, donde se muestra el desglose exacto en centavos con la comisión del 8 %. Al probar una tarjeta de rechazo (`D02`), no se emite ticket ni se consume cupo; con la tarjeta aprobada se genera el QR y se persiste en SQLite."*
  >
  > *"Ahora activo el **Modo Avión** (`P03`): la app cambia de inmediato al banner `Sin conexión — Modo local` y bloquea operaciones remotas como comprar o loguearse (`P06`), sin inventar éxitos falsos. Finalmente, al cerrar sesión (`D03`) se purgan Keystore y SQLite, aislando los tickets por usuario. Le doy el pase a **Angel** para ver el arranque en frío, el escáner QR offline y la recuperación del backend."*

---

## Bloque 3 · Arranque en Frío, Escáner QR Offline, Sync y Caída de Backend (`3:45 – 6:30` · **Angel**)

- **Puntos obligatorios cubiertos:** `(8)` cierre total y reapertura offline (`P04`), `(9)` lectura offline `S02`–`S06` + `D01` (`P05`), `(10)` reconexión y sincronización (`P07`, `P08`), `(11)` caída y recuperación de backend manteniendo Internet activo (`P09`, `P10`).
- **Precondición antes de grabar:** tener iniciada la sesión del organizador con un evento cuyo corte ya pasó y cuyo **padrón cerrado** ya fue descargado en **`S03`**, más al menos un QR de prueba (`S05` en otro dispositivo o impreso/pantalla).
- **Acciones en pantalla (qué hacer mientras hablás):**
  1. **Arranque en frío offline (`P04`):** con **Modo Avión activo**, abrir el selector de apps recientes, **cerrar StampGo por completo** y volver a abrirla → entra directo a **`S02`** sin pantalla blanca ni llamada de red.
  2. **Lectura y visor QR offline (`P05`):** mostrar catálogo cacheado en `S02` y abrir **`S05`** (si es posible con tema oscuro del sistema activo) demostrando el lienzo blanco de alto contraste del QR.
  3. **Escáner de puerta offline y duplicados (`S06`, `D01`):** ir a **`S03` → `Abrir S06 · Escáner Check-in`**:
     - Escanear un QR válido → muestra **`INGRESO VÁLIDO`** (`ISSUED → USED`), sube `Ingresados` y `Pendientes sync: 1`.
     - *(Recomendado)* Matar y reabrir la app en Modo Avión y volver a `S06`, o escanear de nuevo el **mismo QR** → muestra **`TICKET YA UTILIZADO`** con la hora del primer ingreso.
     - Escanear un QR ajeno / inválido → muestra **`TICKET INVÁLIDO`** sin alterar contadores.
  4. **Reconexión y sincronización (`P07`, `P08`):** desactivar Modo Avión → esperar banner **`En línea`** y pulsar **`Sincronizar ahora`** en `S06` (`Pendientes sync: 0`) → verificar en `S02` refrescando un cambio hecho en servidor (`P08`).
  5. **Caída y recuperación del backend con Wi-Fi activo (`P09`, `P10`):**
     - En la PC, ejecutar `docker compose --env-file .env.example stop stampgo-api` manteniendo el Wi-Fi del teléfono encendido → refrescar en la app y mostrar el banner **`Servidor no disponible`** (distinto de `Sin conexión`), navegando `S02`/`S05`/`S06` sin congelarse.
     - En la PC, ejecutar `docker compose --env-file .env.example start stampgo-api` → sin reinstalar ni volver a loguearse, refrescar/sincronizar desde la app abierta y confirmar recuperación inmediata (`En línea`).
- **Guion hablado + frases puente:**
  > *"Gracias, Paulo. Soy **Angel**. Con el **Modo Avión activado**, mato la app por completo y la reabro (`P04`): arranca en frío sin pantalla blanca directo en `S02` y conserva el visor QR en `S05` sobre lienzo blanco legible incluso en tema oscuro (`P05`)."*
  >
  > *"En `S06`, sin Internet, escaneo un ticket del padrón descargado: pasa a `USED`, actualiza contadores y queda en `PENDING_SYNC`. Al escanear el mismo QR por segunda vez, incluso tras reiniciar la app, lo rechaza como **`TICKET YA UTILIZADO`** conservando la hora original; y un QR ajeno se rechaza como inválido (`D01`). Al reconectar, sincronizo (`P07`) y refresco cambios del servidor (`P08`)."*
  >
  > *"Por último, manteniendo el Wi-Fi del teléfono activo, detengo `stampgo-api` (`P09`): la app diferencia el fallo mostrando **`Servidor no disponible`** sin congelar las vistas locales. Al levantar de nuevo el contenedor (`P10`), la app se recupera sola sin reinstalar ni reloguear. Cierro dándole el pase a **Carlos** para las conclusiones técnicas."*

---

## Bloque 4 · Cierre Técnico (`6:30 – 7:30` · **Carlos**)
- **Puntos obligatorios cubiertos:** `(12)` funcionalidades adicionales implementadas, `(13)` conclusiones técnicas y dificultades resueltas.
- **Acciones en pantalla (qué hacer mientras hablás):**
  1. Mostrar brevemente `checkin_sync_ops` o `backend/app/api/checkins.py` / `README.md` en pantalla.
  2. Cerrar mostrando la portada del repositorio en GitHub con `README.md` y Release `v1.0.0`.
- **Guion hablado (retomando desde Angel):**
  > *"Gracias, **Angel**. Como acabamos de ver, al recuperar el servidor la cola `PENDING_SYNC` se reconcilia de forma idempotente en PostgreSQL mediante `checkin_sync_ops`, evitando duplicados gracias a `operationId` y preservando la hora real de puerta."*
  >
  > *"Es importante destacar la diferencia entre **lecturas y escrituras offline** en StampGo: por un lado, garantizamos **lecturas offline** desde SQLite para consultar eventos (`S02`/`S04`), tickets propios y el visor QR (`S05`) sin red; y por otro, implementamos **escrituras offline reales** donde el dominio lo exige —al escanear en puerta (`S06`) la app escribe en disco la transición `ISSUED → USED` y encola `PENDING_SYNC` en una transacción atómica— mientras bloquea con degradación controlada (`RF-015`) las escrituras que requieren autoridad del servidor, como pagos del `8 %` o registro."*
  >
  > *"Sumado a la doble validación `HTTP 422`, aritmética exacta en centavos enteros y la diferenciación entre falta de red (`P03`) y servidor caído (`P09`), logramos una `stampgo.apk` standalone reproducible. Todo el código, pruebas y evidencias quedan públicos en el repositorio. Muchas gracias."*

---

## Checklist rápido antes de unir y subir el video
- [ ] Duración total entre **5 y 8 minutos**.
- [ ] Se escuchan las **3 voces** (**Carlos**, **Paulo**, **Angel**) sobre `stampgo.apk` real en Android físico.
- [ ] Ninguna toma muestra contraseñas, JWT completos, PAN/CVV reales ni archivos `.env` (`RNF10`).
- [ ] Link del video verificado en **ventana de incógnito** antes de pegarlo en `README.md` (`STG-19`) y en el PDF (`STG-20`).

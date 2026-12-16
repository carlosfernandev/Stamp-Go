# Evidencias de supervivencia · StampGo

Bitácora de ejecución del protocolo de pruebas (`docs/SRS/05-plan-de-pruebas.md` §5.3) sobre la **APK compilada instalada en un dispositivo Android físico** contra el backend real (`stampgo-api` + PostgreSQL 16 en Docker Compose).

## Entorno de ejecución

| Ítem | Valor |
| :--- | :--- |
| Dispositivo | Samsung Galaxy A11 (**SM-A115M**), Android 12 (SDK 31), 720×1560 |
| APK | `dist/stampgo.apk` release — 69,5 MB — SHA-256 `64e7bd409a471f4f5860406b48076e8c208e5633f8216d435294d642d3604a9c` (construida con `API_BASE_URL=http://192.168.1.67:8000`, ver `scripts/build-apk.sh`) |
| Backend | `docker compose` local (`stampgo-api` :8000, PostgreSQL 16), alcanzado por el teléfono vía Wi-Fi LAN |
| Fecha | 2026-12-15 (hora del dispositivo) / 2026-12-16T01:39–02:1xZ (sellos UTC del backend) |
| Datos semilla | Organizador `org.p17@stampgo.test`; asistentes `att.p17@stampgo.test` (creado por API) y `att.ui.p17@stampgo.test` (registrado desde la propia app); eventos `Evidencia P02 Pagado` (PAID $10.00), `Evidencia P02 Gratuito` (FREE) y `Evidencia P02 Padron` (FREE, corte ajustado al pasado por API, 1 ticket `STG-03B57B`) — todos creados por los contratos HTTP reales, sin siembras por ORM |

## Índice

| Prueba | Escenario | Bitácora | Resultado |
| :--- | :--- | :--- | :--- |
| **P01** | Instalación autónoma de la APK | [P01](P01.md) | ✅ Instala, arranca en S01 con recursos locales, bandera «En línea» |
| **P02** | Autenticación y consumo remoto real | [P02](P02.md) | ✅ Registro+login, catálogo, compra $10.80 con QR en S05 y padrón descargado en S03 |
| **P03** | Detección de modo avión | [P03](P03.md) | ✅ «Sin conexión — Modo local» ≠ «Servidor no disponible»; interfaz operativa |
| **P04** | Cierre total y arranque en frío offline | [P04](P04.md) | ✅ Sesión restaurada desde Keystore; entra directo a S02; QR visible |
| **P05** | Navegación y operación offline | [P05](P05.md) | ✅ S02/S04 desde caché, QR en S05 y S06 con padrón y cámara activa sin red |
| **P06** | Degradación controlada en escritura | [P06](P06.md) | ✅ Crear offline bloqueado con la causa real; cero cambios locales |
| **D03** | Logout y aislamiento multiusuario | [D03](D03.md) | ✅ Purga total: el segundo usuario no ve ningún QR del anterior |
| **P07** | Restablecimiento de red y sincronización | [P07](P07.md) | ✅ Cola `PENDING_SYNC` → `SYNCED` conservando la hora offline (verificado en BD) |
| **P08** | Cambio en servidor reflejado localmente | [P08](P08.md) | ✅ Evento creado por API aparece al refrescar y persiste |
| **P09** | Caída del backend con Internet activo | [P09](P09.md) | ✅ «Servidor no disponible» ≠ «Sin conexión»; caché operativa |
| **P10** | Recuperación del backend sin reinstalar | [P10](P10.md) | ✅ «En línea» con sello nuevo sin reinstalar ni reloguear |
| **D01** | Rechazo de QR duplicado e inválido en puerta | [D01](D01.md) | ✅ Duplicado con la hora del primer ingreso; ajeno inválido sin tocar disco |
| **D02** | Comisión exacta del 8% y rechazo en pago simulado | [D02](D02.md) | ✅ 402 sin ticket ni cupo → aprobación $10.80 exacta |

> Nota de las capturas P04/P05-QR de STG-17: se tomaron con el binario previo al cableado del banner en S05/S03 (posterior en ese mismo ticket); el banner de esas pantallas se evidencia en las capturas de P03, P05-S04 y P06. El escaneo físico en puerta y su sincronización se ejecutaron en STG-18 (D01/P07).

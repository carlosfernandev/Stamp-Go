# ADR-001 · Selección de Ruta A (Flutter) y arquitectura móvil en 4 capas

- **Estado:** Aceptada
- **Fecha:** 2026-12-12
- **Alcance:** Núcleo obligatorio
- **Requisitos / Pruebas relacionadas:** `RF01`, `RF02`, `RF-001`, `RF-002`, `RF-012`, `RF-013`, `RNF04`, `RNF05`, `RNF06`, `RNF09`, `RNF11`, `P01`, `P04`, `P05`

---

## 1. Contexto

El reto *Beyond the Browser* ([parte1.md](../../INDICACIONES-RETO/parte1.md)) exige desarrollar, compilar y distribuir una **APK Android funcional y autónoma** que opere sin servidores de desarrollo, IDE ni contenedores como Expo Go (`RF01`, `RNF11`), implemente al menos cinco pantallas navegables (`RF02`) y separe estrictamente interfaz, lógica de aplicación, coordinación de datos y fuentes locales/remotas (`RNF04`). Además, el dominio de **StampGo** ([CONTEXTO.md](../../CONTEXTO.md)) demanda renderizado local de códigos QR para asistentes (`S05`) y lectura óptica continua mediante cámara sin conexión para el control de puerta del organizador (`S06`).

## 2. Decisión

Se adopta **Ruta A — Flutter (Dart 3)** para construir el cliente móvil en `mobile/`, compilado directamente a código nativo ARM64/x86_64 dentro de una `APK` standalone (`flutter build apk --release`), estructurado por funcionalidades (`features/auth`, `features/events`, `features/tickets`, `features/checkin`, `shared/`) y gobernado por **cuatro capas estrictas**:

1. **`mobile-ui` (`presentation`):** pantallas `S01`–`S06`, widgets reutilizables, tokens visuales (`ThemeData` + extensiones semánticas), enrutamiento declarativo con `go_router`, renderizado QR offline con `qr_flutter` y captura de cámara offline con `mobile_scanner`.
2. **`app-domain` (`domain`):** entidades inmutables, casos de uso, cálculo informativo de comisión del `8%` en centavos, reglas de elegibilidad offline y veredictos de check-in (`VALID`, `ALREADY_USED`, `INVALID`).
3. **`offline-repository` (`data/repositories`):** coordinadores que priorizan `local-store` ante ausencia de red o caída del backend, gestionan degradación controlada (`RF-015`) y orquestan lotes de sincronización.
4. **Adaptadores de fuentes (`data/datasources`):** cliente HTTP `dio` con timeouts finitos explícitos (`connectTimeout: 4s`, `receiveTimeout: 8s`), motor SQLite local y almacén seguro de sesión ([ADR-002](./ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md)).

## 3. Alternativas evaluadas

| Alternativa | Ventajas | Desventajas | Motivo de descarte / elección |
| :--- | :--- | :--- | :--- |
| **Ruta A · Flutter (Dart 3)** | Compilación AOT a binario nativo en `APK` autónoma; widgets y tipografía consistentes sin depender de WebView; soporte maduro de cámara QR offline (`mobile_scanner`) y SQLite (`sqflite`); portabilidad opcional a escritorio/web. | Requiere toolchain Flutter + Android SDK para compilar la `APK`. | **Elegida.** Satisface de forma directa `RF01`, `RNF04`, `RNF09` y `RNF11` con máximo rendimiento en cámara y arranque en frío offline (`P04`). |
| **Ruta B · React Native / Expo** | Ecosistema TypeScript conocido. | Riesgo frecuente de depender accidentalmente de Expo Go o Metro Bundler si no se configura prebuild nativo; puente JS/nativo más sensible en escaneo continuo de cámara. | Descartada para evitar fricciones de empaquetado nativo standalone (`RNF11`). |
| **Ruta C · Capacitor / Ionic** | Reutiliza tecnologías web HTML/CSS/TS. | Renderizado sobre `WebView` del sistema (variable según versión de Android) y sobrecarga de plugins puente para SQLite transaccional y cámara en recintos oscuros. | Descartada frente al renderizado nativo predecible de Flutter. |
| **Ruta D · PWA con APK** | Despliegue web inmediato. | Cuotas/evicción de almacenamiento del navegador, restricciones de cámara offline en envoltorios TWA y riesgo de incumplir `INDICACIONES-RETO §07` si el App Shell no queda 100% empaquetado. | Descartada por menor garantías de persistencia e independencia en Android. |

## 4. Consecuencias y compromisos

- **(+) Positivas:** la `APK` resultante incluye el motor gráfico, fuentes e interfaz compilados localmente, garantizando cero pantallas blancas al arrancar en modo avión (`P04`) y lectura fluida de códigos QR en puerta (`S06`).
- **(-) Compromisos / Riesgos:** la instalación local del Android SDK y JDK puede variar entre máquinas de los integrantes del equipo.
- **Mitigación:** se proveen instrucciones exactas de `flutter doctor` / `flutter build apk --release` y un perfil contenedorizado opcional `flutter-apk-builder` en Docker Compose ([ADR-003](./ADR-003-backend-python-fastapi-postgresql-docker-compose.md)) que actúa únicamente como fábrica de compilación reproducible del archivo `stampgo.apk`.

## 5. Verificación y evidencia

- **`P01`:** instalación directa de `stampgo.apk` desde GitHub Releases en un teléfono Android físico sin cable USB ni servidor de desarrollo activo.
- **`P04` y `P05`:** cierre forzado desde el selector de tareas de Android en modo avión, reapertura en frío en menos de 5 segundos y navegación completa entre `S02`–`S06`.
- **Inspección arquitectónica (`RNF04`):** verificación estática en `mobile/lib/` confirmando que ningún widget en `presentation/` importa `dio` ni `sqflite`.

# Documento único de entrega · Beyond the Browser

> **Archivo sugerido para el aula virtual:** `GrupoXX_BeyondTheBrowser.pdf`
> *(bastará reemplazar `XX` por el número real del grupo y convertir este documento a PDF)*

---

## 1. Identificación de la asignatura

**Asignatura:** [PENDIENTE — nombre exacto de la asignatura/curso; referencia del reto: *Desarrollo de aplicaciones móviles y multiplataforma con autonomía offline*]

**Reto:** Beyond the Browser

**Grupo:** Grupo XX [PENDIENTE — número real del grupo]

---

## 2. Nombre del proyecto

**StampGo** — Generación, gestión y validación de tickets digitales con código QR

---

## 3. Integrantes del equipo

| Integrante | Rol en el proyecto |
| :--- | :--- |
| Carlos Fernando Patino Garcia | Arquitectura, infraestructura & core de eventos |
| Paulo Orrala Arriaga *[PENDIENTE — confirmar nombre completo exacto]* | Backend auth/pagos 8% & flujos del asistente |
| Angel Alejandro Villon Panimboza | Persistencia offline, escáner QR & sincronización |

---

## 4. Tecnología de desarrollo seleccionada

| Capa | Tecnología |
| :--- | :--- |
| Aplicación móvil | **Flutter 3** (Dart 3, Ruta A) — APK nativa Android autónoma, arquitectura en 4 capas (presentación → dominio → repositorios offline → fuentes locales/remotas) |
| Persistencia local | SQLite con `sqflite` (transacciones ACID en disco) + `flutter_secure_storage` (Android Keystore) |
| Servicios remotos | **Python 3.12 + FastAPI** (Pydantic v2 con errores HTTP 422 por campo, JWT HS256/bcrypt, SQLAlchemy 2.0 + Alembic) |
| Base de datos remota | **PostgreSQL 16** |
| Despliegue | Docker Compose (`stampgo-api` + `stampgo-db`); compilación reproducible de la APK con `scripts/build-apk.sh` |
| QR / puerta | `qr_flutter` (render local offline) + `mobile_scanner` (escaneo con cámara sin red), tokens QR CSPRNG de 256 bits |

---

## 5. Breve descripción de la solución

**StampGo** es una aplicación móvil *offline-first* para generar, gestionar y validar tickets digitales con código QR en eventos gratuitos y pagados, reemplazando al ticket físico (que se pierde, se falsifica o se reutiliza, con un control de puerta manual).

El organizador crea su evento fijando una **fecha de corte** (ajustable dentro de un margen de ±24 h) y un cupo máximo. Los asistentes consultan el catálogo y obtienen sus tickets —directos en eventos gratuitos o con una **pasarela de pago simulada con comisión del +8%** en centavos enteros— y los guardan en el teléfono. Al cumplirse el corte, el organizador descarga el **padrón cerrado completo** en su dispositivo y opera el check-in en puerta **sin conexión a Internet**: cada QR se valida e invalida localmente (`ISSUED → USED`) y queda en una cola de sincronización que, al recuperar la conectividad, se reconcilia de forma **idempotente** con el servidor.

La app distingue siempre tres estados —en línea, sin red en el teléfono y servidor no disponible— con banners y sellos de última sincronización reales, y se degrada de forma controlada: ninguna escritura con autoridad remota (registro, creación de eventos, compras, descarga inicial del padrón) simula éxito sin confirmación del servidor.

La solución se verificó de punta a punta en un dispositivo Android físico: instalación autónoma de la APK y el protocolo completo de supervivencia (**P01–P10** y escenarios de dominio **D01–D03**) documentado en el repositorio.

---

## 6. Enlace público al repositorio de GitHub

🔗 **https://github.com/carlosfernandev/Stamp-Go**

---

## 7. Enlace público de descarga de la APK

🔗 **https://github.com/carlosfernandev/Stamp-Go/releases/download/v1.0.0/stampgo.apk**

> Publicado en GitHub Releases (`v1.0.0`, STG-19) y verificado sin sesión iniciada: descarga directa del binario firmando con la keystore local del equipo (ninguna clave en el repositorio). La APK pública incrusta la `API_BASE_URL` LAN de la sesión de evidencias; para otro entorno debe recompilarse con la URL propia (`./scripts/build-apk.sh`, ver README del repo).

---

## 8. Enlace público al video de demostración y defensa

🔗 [PENDIENTE — enlace público al video (STG-20): demostración de 5–8 minutos con participación de los tres integrantes, cubriendo instalación autónoma, consumo remoto, modo avión, operación offline S02–S06, degradación controlada, sincronización, caída/recuperación del backend, doble QR, comisión 8% y logout multiusuario.]

---

## 9. Ejecutables adicionales

**No aplica.** El único ejecutable entregable es la APK del punto 7. El backend se levanta con `docker compose --env-file .env.example up -d --build` (ver README del repositorio); no hay binarios adicionales que distribuir.

---

## Verificación previa a la entrega (obligatoria)

- [ ] Abrir **todos** los enlaces en una **ventana de navegación privada (incógnito)** o desde un dispositivo sin sesión iniciada.
- [ ] Confirmar que la descarga de la APK y el video están disponibles **sin solicitar permisos** ni credenciales.
- [ ] Sustituir `XX` por el número real del grupo en el nombre del archivo final (`GrupoXX_BeyondTheBrowser.pdf`).
- [ ] Confirmar los datos marcados `[PENDIENTE …]` (asignatura, grupo, nombre completo de Paulo) y eliminar las marcas antes de convertir a PDF.

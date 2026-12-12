# Registro de Decisiones Arquitectónicas (ADR) · StampGo

**Plataforma:** **StampGo** — Generación, gestión y validación Offline First de tickets digitales con código QR  
**Referencias:** [CONTEXTO.md](../../CONTEXTO.md) · [INDICACIONES-RETO](../../INDICACIONES-RETO/parte1.md) · [SRS](../SRS/README.md) · [SAD](../SAD/README.md)

Este directorio mantiene un formato **ADR modular** (un archivo por decisión arquitectónica) para garantizar trazabilidad verificable entre los requisitos del [SRS](../SRS/README.md), el diseño detallado del [SAD](../SAD/README.md), el protocolo de supervivencia (`P01`–`P10`) y las pruebas de dominio (`D01`–`D03`).

---

## Catálogo de decisiones

| ID | Título | Estado | Alcance | Archivo |
| :--- | :--- | :--- | :--- | :--- |
| **Template** | Plantilla estándar para nuevos ADRs | Activa | Proceso | [000-template.md](./000-template.md) |
| **ADR-001** | Selección de Ruta A (Flutter) y arquitectura móvil en 4 capas | Aceptada | Núcleo obligatorio (`RF01`, `RF02`, `RNF04`, `RNF11`) | [ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md](./ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md) |
| **ADR-002** | Persistencia local en SQLite, sesión en Keystore y cola de sync idempotente | Aceptada | Núcleo obligatorio + Nivel 3 Check-in (`RF03`, `RF05`–`RF12`, `RNF07`, `RNF08`) | [ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md](./ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md) |
| **ADR-003** | Backend en Python (FastAPI) + PostgreSQL en Docker Compose y builder APK opcional | Aceptada | Núcleo obligatorio + Builder opcional (`RF03`, `RF04`, `RNF02`, `RNF03`) | [ADR-003-backend-python-fastapi-postgresql-docker-compose.md](./ADR-003-backend-python-fastapi-postgresql-docker-compose.md) |
| **ADR-004** | Tokens QR criptográficos de 256 bits y pasarela simbólica en centavos enteros (`+8%`) | Aceptada | Núcleo obligatorio (`RF-008`, `RF-011`–`RF-013`, `RF-015`, `RNF07`) | [ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md](./ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md) |

---

## Convención para agregar un nuevo ADR

1. Copiar [000-template.md](./000-template.md) como `ADR-00X-titulo-corto.md`.
2. Indicar explícitamente si corresponde al **Núcleo obligatorio** o a una **Ampliación voluntaria** según [INDICACIONES-RETO](../../INDICACIONES-RETO/parte1.md).
3. Enlazar los requisitos del SRS (`RF-001`–`RF-016` / `RF01`–`RF12` / `RNF01`–`RNF11`) y las pruebas (`P01`–`P10`, `D01`–`D03`) afectadas.
4. Registrar el nuevo ADR tanto en la tabla superior como en [05-decisiones-arquitectonicas-adr.md](../SAD/05-decisiones-arquitectonicas-adr.md).

# 05. Decisiones Arquitectónicas (Resumen e Índice ADR)

> **Catálogo ADR completo:** [docs/ADR/README.md](../ADR/README.md) · **Plantilla:** [000-template.md](../ADR/000-template.md)

Las decisiones arquitectónicas de **StampGo** se mantienen de forma modular en [docs/ADR/](../ADR/README.md) (un documento por decisión). La siguiente tabla resume cada decisión aceptada y enlaza a su especificación completa (contexto, alternativas descartadas, compromisos y verificación en `P01`–`P10` y `D01`–`D03`):

| ID | Decisión resumida | Alcance | Documento completo |
| :--- | :--- | :--- | :--- |
| **ADR-001** | **Selección de Ruta A (Flutter) y arquitectura móvil en 4 capas:** compilación nativa a `APK` Android autónoma, `go_router`, `dio` con timeouts finitos, `qr_flutter` y `mobile_scanner`. | Núcleo obligatorio (`RF01`, `RF02`, `RNF04`, `RNF11`, `P01`, `P04`) | [ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md](../ADR/ADR-001-ruta-movil-flutter-y-arquitectura-4-capas.md) |
| **ADR-002** | **Persistencia local en SQLite (`sqflite`) + Android Keystore (`flutter_secure_storage`) y sync idempotente:** transacciones ACID en disco, sonda dual `P03`/`P09`, cola `checkin_sync_queue` y purga en `logout`. | Núcleo obligatorio + Nivel 3 Check-in (`RF03`, `RF05`–`RF12`, `RNF07`, `RNF08`, `P03`–`P07`, `D01`, `D03`) | [ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md](../ADR/ADR-002-persistencia-local-sqlite-keystore-y-sync-idempotente.md) |
| **ADR-003** | **Backend en Python 3.12 (FastAPI) + PostgreSQL 16 en Docker Compose y builder APK opcional:** validación Pydantic `422`, SQLAlchemy 2.0 + Alembic, simulación determinista de `P09`/`P10` y perfil opcional `--profile build`. | Núcleo obligatorio + Builder opcional (`RF03`, `RF04`, `RNF02`, `RNF03`, `P02`, `P08`–`P10`) | [ADR-003-backend-python-fastapi-postgresql-docker-compose.md](../ADR/ADR-003-backend-python-fastapi-postgresql-docker-compose.md) |
| **ADR-004** | **Tokens QR CSPRNG de 256 bits y pasarela simbólica en centavos enteros (`+8%`):** `secrets.token_urlsafe(32)`, validación `O(1)` contra padrón local post-corte y tarjetas de prueba deterministas sin PAN real. | Núcleo obligatorio (`RF-008`, `RF-011`–`RF-013`, `RF-015`, `RNF07`, `P06`, `D01`, `D02`) | [ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md](../ADR/ADR-004-tokens-qr-alta-entropia-y-pasarela-simbolica-centavos.md) |

# Estado Actual del Proyecto (Handoff Vivo)

- **Fase actual:** Fase 1 — Especificación de requisitos (`docs/SRS/`) completada y directrices de desarrollo agéntico (`AGENTS.md`, `.opencode/`, `.agents/`) configuradas. Pendiente decisión de equipo sobre el stack tecnológico (ruta móvil `A`/`B`/`C`/`D` y backend) para iniciar `docs/ADR/`, `docs/SAD/`, `docs/wireframes/` y `docs/planificacion/`.
- **Última actualización:** 2026-12-12
- **Fuentes de verdad de alcance:** `INDICACIONES-RETO/` (`parte1.md`–`parte5.md`, reto *Beyond the Browser*, pruebas `P01`–`P10` y rúbrica) y `CONTEXTO.md` (dominio real de **StampGo**).

## Documentación lista (`docs/`)

- **SRS agnóstico al stack** (`docs/SRS/`):
  - `README.md` — índice general, componentes lógicos y ficha sintética del proyecto.
  - `01-introduccion-y-alcance.md` — problema de negocio, roles Organizador/Asistente en cuenta unificada, fecha de corte (`±24 h`), pago simulado con comisión del `8%` y check-in QR offline en único punto de acceso.
  - `02-arquitectura-y-componentes.md` — arquitectura lógica en 4 capas (`RNF04`), matriz de autoridad de datos, niveles Offline First 1–3 y rutas candidatas `A`–`D`.
  - `03-requisitos-funcionales.md` — cobertura `RF01`–`RF12` ↔ `RF-001`–`RF-016`, mapa de 6 pantallas (`S01`–`S06`) y contratos lógicos de API, QR y lote `Checkins.SyncBatch`.
  - `04-requisitos-no-funcionales-y-despliegue.md` — `RNF01`–`RNF11`, salvaguardas contra soluciones inválidas y estructura objetivo del repositorio.
  - `05-plan-de-pruebas.md` — protocolo obligatorio `P01`–`P10` y pruebas de dominio `D01`–`D03`.
  - `06-entregables-y-rubrica.md` — hitos sugeridos, checklist de `README.md` (14 puntos), guion de video (13 puntos), PDF único de entrega y rúbrica oficial (`100%`).

## Configuración agéntica lista

- [x] `AGENTS.md` en la raíz con jerarquía de fuentes de verdad, tabla de consulta por tarea e invariantes Offline First.
- [x] `.opencode/opencode.json`, `.agents/GEMINI.md` y `.agents/.windsurfrules.md` sincronizados con `AGENTS.md` y este archivo.
- [x] Skills de proyecto en `.agents/skills/`:
  - `mobile-offline-architecture` — arquitectura móvil en 4 capas, persistencia local transaccional, sesión segura, QR offline y cola idempotente `PENDING_SYNC`.
  - `mobile-ui-design` — diseño visual móvil, tokens semánticos, ergonomía táctil, contraste de QR y estados de conectividad/escaneo en `S01`–`S06`.
  - `data-validation` — doble validación cliente/servidor (`422`), montos en centavos (`+8%`), reglas temporales de corte y esquema del QR.

## Pendientes inmediatos (próximos pasos)

- [ ] **Definir stack tecnológico con el equipo:**
  1. Ruta móvil (`Ruta A: Flutter`, `Ruta B: React Native`, `Ruta C: Capacitor / Ionic` o `Ruta D: PWA con APK`).
  2. Motor de persistencia local en disco + almacén seguro de credenciales en el dispositivo.
  3. Lenguaje, framework y base de datos del servicio remoto (`backend/`).
- [ ] **Documentación arquitectónica y planificación (tras elegir stack):**
  - `docs/ADR/` (`000-template.md`, `ADR-001` ruta móvil, `ADR-002` persistencia local y sync offline, `ADR-003` stack backend y contratos).
  - `docs/SAD/` (`01` vistas C4, `02` flujos offline/resiliencia/secuencias Mermaid, `03` modelo ER local/remoto y contratos REST HTTP/JSON, `04` despliegue/APK/seguridad/observabilidad, `05` índice ADR).
  - `docs/wireframes/WIREFRAMES.md` (wireframes `S01`–`S06` y mapa de navegación).
  - `docs/planificacion/` (equipo confirmado, matriz RACI y matriz de trazabilidad `Ticket ↔ RF ↔ RNF ↔ P01..P10 ↔ Rúbrica`).
- [ ] **Implementación e infraestructura:** inicializar `backend/`, `mobile/`, `.env.example` y scripts/evidencias de verificación `P01`–`P10`.

## Notas de continuidad para el siguiente agente

- No inicialices proyectos en `mobile/` ni `backend/` hasta que el usuario confirme el stack y quede registrado en `docs/ADR/`.
- Al crear un ADR, indexa la decisión tanto en `docs/ADR/README.md` como en `docs/SAD/05-decisiones-arquitectonicas-adr.md` (siguiendo la convención modular del equipo).
- Mantén toda la aritmética monetaria del pago simulado y la comisión del `8%` en **centavos enteros** (`basePriceCents`, `feeAmountCents`, `totalAmountCents`) tanto en contratos como en UI y base de datos.
- Actualiza este archivo al cerrar cada tarea relevante.

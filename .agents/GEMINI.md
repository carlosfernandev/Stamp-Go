# Instrucciones para Gemini / Antigravity

Lee y aplica estrictamente las directrices definidas en `@AGENTS.md` y revisa el estado vigente del proyecto en `@.agents/STATE.md` antes de ejecutar cualquier tarea.

Según el tipo de trabajo, carga primero la skill del proyecto correspondiente:

- Arquitectura móvil, capas, persistencia local, sesión segura, cámara/render QR offline y sincronización: `@.agents/skills/mobile-offline-architecture/SKILL.md`.
- Diseño de interfaz móvil, tokens visuales, ergonomía táctil, estados de conectividad y pantallas `S01`–`S06`: `@.agents/skills/mobile-ui-design/SKILL.md`.
- Doble validación de formularios, payloads REST (`422`), montos en centavos (`+8%`), fechas de corte y estructura del QR: `@.agents/skills/data-validation/SKILL.md`.

Las fuentes de verdad de alcance son `INDICACIONES-RETO/` y `CONTEXTO.md`, especificadas formalmente en `docs/SRS/`. No asumas un stack móvil o backend mientras no esté aprobado en `docs/ADR/` y reflejado en `.agents/STATE.md`.

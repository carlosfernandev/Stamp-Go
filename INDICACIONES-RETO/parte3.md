### 07. Restricciones de implementación

#### ⛔ No se considerarán soluciones válidas

- Aplicaciones que únicamente encapsulen una página web remota dentro de un WebView.
- Aplicaciones que requieran permanentemente un servidor de desarrollo para iniciar.
- Interfaces que no puedan cargarse cuando no existe conexión a Internet, después de su inicialización.
- Aplicaciones que utilicen arreglos estáticos o datos simulados como sustituto del consumo de servicios reales.
- Soluciones que únicamente almacenen información en memoria temporal.
- Aplicaciones que presenten pantallas en blanco, cierres inesperados o cargas indefinidas ante fallos de comunicación.
- Proyectos que únicamente puedan ejecutarse desde Expo Go, un IDE o herramientas de desarrollo equivalentes.
- Repositorios que expongan contraseñas, claves privadas, tokens o credenciales sensibles.

#### ✅ Uso permitido de tecnologías web

Se permitirá utilizar WebView, Ionic, Capacitor y otras tecnologías de empaquetado web, siempre que los recursos necesarios para iniciar y utilizar la interfaz se encuentren disponibles localmente y se cumplan los requisitos de autonomía offline establecidos.

### 08. Protocolo de pruebas de supervivencia

Cada equipo deberá demostrar mediante pruebas funcionales que la aplicación responde adecuadamente ante diferentes condiciones de operación.

| Prueba | Procedimiento | Resultado esperado |
|---|---|---|
| P01 | Instalar la APK en un dispositivo Android. | La aplicación se instala y ejecuta correctamente. |
| P02 | Autenticarse y consultar información remota. | Se obtienen datos reales del servidor. |
| P03 | Activar el modo avión y verificar que Wi-Fi y datos móviles estén desactivados. | La aplicación reconoce o gestiona la pérdida de conectividad. |
| P04 | Cerrar completamente la aplicación y volver a iniciarla sin conexión. | La interfaz se carga correctamente sin depender del servidor. |
| P05 | Navegar y consultar información almacenada. | Los datos persisten y pueden consultarse sin Internet. |
| P06 | Intentar ejecutar una operación que requiere confirmación remota. | La operación se gestiona adecuadamente sin comunicar un éxito inexistente. |
| P07 | Restablecer la conexión y actualizar la información. | Se recupera la comunicación y se actualizan los datos locales. |
| P08 | Modificar un dato en el servidor y actualizar desde la aplicación. | El cambio se refleja en la aplicación y en su almacenamiento local. |
| P09 | Detener el backend propio o simular su indisponibilidad manteniendo Internet activo. | La aplicación conserva las funcionalidades locales y gestiona el fallo remoto. |
| P10 | Restablecer el funcionamiento del backend. | La aplicación puede recuperar la comunicación sin necesidad de reinstalarse. |

> **⚠️ Tener Internet no significa que el servidor esté disponible.**
>
> Los equipos deberán demostrar tanto la pérdida de conectividad del dispositivo como la indisponibilidad de los servicios remotos. Ambos representan escenarios diferentes dentro de una arquitectura distribuida.

### 09. Desafíos adicionales — Opcionales

#### 🚀 Llevar la aplicación al siguiente nivel

Los equipos interesados en ampliar el alcance de su solución podrán implementar funcionalidades adicionales.

- Compilar y distribuir una versión ejecutable para Windows, Linux o macOS.
- Generar una versión adicional para iOS.
- Distribuir una versión web o PWA adicional.
- Permitir registrar y modificar información sin conexión.
- Implementar una cola persistente de operaciones pendientes.
- Sincronizar automáticamente las operaciones al recuperar la conexión.
- Implementar mecanismos de idempotencia y resolución de conflictos.
- Incorporar comunicación en tiempo real mediante WebSocket.
- Integrar notificaciones o capacidades propias del dispositivo.

Para demostrar la distribución en escritorio, deberá presentarse un ejecutable o instalador funcional. Abrir la aplicación desde un navegador convencional no será considerado equivalente a una compilación de escritorio.

### 10. Autonomía de aprendizaje e inteligencia artificial

Este reto busca que los estudiantes exploren tecnologías que posiblemente no hayan utilizado anteriormente. No se espera que dominen todas las herramientas desde el inicio, sino que desarrollen la capacidad de investigar, aprender, experimentar y resolver problemas de manera autónoma.

Se permite utilizar documentación oficial, tutoriales, repositorios de referencia, asistentes de programación y herramientas de inteligencia artificial durante todo el proceso de desarrollo.

Sin embargo, cada integrante deberá comprender las decisiones adoptadas, la arquitectura implementada, los mecanismos de persistencia y el comportamiento de la aplicación ante fallos.

**La inteligencia artificial es una herramienta de apoyo, no un sustituto del criterio profesional.**

Como futuros ingenieros, deberán ser capaces de adaptarse a nuevas tecnologías, validar las soluciones generadas y defender técnicamente sus implementaciones.

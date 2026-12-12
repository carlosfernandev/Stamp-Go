### Consideración especial: funcionamiento Offline First

La aplicación no deberá depender permanentemente de una conexión a Internet para cargar su interfaz o consultar información previamente obtenida.

Como mínimo, deberá garantizar los siguientes niveles de autonomía:

- **Nivel 1 — Interfaz offline:** iniciar la aplicación y navegar sin conexión.
- **Nivel 2 — Lectura offline:** consultar información previamente descargada y almacenada de manera persistente.
- **Nivel 3 — Escritura offline:** registrar operaciones localmente y sincronizarlas posteriormente con el servidor. Este nivel será opcional.

**Importante:** mostrar únicamente un mensaje indicando que no existe conexión no constituye una implementación suficiente de funcionamiento offline.

### 05. Requisitos no funcionales

| ID | Atributo de calidad | Criterio de cumplimiento |
|---|---|---|
| **RNF01** | **Disponibilidad local** | Las funcionalidades locales deberán mantenerse disponibles ante la pérdida de comunicación con los servicios remotos. |
| **RNF02** | **Resiliencia** | La aplicación deberá gestionar fallos de conexión, respuestas inválidas, errores del servidor y tiempos de espera, sin cerrarse inesperadamente ni bloquear permanentemente la interfaz. |
| **RNF03** | **Interoperabilidad** | La comunicación con los servicios remotos deberá realizarse mediante contratos y mecanismos de intercambio de información claramente definidos. |
| **RNF04** | **Mantenibilidad** | Organizar el código separando la interfaz, lógica de aplicación, comunicación remota y persistencia local. |
| **RNF05** | **Usabilidad** | Proporcionar una interfaz coherente, adaptable a dispositivos móviles, con navegación comprensible y retroalimentación ante las operaciones realizadas. |
| **RNF06** | **Rendimiento** | Evitar solicitudes remotas innecesarias, cargas indefinidas y operaciones que bloqueen la interfaz. Configurar tiempos de espera finitos y mostrar indicadores de carga cuando corresponda. |
| **RNF07** | **Seguridad** | Proteger las credenciales y tokens mediante mecanismos adecuados de almacenamiento, utilizar HTTPS para servicios remotos desplegados públicamente y evitar exponer secretos en el código fuente. |
| **RNF08** | **Integridad de datos** | Evitar la pérdida o corrupción de información local durante actualizaciones fallidas. Diferenciar los datos almacenados de aquellos confirmados recientemente por el servidor. |
| **RNF09** | **Portabilidad** | Utilizar una tecnología compatible con el desarrollo móvil y documentar los destinos adicionales que admite, considerando las limitaciones de las dependencias seleccionadas. |
| **RNF10** | **Observabilidad** | Incorporar registros que permitan identificar errores de comunicación, consultas locales, actualizaciones de información y eventos relevantes, sin exponer información sensible. |
| **RNF11** | **Independencia de ejecución** | La aplicación compilada deberá ejecutarse sin requerir un IDE, servidor de desarrollo, Expo Go o servicio equivalente para cargar su interfaz. |

### 06. Arquitectura de referencia

La aplicación deberá contar con una organización arquitectónica que permita gestionar de manera diferenciada las fuentes de información locales y remotas.

**Estructura de referencia:**

```text
📱 Capa de presentación
   Pantallas, componentes y navegación
              ↓
Lógica de aplicación
   Reglas, estados y operaciones
              ↓
Repositorio o gestor de datos
   Coordinación de fuentes locales y remotas
              ↙              ↘
💾 Fuente local       ☁️ Fuente remota
Persistencia en       APIs y servicios
el dispositivo        distribuidos

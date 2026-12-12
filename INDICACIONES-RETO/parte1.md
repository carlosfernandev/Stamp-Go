# RETO: BEYOND THE BROWSER

## Desarrollo de aplicaciones móviles y multiplataforma con autonomía offline

**Desarrollo móvil** · **Offline First** · **Multiplataforma** · **Resiliencia**

---

## 01. Declarativa de la actividad

El desarrollo de aplicaciones distribuidas no se limita a la construcción de servicios remotos o interfaces accesibles mediante un navegador web. Los sistemas modernos deben proporcionar experiencias funcionales desde diferentes dispositivos, plataformas y condiciones de conectividad.

Como parte de este reto, cada equipo deberá diseñar, desarrollar, compilar y distribuir una **aplicación móvil funcional**, utilizando tecnologías modernas de desarrollo móvil o multiplataforma.

La aplicación deberá comunicarse con servicios remotos, consumir información real, gestionar datos de manera persistente en el dispositivo y mantener funcionalidades disponibles incluso cuando no exista conexión a Internet o cuando el servidor se encuentre temporalmente fuera de servicio.

Cada equipo tendrá libertad para definir el propósito, alcance funcional, diseño y tecnología de su aplicación, siempre que cumpla los requisitos establecidos en esta actividad.

Se permitirá reutilizar servicios, APIs y componentes desarrollados en actividades anteriores, así como construir nuevos servicios cuando resulte necesario.

> 💡 **El verdadero desafío**
>
> Construir una aplicación que funcione cuando todos los servicios están disponibles es relativamente sencillo. El reto consiste en diseñar una aplicación que continúe siendo útil cuando la comunicación con el resto del sistema se interrumpe.

---

## 02. Objetivos de aprendizaje

- Explorar tecnologías modernas de desarrollo móvil y multiplataforma.
- Construir aplicaciones capaces de ejecutarse de manera independiente del entorno de desarrollo.
- Integrar clientes móviles con servicios remotos mediante contratos de comunicación.
- Implementar mecanismos de persistencia y gestión local de información.
- Diseñar aplicaciones capaces de operar ante fallos parciales de comunicación.
- Aplicar principios de resiliencia, interoperabilidad, seguridad y separación de responsabilidades.
- Comprender el proceso de compilación, empaquetado, distribución e instalación de aplicaciones.
- Explorar las posibilidades de reutilización de código entre diferentes plataformas.

---

## 03. Tecnologías permitidas

Cada equipo podrá seleccionar una de las siguientes alternativas tecnológicas de acuerdo con sus intereses, conocimientos y capacidades de aprendizaje.

### Ruta A — Flutter

- **Lenguaje:** Dart.
- Desarrollo móvil, web y escritorio a partir de una base de código compartida.

### Ruta B — React Native

- **Lenguaje:** JavaScript o TypeScript.
- Desarrollo móvil mediante React Native, con posibilidad de utilizar Expo.

### Ruta C — Capacitor / Ionic

- **Tecnologías:** HTML, CSS, JavaScript o TypeScript.
- Desarrollo mediante Angular, React, Vue, Svelte u otro frontend compatible, empaquetando localmente los recursos de la aplicación.

### Ruta D — PWA

- **Tecnologías:** Stack web de libre elección.
- Aplicación web progresiva con Service Worker, almacenamiento persistente y mecanismos de funcionamiento offline. Deberá incluir una APK generada mediante una estrategia de empaquetado compatible.

### Consideraciones tecnológicas

- Los equipos podrán utilizar la misma tecnología.
- No es obligatorio implementar la aplicación utilizando múltiples frameworks.
- La compilación para Android será obligatoria.
- La distribución para escritorio, iOS o plataformas adicionales será opcional.
- No se requiere publicar la aplicación en tiendas oficiales.

---

## 04. Requisitos funcionales obligatorios

Todos los equipos deberán implementar los siguientes requisitos, independientemente de la temática y tecnología seleccionadas.

| ID | Requisito | Descripción |
|---|---|---|
| **RF01** | **Aplicación móvil instalable** | Generar una APK funcional que pueda instalarse y ejecutarse en un dispositivo Android sin depender del entorno de desarrollo. |
| **RF02** | **Navegación funcional** | Implementar al menos cinco pantallas funcionales, coherentes con el propósito de la aplicación y conectadas mediante un sistema de navegación. |
| **RF03** | **Autenticación** | Implementar un mecanismo de autenticación integrado con el backend y gestionar adecuadamente la sesión del usuario. |
| **RF04** | **Integración con servicios remotos** | Consumir información real desde servicios remotos mediante una API. La aplicación deberá implementar operaciones de consulta y al menos una operación que modifique información del servidor. |
| **RF05** | **Persistencia local** | Almacenar de manera persistente información obtenida desde los servicios remotos. Los datos deberán conservarse después de cerrar y volver a iniciar la aplicación. |
| **RF06** | **Inicio sin conexión** | Después de una primera inicialización exitosa, la aplicación deberá poder cerrarse completamente y volver a ejecutarse sin conexión a Internet, respetando las políticas de acceso y sesión implementadas. |
| **RF07** | **Consulta offline** | Permitir la consulta y navegación sobre información previamente almacenada, incluyendo listados y detalles, sin realizar solicitudes exitosas al servidor. |
| **RF08** | **Estado de conectividad** | Informar al usuario cuando no exista conexión o cuando los servicios remotos no se encuentren disponibles. |
| **RF09** | **Actualización de información** | Permitir actualizar los datos locales cuando se restablezca la comunicación con el servidor, de manera automática o manual. |
| **RF10** | **Última actualización** | Mostrar la fecha y hora de la última actualización exitosa de la información consultada. |
| **RF11** | **Degradación controlada** | Gestionar las funcionalidades que requieren comunicación remota, evitando presentar operaciones como exitosas cuando no han sido confirmadas por el servidor. |
| **RF12** | **Cierre de sesión** | Permitir finalizar la sesión, invalidando las credenciales locales y evitando el acceso indebido a información perteneciente a otros usuarios del dispositivo. |

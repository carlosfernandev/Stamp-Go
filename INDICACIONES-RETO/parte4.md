## 11. Repositorio del proyecto

Cada equipo deberá publicar la totalidad del proyecto en un **repositorio público de GitHub**.

El repositorio deberá contener, como mínimo:

- Código fuente completo de la aplicación móvil.
- Código fuente de los servicios desarrollados o enlaces públicos a los repositorios de los servicios reutilizados.
- Archivos de configuración y dependencias necesarias.
- Archivo de ejemplo de variables de entorno, cuando corresponda.
- APK compilada y lista para instalar, preferentemente mediante GitHub Releases.
- Ejecutables de plataformas adicionales, si fueron desarrollados.
- Diagrama de arquitectura.
- Evidencias de las pruebas realizadas.
- Archivo README.md con la documentación completa.

### 📂 Estructura referencial del repositorio

nombre-del-proyecto/
├── mobile/
│   └── Codigo fuente de la aplicacion
├── backend/
│   └── Servicios desarrollados (si aplica)
├── docs/
│   ├── arquitectura.md
│   └── pruebas.md
├── assets/
├── .env.example
├── .gitignore
└── README.md

GitHub Releases:
└── v1.0.0
    ├── aplicacion.apk
    └── ejecutable-escritorio.zip (opcional)

### Contenido mínimo del README.md

1. Nombre y descripción de la aplicación.
2. Integrantes del equipo.
3. Tecnologías utilizadas y justificación de su selección.
4. Requisitos e instrucciones de instalación.
5. Instrucciones de compilación y generación de la APK.
6. Configuración de los servicios remotos.
7. Descripción y diagrama de la arquitectura implementada.
8. Mecanismos de persistencia local.
9. Estrategia de funcionamiento offline.
10. Manejo de errores y recuperación de conectividad.
11. Resultados de las pruebas realizadas.
12. Limitaciones conocidas y funcionalidades adicionales.
13. Enlace de descarga de la APK.
14. Enlace al video de demostración.

## 12. Video de demostración y defensa

### 🎥 Defensa técnica de la solución

Cada equipo deberá elaborar un video de entre **5 y 8 minutos** en el que todos los integrantes participen en la explicación y demostración de la solución desarrollada.

El video deberá incluir:

1. Presentación general de la aplicación y su propósito.
2. Tecnología seleccionada y justificación.
3. Explicación de la arquitectura implementada.
4. Demostración de la APK instalada en un dispositivo Android.
5. Consumo de información real desde los servicios remotos.
6. Explicación del mecanismo de almacenamiento persistente local.
7. Demostración del funcionamiento en modo avión.
8. Cierre y reapertura de la aplicación sin conexión.
9. Consulta de información previamente almacenada.
10. Recuperación de conectividad y actualización de datos.
11. Demostración del comportamiento ante la indisponibilidad del backend.
12. Explicación de las funcionalidades adicionales, si corresponde.
13. Conclusiones técnicas y dificultades encontradas.

El video deberá mostrar el funcionamiento real de la aplicación. No se considerará suficiente una presentación de diapositivas, capturas de pantalla estáticas o una explicación exclusivamente teórica.

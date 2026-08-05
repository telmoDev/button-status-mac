# Baner Demo - macOS System Monitor 🖥️📊

Un monitor de sistema ligero e intuitivo diseñado para **macOS**, alojado directamente en la **Barra de Menús (Menu Bar)**. Desarrollado con **Swift** y **SwiftUI**.

---

## 🌟 Características Principal

- ⚡ **Monitoreo en Tiempo Real**:
  - **CPU**: Uso de usuario, sistema e inactivo, junto con distribución de carga y gráfico de historial (sparkline).
  - **Memoria RAM**: Desglose detallado por aplicaciones, memoria *Wired*, comprimida y libre.
  - **Red / Tráfico**: Velocidad de descarga y subida en tiempo real (MB/s, KB/s) más total de datos recibidos y enviados.
- 📌 **Integración en la Barra de Menús**:
  - Estado compacto siempre visible en la barra superior de macOS (Velocidad de Descarga • CPU% • RAM%).
  - Panel desplegable (*Popover*) rápido al hacer clic.
- ⚙️ **Frecuencia Ajustable**:
  - Cambia el intervalo de actualización fácilmente a 1s, 2s o 5s, o actualiza manualmente.
- 🎨 **Interfaz Moderna**:
  - Diseño nativo adaptado al modo claro/oscuro de macOS con indicadores visuales de estado (Normal, Alto, Crítico).

---

## 🛠️ Requisitos e Instalación

### Requisitos
- **macOS 13.0** o posterior.
- **Xcode 14.0+** (para compilar desde el código fuente).

### Compilación desde Xcode
1. Clona el repositorio:
   ```bash
   git clone <URL_DEL_REPOSITORIO>
   cd baner-demo
   ```
2. Abre el proyecto en Xcode:
   ```bash
   open baner-demo.xcodeproj
   ```
3. Ejecuta la aplicación presionando `Cmd + R` o selecciona **Product > Run**.

---

## 📂 Estructura del Proyecto

```text
baner-demo/
├── baner-demo/
│   ├── baner_demoApp.swift      # Punto de entrada de la aplicación
│   ├── StatusBarController.swift # Controlador del elemento de la Barra de Menús
│   ├── SystemMonitor.swift       # Lógica y llamadas a API de sistema (Mach/Kernel)
│   ├── ContentView.swift         # Vistas e interfaz SwiftUI
│   └── Assets.xcassets           # Iconos y colores
├── baner-demo.xcodeproj/         # Configuración del proyecto Xcode
├── .gitignore                    # Reglas para Git e iOS/macOS
└── README.md                     # Documentación del proyecto
```

---

## 📄 Licencia

Este proyecto está bajo la Licencia MIT.

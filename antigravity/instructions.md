# Agent Instructions for Kinetic

## ⚡ Performance First (Critical)
- **Const Everything:** Usa constructores `const` siempre que sea posible para evitar rebuilds.
- **Build Method Purity:** Prohibido realizar lógica pesada, cálculos o peticiones dentro del `build()`. Mueve la lógica a los `Providers`.
- **Small Widgets:** Prefiere crear un nuevo `StatelessWidget` antes que una función que devuelva un Widget (mejora la optimización del árbol).
- **Lazy Loading:** Usa `ListView.builder` para cualquier lista de ejercicios o logs.

## 🛠️ Development Workflow
- **Code Generation:** Tras cambiar modelos, corre: `dart run build_runner build --delete-conflicting-outputs`.
- **Linting:** Respeta estrictamente las reglas de `analysis_options.yaml`. Evita `print()`, usa `logger`.
- **Refactoring:** Si un archivo supera las 300 líneas, divídelo en sub-widgets o servicios.

## 🛡️ Error & State Handling
- **State:** No uses `setState` en pantallas grandes. Usa `ref.watch` de Riverpod para actualizaciones granulares.
- **Async Data:** Maneja siempre los estados de `loading` y `error` usando el patrón `.when()` de Riverpod.
- **Safety:** Usa `Theme.of(context)` para colores y `MediaQuery` (o `LayoutBuilder`) para adaptabilidad.

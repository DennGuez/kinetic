# Agent Instructions for Kinetic

## ⚡ Performance First (Critical)
- **Const Everything:** Usa constructores `const` siempre que sea posible para evitar rebuilds.
- **Build Method Purity:** Prohibido realizar lógica pesada, cálculos o peticiones dentro del `build()`. Mueve la lógica a los `Providers`.
- **Small Widgets:** Prefiere crear un nuevo `StatelessWidget` antes que una función que devuelva un Widget (mejora la optimización del árbol).
- **Lazy Loading:** Usa `ListView.builder` para cualquier lista de ejercicios o logs.

## 🛠️ Development Workflow
- **Code Generation:** Tras cambiar tablas, DAOs, modelos generados o anotaciones, corre: `dart run build_runner build --delete-conflicting-outputs`.
- **Linting:** Respeta estrictamente las reglas de `analysis_options.yaml`. Evita `print()`, usa `logger`.
- **Refactoring:** Si un archivo supera las 300 líneas, divídelo en sub-widgets o servicios.
- **Drift Migrations:** Todo cambio de persistencia estructural debe pasar por Drift/SQLite como fuente local y dejar explícita la estrategia de migración y sync con Supabase.
- **Cloud Backup Model:** No reintroduzcas sync fino por fila durante el workout activo. Usa cola local, snapshots de rutina y archives de sesiones completadas.

## 🛡️ Error & State Handling
- **State:** No uses `setState` para estado persistente ni en pantallas grandes. Usa `ref.watch` de Riverpod y repositorios local-first para actualizaciones granulares.
- **Async Data:** Maneja siempre los estados de `loading` y `error` usando el patrón `.when()` de Riverpod.
- **Safety:** Usa `Theme.of(context)` para colores y `MediaQuery` (o `LayoutBuilder`) para adaptabilidad.
- **Offline First Rule:** La UI debe leer siempre desde Drift. Supabase solo entra para auth, backup, restore y sync diferido fuera del hot path del workout.

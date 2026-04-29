# Project: Kinetic (Gym Tracker)

## Business Logic
- **Concept:** Una app minimalista y rápida para registrar entrenamientos sin fricción.
- **Target:** Usuarios de gimnasio que quieren trackear progreso sin distracciones sociales.
- **Core Entities:**
  - **User:** Perfil con auth vía Supabase.
  - **Session:** Un entrenamiento fechado.
  - **Exercise:** Ejercicio individual dentro de una sesión.
  - **Set:** Datos de peso y repeticiones para cada ejercicio.

## Key Features (MVP)
- **Auth:** Login/Registro mediante Supabase Auth.
- **Dashboard:** Resumen de las últimas sesiones de entrenamiento.
- **Exercise Library:** Listado simple de ejercicios predefinidos.
- **Workout Logger:** Pantalla para añadir ejercicios, sets y peso en tiempo real.
- **Progress:** Visualización simple del histórico de peso por ejercicio.

## Tone & Feel
- **Style:** Dark Mode por defecto, estilo "High-Performance".
- **UX:** Priorizar la entrada de datos rápida (pocos clicks para guardar un set).

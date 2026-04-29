# Technical Instructions: Flutter + Riverpod + Supabase

## Tech Stack
- **Framework:** Flutter (Latest)
- **State Management:** Riverpod con Generators (`@riverpod`).
- **Backend:** Supabase (Auth & Database).
- **Navigation:** GoRouter.
- **Local Cache:** Isar (para uso offline en el gym).

## Coding Standards
- **Architecture:** Feature-first. Carpetas: `lib/features/[auth, workout, profile]`.
- **UI:** Usar `ConsumerWidget`. Separar widgets pesados en componentes pequeños en `lib/features/[feature]/widgets/`.
- **Database:** Usar el cliente oficial de Supabase. Definir un `supabaseProvider` global.
- **Styling:** Usar `ThemeData` con una paleta de colores Kinetic (Negro, Gris oscuro, Acento en Verde Neón o Cyan).

## Performance Rules
- Usar `const` en todos los constructores posibles.
- Manejar estados de carga y error con `AsyncValue` de Riverpod.
- No guardar lógica de negocio en la UI; usar `Notifiers`.

class SeedExerciseDefinition {
  final String id;
  final String name;
  final String category;

  const SeedExerciseDefinition({
    required this.id,
    required this.name,
    required this.category,
  });
}

const systemExerciseCategories = <String>[
  'Chest',
  'Back',
  'Shoulders',
  'Arms',
  'Legs',
  'Glutes',
  'Core',
  'Cardio',
];

const defaultExerciseCatalog = <SeedExerciseDefinition>[
  SeedExerciseDefinition(
    id: 'system-chest-barbell-bench-press',
    name: 'Barbell Bench Press',
    category: 'Chest',
  ),
  SeedExerciseDefinition(
    id: 'system-chest-incline-dumbbell-press',
    name: 'Incline Dumbbell Press',
    category: 'Chest',
  ),
  SeedExerciseDefinition(
    id: 'system-back-deadlift',
    name: 'Deadlift',
    category: 'Back',
  ),
  SeedExerciseDefinition(
    id: 'system-back-seated-cable-row',
    name: 'Seated Cable Row',
    category: 'Back',
  ),
  SeedExerciseDefinition(
    id: 'system-shoulders-overhead-press',
    name: 'Overhead Press',
    category: 'Shoulders',
  ),
  SeedExerciseDefinition(
    id: 'system-shoulders-lateral-raise',
    name: 'Lateral Raise',
    category: 'Shoulders',
  ),
  SeedExerciseDefinition(
    id: 'system-arms-barbell-curl',
    name: 'Barbell Curl',
    category: 'Arms',
  ),
  SeedExerciseDefinition(
    id: 'system-arms-triceps-pushdown',
    name: 'Triceps Pushdown',
    category: 'Arms',
  ),
  SeedExerciseDefinition(
    id: 'system-legs-back-squat',
    name: 'Back Squat',
    category: 'Legs',
  ),
  SeedExerciseDefinition(
    id: 'system-legs-leg-press',
    name: 'Leg Press',
    category: 'Legs',
  ),
  SeedExerciseDefinition(
    id: 'system-glutes-hip-thrust',
    name: 'Hip Thrust',
    category: 'Glutes',
  ),
  SeedExerciseDefinition(
    id: 'system-glutes-bulgarian-split-squat',
    name: 'Bulgarian Split Squat',
    category: 'Glutes',
  ),
  SeedExerciseDefinition(
    id: 'system-core-hanging-leg-raise',
    name: 'Hanging Leg Raise',
    category: 'Core',
  ),
  SeedExerciseDefinition(
    id: 'system-core-cable-crunch',
    name: 'Cable Crunch',
    category: 'Core',
  ),
  SeedExerciseDefinition(
    id: 'system-cardio-treadmill-run',
    name: 'Treadmill Run',
    category: 'Cardio',
  ),
  SeedExerciseDefinition(
    id: 'system-cardio-rowing-machine',
    name: 'Rowing Machine',
    category: 'Cardio',
  ),
];

String normalizeExerciseCategory(String? rawCategory) {
  final category = rawCategory?.trim();
  if (category == null || category.isEmpty) {
    return 'Core';
  }

  if ([
    'custom',
    'general',
    'mobility',
    'full body',
  ].contains(category.toLowerCase())) {
    return 'Core';
  }

  for (final systemCategory in systemExerciseCategories) {
    if (systemCategory.toLowerCase() == category.toLowerCase()) {
      return systemCategory;
    }
  }

  return 'Core';
}

class SeedExerciseDefinition {
  final String name;
  final String category;

  const SeedExerciseDefinition({required this.name, required this.category});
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
  SeedExerciseDefinition(name: 'Barbell Bench Press', category: 'Chest'),
  SeedExerciseDefinition(name: 'Incline Dumbbell Press', category: 'Chest'),
  SeedExerciseDefinition(name: 'Deadlift', category: 'Back'),
  SeedExerciseDefinition(name: 'Seated Cable Row', category: 'Back'),
  SeedExerciseDefinition(name: 'Overhead Press', category: 'Shoulders'),
  SeedExerciseDefinition(name: 'Lateral Raise', category: 'Shoulders'),
  SeedExerciseDefinition(name: 'Barbell Curl', category: 'Arms'),
  SeedExerciseDefinition(name: 'Triceps Pushdown', category: 'Arms'),
  SeedExerciseDefinition(name: 'Back Squat', category: 'Legs'),
  SeedExerciseDefinition(name: 'Leg Press', category: 'Legs'),
  SeedExerciseDefinition(name: 'Hip Thrust', category: 'Glutes'),
  SeedExerciseDefinition(name: 'Bulgarian Split Squat', category: 'Glutes'),
  SeedExerciseDefinition(name: 'Hanging Leg Raise', category: 'Core'),
  SeedExerciseDefinition(name: 'Cable Crunch', category: 'Core'),
  SeedExerciseDefinition(name: 'Treadmill Run', category: 'Cardio'),
  SeedExerciseDefinition(name: 'Rowing Machine', category: 'Cardio'),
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

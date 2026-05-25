const orderedRoutineWeekdayKeys = <String>[
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];

const routineWeekdayLabels = <String, String>{
  'monday': 'Monday',
  'tuesday': 'Tuesday',
  'wednesday': 'Wednesday',
  'thursday': 'Thursday',
  'friday': 'Friday',
  'saturday': 'Saturday',
  'sunday': 'Sunday',
};

String routineWeekdayLabel(String weekdayKey) {
  return routineWeekdayLabels[weekdayKey] ?? 'Monday';
}

String routineWeekdayKeyForDate(DateTime date) {
  return orderedRoutineWeekdayKeys[date.weekday - 1];
}

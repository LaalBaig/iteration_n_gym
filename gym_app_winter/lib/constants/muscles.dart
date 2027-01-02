/// The muscles an exercise can target, by body region. The first name of a
/// region also stands for the region as a whole.
const muscleRegions = {
  'Chest': ['Chest', 'Upper Chest', 'Lower Chest'],
  'Back': ['Back', 'Lats', 'Traps', 'Rhomboids', 'Lower Back'],
  'Shoulders': ['Shoulders', 'Front Delt', 'Side Delt', 'Rear Delt', 'Rotator Cuff'],
  'Arms': ['Arms', 'Biceps', 'Triceps', 'Brachialis', 'Forearms'],
  'Core': ['Core', 'Obliques'],
  'Legs': ['Legs', 'Quads', 'Hamstrings', 'Glutes', 'Calves', 'Adductors'],
};

/// Every muscle name. The one list behind the custom exercise picker,
/// `assets/exercises.json` (a test checks it) and the order of the rows in
/// the Stats tab's "Over time".
final allMuscles = [for (final region in muscleRegions.values) ...region, 'Cardio'];

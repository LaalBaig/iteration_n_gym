import 'dart:convert';

/// The routines on the Explore page, as `insertRoutine` saves them.
///
/// Every exercise must be in assets/exercises.json under exactly this name. A
/// name that is not there becomes a second exercise when it is logged, with a
/// history of its own and no muscles (see exercise_catalog_test.dart).
final List<Map<String, dynamic>> readyMadeRoutines = [
  {
    'title': 'Full Body Beginner',
    'description': 'A great starting point for beginners to build foundational strength.',
    'exercises': [
      _exercise('Squat', 'Legs', sets: 3, reps: 10),
      _exercise('Bench Press', 'Chest', sets: 3, reps: 10),
      _exercise('Barbell Row', 'Back', sets: 3, reps: 10),
      _exercise('Dumbbell Shoulder Press', 'Shoulders', sets: 3, reps: 10),
    ],
  },
  {
    'title': 'Push Day (PPL)',
    'description': 'Focuses on chest, shoulders, and triceps.',
    'exercises': [
      _exercise('Bench Press', 'Chest', sets: 3, reps: 8),
      _exercise('Incline Dumbbell Press', 'Chest', sets: 3, reps: 10),
      _exercise('Dumbbell Shoulder Press', 'Shoulders', sets: 3, reps: 10),
      _exercise('Lateral Raise', 'Shoulders', sets: 3, reps: 15),
      _exercise('Tricep Extensions', 'Arms', sets: 3, reps: 12),
    ],
  },
  {
    'title': 'Pull Day (PPL)',
    'description': 'Focuses on back and biceps.',
    'exercises': [
      _exercise('Deadlift', 'Back', sets: 3, reps: 5),
      _exercise('Lat Pulldown', 'Back', sets: 3, reps: 10),
      _exercise('Seated Cable Row', 'Back', sets: 3, reps: 10),
      _exercise('Bicep Curls', 'Arms', sets: 3, reps: 12),
      _exercise('Hammer Curls', 'Arms', sets: 3, reps: 12),
    ],
  },
  {
    'title': 'Leg Day (PPL)',
    'description': 'Focuses on quads, hamstrings, and calves.',
    'exercises': [
      _exercise('Squat', 'Legs', sets: 3, reps: 8),
      _exercise('Leg Press', 'Legs', sets: 3, reps: 10),
      _exercise('Romanian Deadlift', 'Legs', sets: 3, reps: 10),
      _exercise('Leg Extension', 'Legs', sets: 3, reps: 12),
      _exercise('Calf Raise', 'Legs', sets: 4, reps: 15),
    ],
  },
  {
    'title': 'Upper Body Focus',
    'description': 'Comprehensive upper body workout hitting all major muscle groups.',
    'exercises': [
      _exercise('Bench Press', 'Chest', sets: 3, reps: 8),
      _exercise('Barbell Row', 'Back', sets: 3, reps: 8),
      _exercise('Dumbbell Shoulder Press', 'Shoulders', sets: 3, reps: 10),
      _exercise('Lat Pulldown', 'Back', sets: 3, reps: 10),
      _exercise('Bicep Curls', 'Arms', sets: 3, reps: 12),
      _exercise('Tricep Extensions', 'Arms', sets: 3, reps: 12),
    ],
  },
  {
    'title': 'Lower Body Focus',
    'description': 'Comprehensive lower body workout for leg strength and development.',
    'exercises': [
      _exercise('Squat', 'Legs', sets: 4, reps: 8),
      _exercise('Romanian Deadlift', 'Legs', sets: 3, reps: 10),
      _exercise('Walking Lunges', 'Legs', sets: 3, reps: 12),
      _exercise('Leg Curl', 'Legs', sets: 3, reps: 12),
      _exercise('Calf Raise', 'Legs', sets: 3, reps: 15),
    ],
  },
];

/// Names the routines above had before 1.2.0, and the catalog exercise each one
/// means. `AppDatabase.moveToCatalogNames` uses it to repair what users saved.
const oldReadyMadeNames = {
  'Bench Press (Barbell)': 'Bench Press',
  'Bent Over Row (Barbell)': 'Barbell Row',
  'Bicep Curl (Dumbbell)': 'Bicep Curls',
  'Deadlift (Barbell)': 'Deadlift',
  'Hammer Curl (Dumbbell)': 'Hammer Curls',
  'Incline Bench Press (Dumbbell)': 'Incline Dumbbell Press',
  'Lat Pulldown (Cable)': 'Lat Pulldown',
  'Lateral Raise (Dumbbell)': 'Lateral Raise',
  'Leg Curl (Machine)': 'Leg Curl',
  'Leg Extension (Machine)': 'Leg Extension',
  'Overhead Press (Dumbbell)': 'Dumbbell Shoulder Press',
  'Romanian Deadlift (Dumbbell)': 'Romanian Deadlift',
  'Squat (Barbell)': 'Squat',
  'Triceps Extension (Cable)': 'Tricep Extensions',
  'Walking Lunge': 'Walking Lunges',
};

/// Old names whose sets must not be mixed with the catalog exercise's: the
/// weight of one dumbbell does not compare with a barbell. They stay a second
/// exercise when the user has sets of both (user decision, 2027-01-01).
const oldNamesKeptApart = {'Romanian Deadlift (Dumbbell)'};

Map<String, dynamic> _exercise(String name, String category, {required int sets, required int reps}) => {
  'name': name,
  'category': category,
  'exerciseType': 'Weighted',
  'trackingType': 'Reps',
  'sets': jsonEncode([
    for (var i = 0; i < sets; i++) {'weight': 0, 'reps': reps, 'isCompleted': 0},
  ]),
};

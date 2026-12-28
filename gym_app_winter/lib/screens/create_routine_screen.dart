import 'dart:convert';
import 'package:gym_app_winter/utils/responsive_helper.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart';

enum _LeaveChoice { save, discard }

class CreateRoutineScreen extends StatefulWidget {
  const CreateRoutineScreen({super.key, this.routine});

  /// The routine to edit; null to create a new one.
  final RoutineWithExercises? routine;

  @override
  State<CreateRoutineScreen> createState() => _CreateRoutineScreenState();
}

class _CreateRoutineScreenState extends State<CreateRoutineScreen> {
  final TextEditingController _titleController = TextEditingController();
  final List<Exercise> _exercises = [];
  final Map<String, List<Map<String, dynamic>>> _routineSets = {};
  bool _showHelpBanner = true;
  bool _isSaving = false;
  bool _isReordering = false;
  String? _newlyAddedExerciseId;
  GlobalKey? _newlyAddedCardKey;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    if (_isEditing) _loadRoutine(widget.routine!);
    _savedState = _currentState();
    _titleController.addListener(_onTitleChanged);
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTitleChanged);
    _titleController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  static LogSetCardVariant _variantOf(Exercise e) => variantFor(
        trackingType: e.trackingType,
        exerciseType: e.exerciseType,
        category: e.category,
      );

  bool get _isEditing => widget.routine != null;

  /// What the screen opened with, to tell whether anything has changed.
  late final String _savedState;

  String _currentState() => jsonEncode([
        _titleController.text.trim(),
        for (final e in _exercises) [e.name, _routineSets[e.id]],
      ]);

  bool get _hasUnsavedChanges => _currentState() != _savedState;

  static List<Map<String, dynamic>> _emptySets() => [
        {'weight': 0, 'reps': 0, 'isCompleted': 0},
      ];

  void _loadRoutine(RoutineWithExercises routine) {
    _titleController.text = routine.routine.title;
    _showHelpBanner = false;
    for (final re in routine.exercises) {
      final id = 'routine_exercise_${re.id}';
      _exercises.add(Exercise(
        id: id,
        name: re.exerciseName,
        category: re.category,
        lastLog: '',
        exerciseType: re.exerciseType,
        trackingType: re.trackingType,
      ));
      var sets = <Map<String, dynamic>>[];
      try {
        sets = (jsonDecode(re.sets ?? '[]') as List).cast<Map<String, dynamic>>().toList();
      } catch (e) {
        debugPrint('Reading routine sets failed: $e');
      }
      // Never empty: LogSetCard would show the active workout's sets instead.
      _routineSets[id] = sets.isEmpty ? _emptySets() : sets;
    }
  }

  /// Names must be unique: a workout started from the routine keys its sets
  /// by exercise name.
  bool _refuseDuplicate(Exercise exercise) {
    if (!_exercises.any((e) => e.name == exercise.name)) return false;
    _showMessage("${exercise.name} is already in this routine");
    return true;
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
  }

  /// Back was pressed (or Cancel) and the screen was not allowed to close.
  void _onBackBlocked() async {
    if (_isSaving) return;
    if (_isReordering) {
      setState(() => _isReordering = false);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final choice = await showDialog<_LeaveChoice>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          title: Text(_isEditing ? "Save your changes?" : "Save this routine?"),
          content: Text("If you leave without saving, your changes are lost."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, _LeaveChoice.discard),
              child: Text("Discard", style: TextStyle(color: colorScheme.error)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text("Continue Editing", style: TextStyle(color: colorScheme.onSurfaceVariant)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, _LeaveChoice.save),
              child: Text("Save", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
    if (!mounted) return;
    switch (choice) {
      case _LeaveChoice.discard:
        Navigator.of(context).pop();
      case _LeaveChoice.save:
        if (_titleController.text.trim().isEmpty) {
          _showMessage("Give the routine a title first");
        } else if (_exercises.isEmpty) {
          _showMessage("Add an exercise first");
        } else {
          _saveRoutine();
        }
      case null:
        break;
    }
  }

  void _onTitleChanged() {
    setState(() {}); // Rebuild to update Save button state
  }

  void _navigateToAddExercise() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Future.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;
    final result = await context.push('/add_exercise?mode=routine');
    if (result != null) {
      Exercise? exercise;
      if (result is Exercise) {
        exercise = result;
      } else if (result is CatalogExercise) {
        exercise = Exercise(
          id: result.id,
          name: result.name,
          category: result.category,
          lastLog: '',
          exerciseType: result.exerciseType,
          trackingType: result.trackingType,
        );
      }
      if (exercise != null && mounted && !_refuseDuplicate(exercise)) {
        setState(() {
          _exercises.add(exercise!);
          _routineSets[exercise.id] = _emptySets();
          _newlyAddedExerciseId = exercise.id;
          _newlyAddedCardKey = GlobalKey();
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_newlyAddedCardKey?.currentContext != null) {
            Scrollable.ensureVisible(
              _newlyAddedCardKey!.currentContext!,
              alignment: 0.4,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
          _newlyAddedExerciseId = null;
        });
      }
    }
  }

  void _removeExercise(int index) {
    final exercise = _exercises[index];
    setState(() {
      _exercises.removeAt(index);
      _routineSets.remove(exercise.id);
    });
  }

  void _saveRoutine() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _exercises.isEmpty) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final db = DatabaseService().db;
      final exercisesMap = _exercises.map((e) {
        final map = e.toMap();
        final setsList = _routineSets[e.id] ?? [];
        map['sets'] = jsonEncode(setsList);
        return map;
      }).toList();

      if (_isEditing) {
        await db.updateRoutine(widget.routine!.routine.id, title, exercisesMap);
      } else {
        await db.insertRoutine(title, exercisesMap);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? "Routine updated" : "Routine created successfully!"),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to save routine: $e"),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final bool isSaveEnabled = _titleController.text.trim().isNotEmpty && _exercises.isNotEmpty && !_isSaving;

    return PopScope(
      canPop: !_isSaving && !_isReordering && !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBackBlocked();
      },
      child: _buildScaffold(theme, colorScheme, isDark, isSaveEnabled),
    );
  }

  Widget _buildScaffold(ThemeData theme, ColorScheme colorScheme, bool isDark, bool isSaveEnabled) {
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Left Action Button
            _isReordering
                ? const SizedBox.shrink()
                : TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      "Cancel",
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontSize: ResponsiveHelper.sp(18),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
            // Title
            Text(
              _isReordering ? "Reorder Exercises" : (_isEditing ? "Edit Routine" : "Create Routine"),
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: ResponsiveHelper.sp(18),
                fontWeight: FontWeight.bold,
              ),
            ),
            // Right Action Button
            _isReordering
                ? ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _isReordering = false;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(16), vertical: ResponsiveHelper.h(8)),
                      minimumSize: const Size(64, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text("Done", style: TextStyle(fontWeight: FontWeight.bold)),
                  )
                : ElevatedButton(
                    onPressed: isSaveEnabled ? _saveRoutine : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSaveEnabled ? colorScheme.primary : (isDark ? Colors.grey[800] : Colors.grey[300]),
                      foregroundColor: isSaveEnabled ? colorScheme.onPrimary : (isDark ? Colors.grey[500] : Colors.grey[600]),
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(16), vertical: ResponsiveHelper.h(8)),
                      minimumSize: const Size(64, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ).copyWith(
                      backgroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.disabled)) {
                          return isDark ? Colors.grey[800] : Colors.grey[300];
                        }
                        return colorScheme.primary;
                      }),
                      foregroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.disabled)) {
                          return isDark ? Colors.grey[600] : Colors.grey[500];
                        }
                        return colorScheme.onPrimary;
                      }),
                    ),
                    child: _isSaving
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            "Save",
                            style: TextStyle(
                              fontSize: ResponsiveHelper.sp(16),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
          ],
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Notice Banner
            if (_showHelpBanner && !_isReordering)
              Container(
                width: double.infinity,
                color: isDark ? const Color(0xFF452B00) : const Color(0xFFFFF3CD),
                padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(16), vertical: ResponsiveHelper.h(10)),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text("Creating a Routine"),
                              content: Text(
                                "Routines are workout templates you can run repeatedly. "
                                "Give your routine a name, add some exercises, define their target sets/reps, and tap Save. "
                                "You can start a workout from any of your routines at any time.",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text("Got it"),
                                ),
                              ],
                            ),
                          );
                        },
                        child: Text(
                          "You're creating a Routine. Tap for help...",
                          style: TextStyle(
                            color: isDark ? const Color(0xFFFFE0B2) : const Color(0xFF856404),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: isDark ? const Color(0xFFFFE0B2) : const Color(0xFF856404),
                        size: 16,
                      ),
                      onPressed: () {
                        setState(() {
                          _showHelpBanner = false;
                        });
                      },
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(),
                    ),
                  ],
                ),
              ),

            // Title Input
            if (!_isReordering) ...[
              Padding(
                padding: EdgeInsets.fromLTRB(24, 20, 24, 8),
                child: TextField(
                  controller: _titleController,
                  autofocus: false,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(28),
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: "Routine title",
                    hintStyle: TextStyle(
                      fontSize: ResponsiveHelper.sp(28),
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(24)),
                child: Divider(height: 1, thickness: 1),
              ),
            ],

            // Content List or Empty State
            Expanded(
              child: _exercises.isEmpty
                  ? _buildEmptyState()
                  : _buildExercisesList(colorScheme, isDark),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(48)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FaIcon(
              FontAwesomeIcons.dumbbell,
              size: ResponsiveHelper.w(50),
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
            ),
            SizedBox(height: ResponsiveHelper.h(16)),
            Text(
              "Get started by adding an exercise to your routine.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(16),
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                height: 1.4,
              ),
            ),
            SizedBox(height: ResponsiveHelper.h(24)),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _navigateToAddExercise,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(16)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
                  ),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, color: colorScheme.onPrimary),
                    SizedBox(width: ResponsiveHelper.w(8)),
                    Text(
                      "Add Exercise",
                      style: TextStyle(fontSize: ResponsiveHelper.sp(16), fontWeight: FontWeight.w600, color: colorScheme.onPrimary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExercisesList(ColorScheme colorScheme, bool isDark) {
    if (_isReordering) {
      return ReorderableListView.builder(
        padding: EdgeInsets.fromLTRB(24, 16, 24, 16),
        itemCount: _exercises.length,
        onReorderItem: (oldIndex, newIndex) {
          setState(() {
            final item = _exercises.removeAt(oldIndex);
            _exercises.insert(newIndex, item);
          });
        },
        itemBuilder: (context, index) {
          final exercise = _exercises[index];
          return Material(
            key: ValueKey(exercise.id),
            color: Colors.transparent,
            child: Card(
              margin: EdgeInsets.only(bottom: 12.0),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
                side: BorderSide(color: colorScheme.outlineVariant, width: 1.0),
              ),
              color: colorScheme.surface,
              child: ListTile(
                contentPadding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(16.0), vertical: ResponsiveHelper.h(8.0)),
                title: Text(
                  exercise.name,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(16),
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                subtitle: Text(
                  exercise.category,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(12),
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                trailing: ReorderableDragStartListener(
                  index: index,
                  child: Icon(Icons.drag_handle, color: colorScheme.onSurfaceVariant),
                ),
              ),
            ),
          );
        },
      );
    }

    final theme = Theme.of(context);
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(24.0)),
      itemCount: _exercises.length + 1,
      itemBuilder: (context, index) {
        if (index == _exercises.length) {
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(24.0)),
            child: Column(
              children: [
                SizedBox(height: ResponsiveHelper.h(16)),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _navigateToAddExercise,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.scaffoldBackgroundColor,
                      padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(16)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
                        side: BorderSide(color: colorScheme.primary, width: 1.5),
                      ),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, color: colorScheme.primary),
                        SizedBox(width: ResponsiveHelper.w(8)),
                        Text(
                          "Add Exercise",
                          style: TextStyle(fontSize: ResponsiveHelper.sp(16), fontWeight: FontWeight.w600, color: colorScheme.primary),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: ResponsiveHelper.h(12)),
                // Extra bottom spacing to allow scrolling the last exercise card to the top
                SizedBox(height: MediaQuery.of(context).size.height * 0.8),
              ],
            ),
          );
        }

        final exercise = _exercises[index];
        final variant = _variantOf(exercise);

        return Padding(
          key: exercise.id == _newlyAddedExerciseId ? _newlyAddedCardKey : null,
          padding: EdgeInsets.only(bottom: 24.0, left: 24.0, right: 24.0),
          child: LogSetCard(
            key: ValueKey(exercise.id),
            exerciseName: exercise.name,
            variant: variant,
            showLogButton: false,
            showCheckmark: false, // Hides checkmark column for routine template definition
            headerTitle: exercise.name,
            isHighlighted: exercise.id == _newlyAddedExerciseId,
            initialSets: _routineSets[exercise.id],
            onChanged: (newSets) {
              // Rebuild, so the back button knows there are changes.
              setState(() => _routineSets[exercise.id] = newSets);
            },
            onAddSet: () {},
            onFinish: (sets) {},
            onRemove: () => _removeExercise(index),
            onReplace: () async {
              FocusManager.instance.primaryFocus?.unfocus();
              await Future.delayed(const Duration(milliseconds: 50));
              if (!context.mounted) return;
              final result = await context.push('/add_exercise?mode=routine');
              if (result != null) {
                Exercise? newExercise;
                if (result is Exercise) {
                  newExercise = result;
                } else if (result is CatalogExercise) {
                  newExercise = Exercise(
                    id: result.id,
                    name: result.name,
                    category: result.category,
                    lastLog: '',
                    exerciseType: result.exerciseType,
                    trackingType: result.trackingType,
                  );
                }
                if (newExercise != null && mounted && !_refuseDuplicate(newExercise)) {
                  setState(() {
                    _exercises[index] = newExercise!;
                    final oldSets = _routineSets.remove(exercise.id);
                    // Sets of another type don't carry over: 60 kg is not 60 s.
                    _routineSets[newExercise.id] =
                        oldSets != null && _variantOf(newExercise) == variant ? oldSets : _emptySets();
                  });
                }
              }
            },
            onReorder: () {
              setState(() {
                _isReordering = true;
              });
            },
          ),
        );
      },
    );
  }
}

import 'dart:convert';
import 'dart:math';
import 'package:gym_app_winter/utils/responsive_helper.dart';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:gym_app_winter/constants/muscles.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

class CustomExerciseScreen extends StatefulWidget {
  const CustomExerciseScreen({super.key, this.exercise, this.initialName = ''});

  /// The custom exercise to edit; null to create a new one.
  final Exercise? exercise;

  /// A name to start a new one with: what the user searched for.
  final String initialName;

  @override
  State<CustomExerciseScreen> createState() => _CustomExerciseScreenState();
}

class _CustomExerciseScreenState extends State<CustomExerciseScreen> {
  static List<dynamic>? _cachedCatalogJson;

  final TextEditingController _nameController = TextEditingController();
  
  String _selectedExerciseType = 'Weights'; 
  String _selectedTrackingType = 'Weight based'; 
  
  /// In the order they were picked: the first is the main muscle.
  final Set<String> _selectedMuscles = {};
  bool _showAdvancedOptions = false;
  bool _isSaving = false;

  bool get _isEditing => widget.exercise != null;

  /// How the exercise being edited is logged now.
  LogSetCardVariant get _currentType => variantFor(
        trackingType: widget.exercise!.trackingType,
        exerciseType: widget.exercise!.exerciseType,
        category: widget.exercise!.category,
      );

  LogSetCardVariant get _selectedType =>
      variantFor(trackingType: _selectedTrackingType, exerciseType: _selectedExerciseType);

  bool get _typeChanged => _isEditing && _selectedType != _currentType;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.initialName;
    if (_isEditing) {
      _nameController.text = widget.exercise!.name;
      final timed = _currentType == LogSetCardVariant.timed;
      _selectedTrackingType = timed ? 'Time based' : 'Weight based';
      _selectedExerciseType = _currentType == LogSetCardVariant.weighted ? 'Weights' : 'Bodyweight';
      _showAdvancedOptions = timed;
      _loadMuscles(widget.exercise!.id);
    }
  }

  Future<void> _loadMuscles(String id) async {
    // Saving before this finished would drop the current muscles.
    _isSaving = true;
    try {
      final muscles = await DatabaseService().db.getMusclesForExercise(id);
      if (mounted) setState(() => _selectedMuscles.addAll(muscles.map((m) => m.muscle.name)));
    } catch (e) {
      debugPrint('Loading muscles failed: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
  }

  /// Why [name] can't be used, or null if it can.
  Future<String?> _nameProblem(AppDatabase db, String name) async {
    final lower = name.toLowerCase();
    final editing = widget.exercise;
    // Only the name's own case changed, or nothing did.
    if (editing != null && editing.name.toLowerCase() == lower) return null;

    _cachedCatalogJson ??= jsonDecode(
      await rootBundle.loadString('assets/exercises.json'),
    ) as List<dynamic>;
    final inCatalog = _cachedCatalogJson!.any((json) => (json['name'] as String).trim().toLowerCase() == lower);
    final sameName = await (db.select(db.exercises)..where((t) => t.name.lower().equals(lower))).get();
    if (inCatalog || sameName.any((ex) => !ex.isDeleted)) return "An exercise named '$name' already exists";
    if (sameName.any((ex) => ex.isDeleted && ex.isTracked)) {
      return editing == null
          ? "'$name' was previously deleted. Restore it from Recently Deleted instead."
          : "A deleted exercise is named '$name'. Restore or delete it in Recently Deleted first.";
    }
    // Routines and the active workout know exercises only by name, so taking
    // a name they already use would merge two exercises.
    if (editing != null &&
        (await db.isNameUsedInRoutine(name) ||
            WorkoutManager().activeExercises.any((e) => e.name.toLowerCase() == lower))) {
      return "'$name' is already used in a routine or in the active workout";
    }
    return null;
  }

  Future<bool> _confirmTypeChange() async {
    final colorScheme = Theme.of(context).colorScheme;
    final label = switch (_selectedType) {
      LogSetCardVariant.timed => "time-based",
      LogSetCardVariant.bodyweight => "bodyweight",
      LogSetCardVariant.weighted => "weights",
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colorScheme.surface,
        title: Text("Change the type to $label?", style: TextStyle(color: colorScheme.onSurface)),
        content: Text(
          "Sets you already logged stay in your history as they were. New sets use the new type, with their own "
          "records and chart.\n\nIf a routine has this exercise, its planned values are cleared.",
          style: TextStyle(color: colorScheme.onSurface),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text("Cancel", style: TextStyle(color: colorScheme.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text("Change type", style: TextStyle(color: colorScheme.primary)),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return _showMessage("Please enter an exercise name");
    if (_selectedMuscles.isEmpty) return _showMessage("Please select at least one muscle group");

    // The workout's sets are already filled in for the current type.
    if (_typeChanged && WorkoutManager().activeExercises.any((e) => e.name == widget.exercise!.name)) {
      return _showMessage("This exercise is in the active workout. Finish or discard it, then change the type.");
    }

    setState(() => _isSaving = true);
    final db = DatabaseService().db;
    try {
      final problem = await _nameProblem(db, name);
      if (problem != null) {
        if (mounted) _showMessage(problem);
        return;
      }

      if (_typeChanged) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        if (!await _confirmTypeChange() || !mounted) return;
        setState(() => _isSaving = true);
      }

      final muscles = _selectedMuscles.toList();
      final editing = widget.exercise;
      // Untouched types are kept exactly as stored.
      final keepType = editing != null && !_typeChanged;
      final exerciseType = keepType ? editing.exerciseType : _selectedExerciseType;
      final trackingType = keepType ? editing.trackingType : _selectedTrackingType;
      final category = categoryForType(
        keepType ? _currentType : _selectedType,
        trackingType: trackingType,
        exerciseType: exerciseType,
        muscles: muscles,
        current: editing?.category,
      );
      final String id;
      if (editing != null) {
        id = editing.id;
        await db.updateCustomExercise(
          id: id,
          name: name,
          category: category,
          muscles: muscles,
          newType: _typeChanged ? (exerciseType: _selectedExerciseType, trackingType: _selectedTrackingType) : null,
          previousType: _typeChanged ? _currentType.name : null,
        );
        WorkoutManager().renameExercise(editing.name, name, category: category);
      } else {
        id = 'custom_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(0xFFFFFF)}';
        await db.addExerciseWithMuscles(
          ExercisesCompanion(
            id: Value(id),
            name: Value(name),
            category: Value(category),
            lastLog: const Value(""),
            exerciseType: Value(exerciseType),
            trackingType: Value(trackingType),
          ),
          muscles,
        );
        if (WorkoutManager().isActive) WorkoutManager().trackNewlyCreatedExercise(id);
      }

      if (!mounted) return;
      if (context.canPop()) {
        context.pop(CatalogExercise(
          id: id,
          name: name,
          category: category,
          muscles: muscles,
          exerciseType: exerciseType,
          trackingType: trackingType,
        ));
      } else {
        context.go('/');
      }
    } catch (e) {
      if (mounted) _showMessage("Failed to save exercise: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(top: 24.0, bottom: 12.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: ResponsiveHelper.sp(16),
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildChoiceButton(String title, String groupValue, ValueChanged<String> onChanged, {bool enabled = true}) {
    final isSelected = title == groupValue;
    final colorScheme = Theme.of(context).colorScheme;
    
    final Color backgroundColor = !enabled 
        ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)
        : (isSelected ? colorScheme.primary : colorScheme.surface);
        
    final Color borderColor = !enabled
        ? colorScheme.outlineVariant.withValues(alpha: 0.5)
        : (isSelected ? colorScheme.primary : colorScheme.outlineVariant);
        
    final Color textColor = !enabled
        ? colorScheme.onSurface.withValues(alpha: 0.3)
        : (isSelected ? colorScheme.onPrimary : colorScheme.onSurface);

    final Widget buttonChild = Container(
      margin: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(4.0)),
      padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(14.0)),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(
          color: borderColor,
        ),
        borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
      ),
      child: Center(
        child: Text(
          title,
          style: TextStyle(
            color: textColor,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );

    return Expanded(
      child: enabled
          ? BouncingButton(
              onTap: () => onChanged(title),
              child: buttonChild,
            )
          : buttonChild,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/add_exercise');
            }
          },
        ),
        title: Text(
          _isEditing ? "Edit Custom Exercise" : "Create Custom Exercise",
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: ResponsiveHelper.sp(20),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(ResponsiveHelper.w(24)),
                ),
              ),
              child: _isSaving
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      _isEditing ? "Save changes" : "Add custom exercise",
                      style: TextStyle(
                        color: colorScheme.onPrimary,
                        fontSize: ResponsiveHelper.sp(16),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(24.0)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle(_isEditing ? "Name" : "Name of the new exercise"),
              Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
                ),
                child: TextField(
                  controller: _nameController,
                  maxLength: 50,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: ResponsiveHelper.sp(16),
                    fontWeight: FontWeight.w600,
                  ),
                  onTapOutside: (PointerDownEvent event) {
                    FocusManager.instance.primaryFocus?.unfocus();
                  },
                  decoration: InputDecoration(
                    hintText: "E.g. Bulgarian Split Squat",
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(16), vertical: ResponsiveHelper.h(16)),
                    hintStyle: TextStyle(
                      fontSize: ResponsiveHelper.sp(16),
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              
              _buildSectionTitle("Exercise Type"),
              Row(
                children: [
                  _buildChoiceButton(
                    'Bodyweight', 
                    _selectedExerciseType, 
                    (val) => setState(() => _selectedExerciseType = val),
                    enabled: _selectedTrackingType != 'Time based',
                  ),
                  _buildChoiceButton(
                    'Weights', 
                    _selectedExerciseType, 
                    (val) => setState(() => _selectedExerciseType = val),
                    enabled: _selectedTrackingType != 'Time based',
                  ),
                ],
              ),
              
              SizedBox(height: ResponsiveHelper.h(16)),
              BouncingButton(
                onTap: () {
                  setState(() {
                    _showAdvancedOptions = !_showAdvancedOptions;
                  });
                },
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(14.0), horizontal: ResponsiveHelper.w(16.0)),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    border: Border.all(color: colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.tune, color: colorScheme.primary, size: ResponsiveHelper.w(20)),
                          SizedBox(width: ResponsiveHelper.w(8)),
                          Text(
                            "Advanced Options",
                            style: TextStyle(
                              fontSize: ResponsiveHelper.sp(16),
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      Icon(
                        _showAdvancedOptions ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              if (_showAdvancedOptions) ...[
                _buildSectionTitle("Time-based?"),
                Row(
                  children: [
                    _buildChoiceButton(
                      'Yes',
                      _selectedTrackingType == 'Time based' ? 'Yes' : 'No',
                      (val) => setState(() {
                        _selectedTrackingType = 'Time based';
                        _selectedExerciseType = 'Bodyweight';
                      }),
                    ),
                    _buildChoiceButton(
                      'No',
                      _selectedTrackingType == 'Time based' ? 'Yes' : 'No',
                      (val) => setState(() {
                        _selectedTrackingType = 'Weight based';
                        _selectedExerciseType = 'Weights';
                      }),
                    ),
                  ],
                ),
              ],
              
              _buildSectionTitle("Target Muscles *"),
              Text(
                "The first muscle you pick is the main one. It counts a full set in Stats, each other muscle half a set.",
                style: TextStyle(fontSize: ResponsiveHelper.sp(13), color: colorScheme.onSurfaceVariant),
              ),
              SizedBox(height: ResponsiveHelper.h(12)),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: [
                  ...allMuscles,
                  // e.g. a category an old version stored as a muscle
                  ..._selectedMuscles.where((m) => !allMuscles.contains(m)),
                ].map((muscle) {
                  final isSelected = _selectedMuscles.contains(muscle);
                  return FilterChip(
                    label: Text(
                      muscle == _selectedMuscles.firstOrNull ? "$muscle (main)" : muscle,
                      style: TextStyle(
                        color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedMuscles.add(muscle);
                        } else {
                          _selectedMuscles.remove(muscle);
                        }
                      });
                    },
                    selectedColor: colorScheme.primary.withValues(alpha: 0.2),
                    checkmarkColor: colorScheme.primary,
                    backgroundColor: colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
                      side: BorderSide(
                        color: isSelected ? colorScheme.primary : colorScheme.outlineVariant,
                      ),
                    ),
                  );
                }).toList(),
              ),
              
              // Spacing so content doesn't get hidden behind the floating button when scrolling to the very bottom
              SizedBox(height: ResponsiveHelper.h(64)),
            ],
          ),
        ),
      ),
    );
  }
}
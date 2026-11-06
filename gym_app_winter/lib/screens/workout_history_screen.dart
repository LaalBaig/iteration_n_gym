import 'package:flutter/material.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:figma_squircle/figma_squircle.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/workout_history_card.dart';

/// Asks, deletes [workout] and its sets, and offers Undo in a snackbar.
/// Returns whether it was deleted.
Future<bool> confirmAndDeleteWorkout(BuildContext context, Workout workout) async {
  final db = DatabaseService().db;
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  // Show confirmation dialog
  final bool? confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: SmoothRectangleBorder(
          borderRadius: SmoothBorderRadius(
            cornerRadius: 16,
            cornerSmoothing: 1,
          ),
        ),
        title: Text(
          "Delete Workout",
          style: TextStyle(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          "Are you sure you want to delete this workout session?",
          style: TextStyle(color: colorScheme.onSurface),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              "Cancel",
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              "Delete",
              style: TextStyle(color: colorScheme.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      );
    },
  );

  if (confirm != true) return false;

  // Fetch logs before deleting (for potential undo restoration)
  final logs = await db.getLogsForWorkout(workout.id);

  // Perform deletion
  await db.deleteWorkout(workout.id);

  if (!context.mounted) return true;

  // Show floating SnackBar with Undo action
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        "Workout session deleted",
        style: TextStyle(
          color: colorScheme.onInverseSurface,
          fontWeight: FontWeight.w500,
        ),
      ),
      behavior: SnackBarBehavior.floating,
      backgroundColor: colorScheme.inverseSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
      ),
      margin: EdgeInsets.fromLTRB(24, 0, 24, 24),
      duration: const Duration(seconds: 3),
      action: SnackBarAction(
        label: "Undo",
        textColor: colorScheme.inversePrimary,
        onPressed: () async {
          await db.restoreWorkout(workout, logs);
          messenger.hideCurrentSnackBar();
        },
      ),
    ),
  );

  // Safeguard: explicitly hide the SnackBar after 3 seconds
  Future.delayed(const Duration(seconds: 3), () {
    messenger.hideCurrentSnackBar();
  });
  return true;
}

class WorkoutHistoryScreen extends StatefulWidget {
  const WorkoutHistoryScreen({super.key});

  @override
  State<WorkoutHistoryScreen> createState() => _WorkoutHistoryScreenState();
}

class _WorkoutHistoryScreenState extends State<WorkoutHistoryScreen> {
  final _searchController = TextEditingController();
  late final Stream<List<WorkoutWithLogs>> _stream = DatabaseService().db.watchWorkoutsWithLogs();
  String _query = '';
  HistoryPeriod _period = HistoryPeriod.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
              context.go('/');
            }
          },
        ),
        title: Text(
          "Workout History",
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: ResponsiveHelper.sp(20),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: StreamBuilder<List<WorkoutWithLogs>>(
          stream: _stream,
          builder: (context, snapshot) {
            final all = snapshot.data ?? [];

            if (snapshot.connectionState == ConnectionState.waiting && all.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (all.isEmpty) {
              return _buildEmpty(
                icon: Icons.history,
                title: "No Workouts Completed",
                subtitle: "Workouts you finish will be listed here",
              );
            }

            final filtered = filterHistory(all, query: _query, period: _period);
            return Column(
              children: [
                _buildSearchField(colorScheme),
                _buildPeriodChips(colorScheme),
                Expanded(
                  child: filtered.isEmpty
                      ? _buildEmpty(
                          icon: Icons.search_off,
                          title: "No matching workouts",
                          subtitle: "Try another exercise name or period",
                        )
                      : _buildList(filtered, colorScheme),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchField(ColorScheme colorScheme) {
    return Padding(
      padding: EdgeInsets.fromLTRB(ResponsiveHelper.w(24), ResponsiveHelper.h(4), ResponsiveHelper.w(24), 0),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _query = v),
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: ResponsiveHelper.sp(16), color: colorScheme.onSurface),
        decoration: InputDecoration(
          hintText: "Search exercises or notes",
          hintStyle: TextStyle(fontSize: ResponsiveHelper.sp(16), color: colorScheme.onSurfaceVariant),
          prefixIcon: Icon(Icons.search, color: colorScheme.onSurfaceVariant),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                ),
          filled: true,
          fillColor: colorScheme.surfaceContainerHighest,
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodChips(ColorScheme colorScheme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(ResponsiveHelper.w(24), ResponsiveHelper.h(12), ResponsiveHelper.w(24), ResponsiveHelper.h(4)),
      child: Row(
        children: [
          for (final period in HistoryPeriod.values)
            Padding(
              padding: EdgeInsets.only(right: ResponsiveHelper.w(8)),
              child: ChoiceChip(
                label: Text(period.label),
                selected: _period == period,
                showCheckmark: false,
                onSelected: (_) => setState(() => _period = period),
                labelStyle: TextStyle(
                  fontSize: ResponsiveHelper.sp(14),
                  fontWeight: FontWeight.w600,
                  color: _period == period ? colorScheme.onPrimary : colorScheme.onSurface,
                ),
                selectedColor: colorScheme.primary,
                backgroundColor: colorScheme.surfaceContainerHighest,
                side: BorderSide.none,
                shape: const StadiumBorder(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildList(List<WorkoutWithLogs> items, ColorScheme colorScheme) {
    // Month headers between groups; items are already newest-first.
    final rows = <Object>[];
    String? lastMonth;
    for (final item in items) {
      final month = DateFormat('MMMM yyyy').format(item.workout.startTime);
      if (month != lastMonth) {
        rows.add(month);
        lastMonth = month;
      }
      rows.add(item);
    }

    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: rows.length,
      padding: EdgeInsets.fromLTRB(ResponsiveHelper.w(24), 0, ResponsiveHelper.w(24), ResponsiveHelper.h(24)),
      itemBuilder: (context, index) {
        final row = rows[index];
        if (row is String) {
          return Padding(
            padding: EdgeInsets.only(top: ResponsiveHelper.h(16), bottom: ResponsiveHelper.h(8)),
            child: Text(
              row,
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(14),
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }
        final item = row as WorkoutWithLogs;
        return Padding(
          padding: EdgeInsets.only(bottom: ResponsiveHelper.h(12)),
          child: WorkoutHistoryCard(
            item: item,
            onDelete: () => confirmAndDeleteWorkout(context, item.workout),
          ),
        );
      },
    );
  }

  Widget _buildEmpty({required IconData icon, required String title, required String subtitle}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: colorScheme.onSurfaceVariant, size: ResponsiveHelper.w(40)),
          ),
          SizedBox(height: ResponsiveHelper.h(16)),
          Text(
            title,
            style: TextStyle(
              fontSize: ResponsiveHelper.sp(18),
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          SizedBox(height: ResponsiveHelper.h(8)),
          Text(
            subtitle,
            style: TextStyle(fontSize: ResponsiveHelper.sp(14), color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}


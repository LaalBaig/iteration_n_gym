import 'package:flutter/material.dart';
import 'package:gym_app_winter/screens/exercises_tab_landing.dart';
import 'package:gym_app_winter/screens/stats_tab.dart';
import 'package:gym_app_winter/screens/workout_tab.dart';
import 'package:gym_app_winter/screens/profile_tab.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/widgets/bottom_navigation_bar.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  static final ValueNotifier<int> activeTabNotifier = ValueNotifier<int>(0);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _tabs = [
    WorkoutsTab(),
    ExercisesTab(),
    StatsTab(),
    ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = MainScreen.activeTabNotifier.value;
    MainScreen.activeTabNotifier.addListener(_onActiveTabChanged);
  }

  @override
  void dispose() {
    MainScreen.activeTabNotifier.removeListener(_onActiveTabChanged);
    super.dispose();
  }

  void _onActiveTabChanged() {
    final newIndex = MainScreen.activeTabNotifier.value;
    if (newIndex != _selectedIndex) {
      _onTabSelected(newIndex);
    }
  }

  void _onTabSelected(int index) {
    setState(() => _selectedIndex = index);
    MainScreen.activeTabNotifier.value = index;
  }

  @override
  Widget build(BuildContext context) {
    final bool isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: context.palette.page,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            IndexedStack(
              index: _selectedIndex,
              sizing: StackFit.expand,
              children: _tabs,
            ),
            // The Workout and Stats tabs have their own, behind the start
            // button. The Exercises tab still has a fixed button there.
            if (_selectedIndex > 2 && !isKeyboardOpen)
              Positioned(
                left: 0,
                right: 0,
                bottom: CustomBottomNavigationBar.heightOf(context),
                child: const BottomFade(),
              ),
          ],
        ),
      ),
      bottomNavigationBar: isKeyboardOpen
          ? null
          : CustomBottomNavigationBar(
              currentIndex: _selectedIndex,
              onTabSelected: _onTabSelected,
            ),
    );
  }
}

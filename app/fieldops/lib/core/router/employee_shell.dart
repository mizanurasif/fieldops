import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The frame around every employee tab: the bottom nav bar, with the current
/// tab's page above it.
class EmployeeShell extends StatelessWidget {
  // go_router creates this object. It knows which tab is open and how to
  // switch tabs.
  final StatefulNavigationShell navigationShell;
  const new({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell, // the page of the tab that is open
      bottomNavigationBar: BottomNavigationBar(
        // 4+ items switch to "shifting" mode (white icons, invisible on a light
        // background). fixed keeps every label visible.
        type: BottomNavigationBarType.fixed,
        currentIndex: navigationShell.currentIndex,
        // Tapping the tab you're already on jumps back to its first page.
        onTap: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Tasks',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.report_problem_outlined),
            activeIcon: Icon(Icons.report_problem),
            label: 'Issues',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

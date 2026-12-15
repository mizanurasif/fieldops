import 'package:material_ui/material_ui.dart';

class EmployeeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  const new({required this.title, super.key});

  // Scaffold reads this to reserve space for the bar; kToolbarHeight is the
  // standard Material app bar height (56).
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppBar(
      title: Text("$title"),
      actions: [
        IconButton(
          onPressed: () => {},
          icon: Icon(Icons.notifications_outlined),
        ),
      ],
    );
  }
}

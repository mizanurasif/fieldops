import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ManagerAppBar extends StatelessWidget implements PreferredSizeWidget {
  const new({super.key});

  // Scaffold reads this to reserve space for the bar; kToolbarHeight is the
  // standard Material app bar height (56).
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppBar(
      title: Text("Deshboard"),

      actions: [
        TextButton(
          onPressed: () {},
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: colors.error),
              Text("5 open"),
            ],
          ),
        ),
        IconButton(onPressed: () => {context.push('/manager/tasks/new')}, icon: Icon(Icons.add)),
        IconButton(
          onPressed: () => {},
          icon: Icon(Icons.notifications_outlined),
        ),
      ],
    );
  }
}

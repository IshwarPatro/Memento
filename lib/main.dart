import 'package:flutter/material.dart';

import 'data/repositories/memento_repository.dart';
import 'ui/core/theme.dart';
import 'ui/features/dashboard/dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = MementoRepository();
  await repository.initialize();
  runApp(MementoApp(repository: repository));
}

class MementoApp extends StatelessWidget {
  const MementoApp({super.key, required this.repository});

  final MementoRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Memento — Field Journal & AI Research Workspace',
      debugShowCheckedModeBanner: false,
      theme: MementoTheme.light(),
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(mq.textScaler.scale(1.0) * 1.33),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: DashboardScreen(repository: repository),
    );
  }
}

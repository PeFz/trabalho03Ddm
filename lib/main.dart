import 'package:flutter/material.dart';
import 'screens/home_shell.dart';
import 'services/app_controller.dart';
import 'theme/udesc_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.inicializar();
  runApp(AchadosPerdidosUdescApp(controller: controller));
}

class AchadosPerdidosUdescApp extends StatelessWidget {
  final AppController controller;

  const AchadosPerdidosUdescApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UDESC • Achados e Perdidos',
      debugShowCheckedModeBanner: false,
      theme: UdescTheme.lightTheme,
      home: HomeShell(controller: controller),
    );
  }
}

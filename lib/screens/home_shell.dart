import 'package:flutter/material.dart';
import '../services/app_controller.dart';
import '../theme/udesc_theme.dart';
import 'ajustes_screen.dart';
import 'cadastrar_item_screen.dart';
import 'catalogo_screen.dart';
import 'login_screen.dart';
import 'ocorrencias_screen.dart';

class HomeShell extends StatelessWidget {
  final AppController controller;

  const HomeShell({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        // Se não estiver autenticado, abre diretamente na Tela de Login dedicada
        // (Aluno: Peracio Zacchi vs Administrador: Triagem UDESC)
        if (!controller.isAutenticado) {
          return LoginScreen(controller: controller);
        }

        final aba = controller.abaAtual;
        final ativasCount = controller.ocorrenciasEmAndamento.length;
        final pendentesCount = controller.ocorrenciasPendentesTriagem.length;

        return Scaffold(
          backgroundColor: UdescColors.scaffoldBg,
          body: SafeArea(
            child: IndexedStack(
              index: aba,
              children: [
                CatalogoScreen(controller: controller),
                CadastrarItemScreen(
                  controller: controller,
                  onPublicadoSucesso: () => controller.selecionarAba(0),
                ),
                OcorrenciasScreen(controller: controller),
                AjustesScreen(controller: controller),
              ],
            ),
          ),
          floatingActionButton: aba == 0
              ? FloatingActionButton.extended(
                  onPressed: () => controller.selecionarAba(1),
                  backgroundColor: UdescColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 22),
                  label: const Text(
                    'Cadastrar',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                )
              : null,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(
                top: BorderSide(color: Color(0xFFE8EEF5), width: 1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: aba,
              onTap: controller.selecionarAba,
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.white,
              elevation: 0,
              selectedItemColor: UdescColors.primaryBlue,
              unselectedItemColor: UdescColors.textMuted,
              selectedLabelStyle: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.inventory_2_outlined),
                  activeIcon: Icon(Icons.inventory_2_rounded),
                  label: 'Catálogo',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.add_circle_outline_rounded),
                  activeIcon: Icon(Icons.add_circle_rounded),
                  label: 'Cadastrar',
                ),
                BottomNavigationBarItem(
                  icon: Badge(
                    isLabelVisible: ativasCount > 0,
                    label: Text('$ativasCount'),
                    backgroundColor: UdescColors.primaryBlue,
                    child: const Icon(Icons.assignment_late_outlined),
                  ),
                  activeIcon: Badge(
                    isLabelVisible: ativasCount > 0,
                    label: Text('$ativasCount'),
                    backgroundColor: UdescColors.primaryBlue,
                    child: const Icon(Icons.assignment_late_rounded),
                  ),
                  label: 'Ocorrências',
                ),
                BottomNavigationBarItem(
                  icon: Badge(
                    isLabelVisible: pendentesCount > 0,
                    label: Text('$pendentesCount'),
                    backgroundColor: UdescColors.amberDot,
                    child: const Icon(Icons.tune_rounded),
                  ),
                  activeIcon: Badge(
                    isLabelVisible: pendentesCount > 0,
                    label: Text('$pendentesCount'),
                    backgroundColor: UdescColors.amberDot,
                    child: const Icon(Icons.tune_rounded),
                  ),
                  label: 'Perfil / Triagem',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

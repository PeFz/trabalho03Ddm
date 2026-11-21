import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:achados_perdidos_udesc/main.dart';
import 'package:achados_perdidos_udesc/services/app_controller.dart';

void main() {
  testWidgets(
      'Renderiza a Tela de Login (Aluno Peracio Zacchi vs Admin) e as telas online',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1400));

    // 1. Verifica a Tela Inicial de Login dedicada (Peracio Zacchi vs Admin)
    final loginController = AppController(iniciarAutenticadoParaTeste: false);
    await tester.pumpWidget(
      AchadosPerdidosUdescApp(controller: loginController),
    );
    await tester.pumpAndSettle();

    expect(find.text('Peracio Zacchi'), findsOneWidget);
    expect(
      find.text('Entrar como Aluno (Peracio Zacchi)'),
      findsOneWidget,
    );
    expect(
      find.text('Entrar como Administrador (Triagem)'),
      findsOneWidget,
    );

    // 2. Verifica as telas após autenticado
    final authController = AppController(iniciarAutenticadoParaTeste: true);
    await tester.pumpWidget(
      AchadosPerdidosUdescApp(controller: authController),
    );
    await tester.pumpAndSettle();

    expect(find.text('Explorar Pertences'), findsOneWidget);

    // 3. Navega para Tela de Cadastro Online (sem rascunho offline)
    authController.selecionarAba(1);
    await tester.pumpAndSettle();
    expect(find.text('Cadastrar Pertence'), findsOneWidget);
    expect(find.text('Publicar Pertence na API'), findsOneWidget);

    // 4. Navega para Tela de Ocorrências
    authController.selecionarAba(2);
    await tester.pumpAndSettle();
    expect(find.text('Minhas Ocorrências'), findsOneWidget);

    // 5. Navega para Tela de Perfil & Triagem (Peracio Zacchi / Admin)
    authController.selecionarAba(3);
    await tester.pumpAndSettle();
    expect(find.text('Conexão com Backend & API'), findsOneWidget);
    expect(find.text('Aprovações Pendentes'), findsOneWidget);
  });
}

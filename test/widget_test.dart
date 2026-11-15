import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:achados_perdidos_udesc/main.dart';
import 'package:achados_perdidos_udesc/services/app_controller.dart';

void main() {
  testWidgets('Renderiza as telas do Sistema de Achados e Perdidos UDESC',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1400));
    final controller = AppController();
    await tester.pumpWidget(AchadosPerdidosUdescApp(controller: controller));
    await tester.pumpAndSettle();

    // 1. Verifica Tela 1: Catálogo de Pertences
    expect(find.text('Explorar Pertences'), findsOneWidget);
    expect(
      find.text('Calculadora Científica Casio fx-82MS'),
      findsOneWidget,
    );

    // 2. Navega para Tela 2: Cadastrar Pertence
    controller.selecionarAba(1);
    await tester.pumpAndSettle();
    expect(find.text('Cadastrar Pertence'), findsOneWidget);
    expect(find.text('Salvar rascunho offline'), findsOneWidget);

    // 3. Navega para Tela 4: Minhas Ocorrências
    controller.selecionarAba(2);
    await tester.pumpAndSettle();
    expect(find.text('Minhas Ocorrências'), findsOneWidget);
    expect(find.text('Ver Código de Retirada (Voucher)'), findsOneWidget);

    // 4. Navega para Tela 5: Ajustes / Cache / Triagem
    controller.selecionarAba(3);
    await tester.pumpAndSettle();
    expect(find.text('Sincronização & Offline'), findsOneWidget);
    expect(find.text('Aprovações Pendentes'), findsOneWidget);
  });
}

import 'package:agendafacil/core/routes.dart';
import 'package:agendafacil/main.dart';
import 'package:agendafacil/state/app_state.dart';
import 'package:agendafacil/views/placeholders/checkout_view.dart';
import 'package:agendafacil/views/placeholders/professional_detail_view.dart';
import 'package:agendafacil/views/placeholders/slot_selector_view.dart';
import 'package:agendafacil/widgets/agenda_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Catálogo combina busca e filtros e percorre Detalhes -> Horário -> Checkout',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState();
    addTearDown(state.dispose);

    await tester.pumpWidget(
      AgendaFacilApp(
        appState: state,
        initialRoute: AppRoutes.catalogServices,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Explorar serviços'), findsOneWidget);
    expect(find.byType(AgendaBottomNav), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Lucas');
    await tester.pumpAndSettle();
    expect(find.text('Corte Degradê Navalhado'), findsOneWidget);
    expect(find.text('Combo Corte + Barba'), findsNothing);

    await tester.tap(find.text('Preço'));
    await tester.pumpAndSettle();
    expect(find.text('Filtrar serviços'), findsOneWidget);
    await tester.tap(find.text('Qualquer preço'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Até R\$ 40,00').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();

    expect(find.text('Corte Degradê Navalhado'), findsNothing);
    final beard = find.text('Barba Terapia com Toalha Quente');
    expect(beard, findsOneWidget);
    await tester.tap(beard);
    await tester.pumpAndSettle();

    expect(state.selectedService?.id, 'srv-02');
    expect(find.byType(ProfessionalDetailView), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Profissional'), findsOneWidget);
    expect(find.text('Dev 3'), findsNothing);

    await tester.tap(find.text('Ver todos os horários').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(SlotSelectorView), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Escolher horário'), findsOneWidget);

    final slot = find.text('16:00');
    await tester.ensureVisible(slot);
    await tester.tap(slot);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continuar com 16:00'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckoutView), findsOneWidget);
    expect(find.text('Revisar reserva'), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(state.selectedSlot, isNull);
    expect(find.byType(SlotSelectorView), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfessionalDetailView), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Explorar serviços'), findsOneWidget);
    expect(beard, findsOneWidget);
  });
}

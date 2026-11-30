import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agendafacil/core/routes.dart';
import 'package:agendafacil/core/theme.dart';
import 'package:agendafacil/main.dart';
import 'package:agendafacil/models/appointment_model.dart';
import 'package:agendafacil/state/app_state.dart';
import 'package:agendafacil/widgets/primary_cta_button.dart';
import 'package:agendafacil/widgets/slot_filter_chip.dart';

void main() {
  testWidgets('Fluxo inicial: Splash -> Login -> Visitante -> Home',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const AgendaFacilApp());
    await tester.pumpAndSettle();

    expect(find.text('AgendaFácil'), findsOneWidget);
    expect(find.text('Começar'), findsOneWidget);
    expect(find.textContaining('Tema 11'), findsNothing);

    final startButtonSize = tester.getSize(find.byType(PrimaryCtaButton));
    expect(
      startButtonSize.height,
      greaterThanOrEqualTo(AppDimensions.primaryButtonHeight),
    );

    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Voltar para boas-vindas'), findsOneWidget);
    expect(find.text('Entrar como Visitante'), findsOneWidget);
    expect(find.text('Sou Cliente'), findsOneWidget);
    expect(find.text('Sou Prestador'), findsOneWidget);

    final guestButtonSize = tester.getSize(
      find.widgetWithText(PrimaryCtaButton, 'Entrar como Visitante'),
    );
    expect(
      guestButtonSize.height,
      greaterThanOrEqualTo(AppDimensions.primaryButtonHeight),
    );

    await tester.tap(find.text('Entrar como Visitante'));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Visitante'), findsOneWidget);
    expect(find.text('Próximo agendamento'), findsOneWidget);
    expect(find.text('Reagendar em 1 toque'), findsOneWidget);
    expect(find.text('Ver minhas reservas'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Reservas'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.textContaining('Dev '), findsNothing);
    expect(find.textContaining('Tela '), findsNothing);

    final firstChipSize = tester.getSize(find.byType(AgendaFilterChip).first);
    expect(
      firstChipSize.width,
      greaterThanOrEqualTo(AppDimensions.minTouchTarget),
    );
    expect(
      firstChipSize.height,
      greaterThanOrEqualTo(AppDimensions.minTouchTarget),
    );
  });

  testWidgets('Botão voltar no Login retorna para a Splash (Heurística 3)',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const AgendaFacilApp(initialRoute: AppRoutes.login),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Voltar para boas-vindas'));
    await tester.pumpAndSettle();

    expect(find.text('AgendaFácil'), findsOneWidget);
    expect(find.text('Começar'), findsOneWidget);
  });

  test(
      'AppState: slots por data, trava e expiração, confirmarAgendamento, '
      'alterarStatusAgendamento, reagendarEmUmToque, políticas e avaliação', () {
    final state = AppState();
    addTearDown(state.dispose);
    final initialCount = state.appointments.length;

    // 1. alternarPerfil
    expect(state.activeProfile, UserProfile.cliente);
    state.alternarPerfil();
    expect(state.activeProfile, UserProfile.prestador);
    state.alternarPerfil(UserProfile.cliente);
    expect(state.activeProfile, UserProfile.cliente);

    // 2. selecionarHorario (Two-Phase Locking e bloqueio de ocupado/passado hoje)
    state.selecionarHorario('16:00');
    expect(state.selectedSlot, '16:00');
    expect(
      state.selectedSlotModel?.status,
      SlotStatus.emReservaTemporaria,
    );
    expect(state.tempoRestanteReserva, isNotNull);

    state.selecionarHorario('14:00');
    expect(state.selectedSlot, '16:00');
    expect(
      state.timeSlots.firstWhere((s) => s.hora == '14:00').status,
      SlotStatus.ocupado,
    );

    state.selecionarHorario('09:00');
    expect(state.selectedSlot, '16:00');
    expect(
      state.timeSlots.firstWhere((s) => s.hora == '09:00').status,
      SlotStatus.passado,
    );

    // 3. Expiração da trava temporária (estado 08B)
    state.expirarReservaTemporaria();
    expect(state.reservaExpirada, isTrue);
    expect(state.expiredSlotHora, '16:00');
    expect(state.selectedSlot, isNull);
    expect(
      state.timeSlots.firstWhere((s) => s.hora == '16:00').status,
      SlotStatus.disponivel,
    );

    state.liberarReservaTemporaria();
    expect(state.reservaExpirada, isFalse);
    expect(state.confirmarAgendamento(), isNull);

    // 4. Slots por data (amanhã tem 09:00 disponível)
    final today = state.selectedDate;
    final tomorrow = today.add(const Duration(days: 1));
    state.selecionarData(tomorrow);
    expect(
      state.timeSlots.firstWhere((s) => s.hora == '09:00').status,
      SlotStatus.disponivel,
    );
    state.selecionarData(today);

    // 5. confirmarAgendamento com método de pagamento persistido
    state.selecionarHorario('16:00');
    state.selecionarMetodoPagamento('Cartão no local');
    final created = state.confirmarAgendamento();
    expect(created, isNotNull);
    expect(created!.hora, '16:00');
    expect(created.metodoPagamento, 'Cartão no local');
    expect(created.status, AppointmentStatus.confirmado);
    expect(state.appointments.length, initialCount + 1);
    expect(state.selectedSlot, isNull);
    expect(
      state.timeSlots.firstWhere((s) => s.hora == '16:00').status,
      SlotStatus.ocupado,
    );

    // 6. alterarStatusAgendamento libera slot na data exata mesmo se outra data estiver selecionada
    state.selecionarData(tomorrow);
    state.alterarStatusAgendamento(created.id, AppointmentStatus.cancelado);
    expect(
      state.appointments.firstWhere((a) => a.id == created.id).status,
      AppointmentStatus.cancelado,
    );
    state.selecionarData(today);
    expect(
      state.timeSlots.firstWhere((s) => s.hora == '16:00').status,
      SlotStatus.disponivel,
    );

    // 7. reagendarEmUmToque
    final pastAppointment = state.appointments.firstWhere(
      (a) => a.servicoNome == 'Limpeza de Pele Profunda',
    );
    final rebookOk = state.reagendarEmUmToque(pastAppointment);
    expect(rebookOk, isTrue);
    expect(state.selectedService?.nome, 'Limpeza de Pele Profunda');
    expect(state.selectedSlot, isNotNull);

    // 8. Regras do prestador (incluindo dias de funcionamento) e avaliação
    state.atualizarRegrasPrestador(
      janelaHoras: 4,
      toleranciaMinutos: 10,
      diasFuncionamento: {'Seg', 'Qua', 'Sex'},
    );
    expect(state.janelaCancelamentoHoras, 4);
    expect(state.toleranciaAtrasoMinutos, 10);
    expect(state.diasFuncionamento, equals({'Seg', 'Qua', 'Sex'}));

    state.registrarAvaliacao(pastAppointment.id, 5, 'Excelente atendimento');
    final reviewed = state.appointments.firstWhere(
      (a) => a.id == pastAppointment.id,
    );
    expect(reviewed.avaliacaoEstrelas, 5);
    expect(reviewed.comentarioAvaliacao, 'Excelente atendimento');
  });

  testWidgets(
      'Tela 7 (SlotSelectorView) previne avanço sem horário, respeita 48x48 dp e avança ao Checkout',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = AppState()..liberarReservaTemporaria();
    addTearDown(state.dispose);

    await tester.pumpWidget(
      AgendaFacilApp(
        appState: state,
        initialRoute: AppRoutes.slotSelector,
      ),
    );
    await tester.pumpAndSettle();

    final slotChipSize = tester.getSize(find.byType(TimeSlotChip).first);
    expect(
      slotChipSize.width,
      greaterThanOrEqualTo(AppDimensions.minTouchTarget),
    );
    expect(
      slotChipSize.height,
      greaterThanOrEqualTo(AppDimensions.minTouchTarget),
    );

    final proceedFinder = find.widgetWithText(
      FilledButton,
      'Escolha um horário',
    );
    expect(proceedFinder, findsOneWidget);
    expect(tester.widget<FilledButton>(proceedFinder).onPressed, isNull);

    // Tocar em slot ocupado ('14:00') não deve habilitar avanço.
    await tester.ensureVisible(find.text('14:00'));
    await tester.tap(find.text('14:00'));
    await tester.pumpAndSettle();
    expect(state.selectedSlot, isNull);

    // Tocar em slot livre ('16:00') ativa trava e habilita avanço ao Checkout.
    await tester.ensureVisible(find.text('16:00'));
    await tester.tap(find.text('16:00'));
    await tester.pumpAndSettle();

    expect(state.selectedSlot, '16:00');
    final activeProceed = find.widgetWithText(
      FilledButton,
      'Continuar com 16:00',
    );
    expect(activeProceed, findsOneWidget);
    expect(tester.widget<FilledButton>(activeProceed).onPressed, isNotNull);

    await tester.tap(activeProceed);
    await tester.pumpAndSettle();

    expect(find.text('Revisar reserva'), findsOneWidget);
    expect(find.text('Confirmar agendamento'), findsOneWidget);
  });

  testWidgets('Checkout exibe estado 08B (Horário liberado) quando a trava expira',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = AppState()..selecionarHorario('16:00');
    addTearDown(state.dispose);

    await tester.pumpWidget(
      AgendaFacilApp(
        appState: state,
        initialRoute: AppRoutes.checkout,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Revisar reserva'), findsOneWidget);

    state.expirarReservaTemporaria();
    await tester.pumpAndSettle();

    expect(find.text('Horário liberado'), findsOneWidget);
    expect(find.text('O prazo de cinco minutos terminou'), findsOneWidget);
    expect(find.text('Escolher horário novamente'), findsOneWidget);
  });

  testWidgets(
      'Login com credenciais de teste autentica Cliente/Prestador e oculta rótulos de Tela/Dev',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = AppState()..definirModoVisualizacaoTeste(true);
    addTearDown(state.dispose);

    await tester.pumpWidget(
      AgendaFacilApp(
        appState: state,
        initialRoute: AppRoutes.login,
      ),
    );
    await tester.pumpAndSettle();

    // Abre sheet de contas de demonstração e seleciona Cliente Teste.
    await tester.ensureVisible(find.text('Contas de demonstração'));
    await tester.tap(find.text('Contas de demonstração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cliente Teste'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Senha'),
      '0000',
    );
    await tester.tap(find.text('Entrar com E-mail'));
    await tester.pumpAndSettle();

    expect(
      find.text('Senha incorreta para a conta de teste. Use 123456.'),
      findsOneWidget,
    );

    // Preenche novamente com a senha correta e entra como Cliente.
    await tester.ensureVisible(find.text('Contas de demonstração'));
    await tester.tap(find.text('Contas de demonstração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cliente Teste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar com E-mail'));
    await tester.pumpAndSettle();

    expect(state.isTestPreviewMode, isFalse);
    expect(find.text('Olá, Carlos Almeida'), findsOneWidget);
    expect(find.textContaining('Tela '), findsNothing);
    expect(find.textContaining('Dev '), findsNothing);

    // Testa autenticação com credencial de Prestador Teste.
    final providerState = AppState()..definirModoVisualizacaoTeste(true);
    addTearDown(providerState.dispose);
    await tester.pumpWidget(
      AgendaFacilApp(
        key: UniqueKey(),
        appState: providerState,
        initialRoute: AppRoutes.login,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Contas de demonstração'));
    await tester.tap(find.text('Contas de demonstração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prestador Teste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar como Prestador'));
    await tester.pumpAndSettle();

    expect(providerState.isTestPreviewMode, isFalse);
    expect(providerState.activeProfile, UserProfile.prestador);
    expect(find.text('Agenda do prestador'), findsOneWidget);
    expect(find.textContaining('Tela '), findsNothing);
    expect(find.textContaining('Dev '), findsNothing);
  });

  testWidgets('Fluxo completo: Home -> Reagendar -> Checkout -> Confirmação (09/09A)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = AppState();
    addTearDown(state.dispose);
    await tester.pumpWidget(
      AgendaFacilApp(
        appState: state,
        initialRoute: AppRoutes.homeCustomer,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reagendar em 1 toque'));
    await tester.pumpAndSettle();

    expect(find.text('Revisar reserva'), findsOneWidget);
    expect(find.text('Confirmar agendamento'), findsOneWidget);

    await tester.tap(find.text('Confirmar agendamento'));
    await tester.pumpAndSettle();

    expect(find.text('Reserva confirmada'), findsOneWidget);
    expect(find.text('Agendamento confirmado'), findsOneWidget);
    expect(find.text('Salvar na Agenda do Celular'), findsOneWidget);

    await tester.tap(find.text('Salvar na Agenda do Celular'));
    await tester.pumpAndSettle();

    expect(find.text('Salvo na Agenda do Celular'), findsOneWidget);
    expect(find.text('Evento salvo no calendário'), findsOneWidget);
  });

  testWidgets(
      'Fluxo do Prestador: Dia/Semana (10A), confirmação de cancelamento (11C) e feedback (11D)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = AppState();
    addTearDown(state.dispose);
    await tester.pumpWidget(
      AgendaFacilApp(
        appState: state,
        initialRoute: AppRoutes.providerTimeline,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Agenda livre à tarde'), findsNothing);
    await tester.tap(find.text('Semana'));
    await tester.pumpAndSettle();
    expect(find.text('Limpeza de Pele Profunda'), findsOneWidget);

    await tester.tap(find.text('Dia'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Corte Degradê + Barba'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhes do atendimento'), findsOneWidget);
    await tester.tap(find.text('Cancelado'));
    await tester.pumpAndSettle();

    // Deve exigir confirmação explícita (11C) antes de cancelar.
    expect(find.text('Cancelar atendimento?'), findsOneWidget);
    await tester.tap(find.text('Confirmar cancelamento'));
    await tester.pumpAndSettle();

    expect(find.text('Agenda do prestador'), findsOneWidget);
    expect(find.text('Atendimento cancelado'), findsOneWidget);
  });

  testWidgets('Avaliação (13 -> 13A) e Políticas (14 -> 14A)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = AppState();
    addTearDown(state.dispose);
    await tester.pumpWidget(
      AgendaFacilApp(
        appState: state,
        initialRoute: AppRoutes.ratingReview,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Enviar avaliação'));
    await tester.pumpAndSettle();
    expect(find.text('Avaliação enviada'), findsOneWidget);

    await tester.pumpWidget(
      AgendaFacilApp(
        key: UniqueKey(),
        appState: state,
        initialRoute: AppRoutes.providerSettingsRules,
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dom'));
    await tester.pumpAndSettle();
    expect(state.diasFuncionamento.contains('Dom'), isTrue);

    await tester.ensureVisible(find.text('Salvar políticas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar políticas'));
    await tester.pumpAndSettle();
    expect(find.text('Políticas atualizadas'), findsOneWidget);
  });

  testWidgets(
      'Modo visualização de teste exibe apenas Tela X sem indicação de Dev',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = AppState()..definirModoVisualizacaoTeste(true);
    addTearDown(state.dispose);
    await tester.pumpWidget(
      AgendaFacilApp(
        appState: state,
        initialRoute: AppRoutes.checkout,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tela 8 • Revisar reserva'), findsOneWidget);
    expect(find.text('Tela 8'), findsOneWidget);
    expect(find.textContaining('Dev '), findsNothing);
  });

  testWidgets('Todas as 14 rotas e aliases funcionam sem overflow em tela compacta',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    expect(AppRouter.catalog.length, 14);
    expect(AppRouter.routes.containsKey(AppRoutes.catalog), isTrue);
    expect(AppRouter.routes.containsKey(AppRoutes.serviceDetail), isTrue);
    expect(AppRouter.routes.containsKey(AppRoutes.bookingSuccess), isTrue);
    expect(AppRouter.routes.containsKey(AppRoutes.customerAppointments), isTrue);
    expect(AppRouter.routes.containsKey(AppRoutes.customerProfile), isTrue);
    expect(
      AppRouter.routes.containsKey(AppRoutes.providerAppointmentDetail),
      isTrue,
    );
    expect(AppRouter.routes.containsKey(AppRoutes.providerServices), isTrue);
    expect(AppRouter.routes.containsKey(AppRoutes.providerMetrics), isTrue);
    expect(AppRouter.routes.containsKey(AppRoutes.slotExpired), isTrue);

    final allRoutesToVerify = [
      ...AppRouter.catalog.map((d) => d.routeName),
      AppRoutes.slotExpired,
    ];

    for (final routeName in allRoutesToVerify) {
      final state = AppState();
      addTearDown(state.dispose);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
          child: AgendaFacilApp(
            key: ValueKey(routeName),
            appState: state,
            initialRoute: routeName,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.takeException(),
        isNull,
        reason: 'Falha ou overflow ao renderizar $routeName',
      );
    }
  });
}

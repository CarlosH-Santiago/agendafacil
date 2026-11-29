import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agendafacil/core/routes.dart';
import 'package:agendafacil/core/theme.dart';
import 'package:agendafacil/main.dart';
import 'package:agendafacil/models/appointment_model.dart';
import 'package:agendafacil/state/app_state.dart';
import 'package:agendafacil/widgets/slot_filter_chip.dart';

void main() {
  test(
      'AppState: alternarPerfil, selecionarHorario (trava e bloqueios), '
      'liberarReservaTemporaria, confirmarAgendamento, alterarStatusAgendamento '
      'e reagendarEmUmToque', () {
    final state = AppState();
    final initialCount = state.appointments.length;

    // 1. alternarPerfil
    expect(state.activeProfile, UserProfile.cliente);
    state.alternarPerfil();
    expect(state.activeProfile, UserProfile.prestador);
    state.alternarPerfil(UserProfile.cliente);
    expect(state.activeProfile, UserProfile.cliente);

    // 2. selecionarHorario (Two-Phase Locking e bloqueio de ocupado/passado)
    state.selecionarHorario('16:00');
    expect(state.selectedSlot, '16:00');
    expect(
      state.selectedSlotModel?.status,
      SlotStatus.emReservaTemporaria,
    );
    expect(
      state.timeSlots.firstWhere((s) => s.hora == '15:00').status,
      SlotStatus.disponivel,
    );

    // Tentar selecionar horário ocupado ('14:00') ou passado ('09:00') não altera seleção.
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

    // 3. liberarReservaTemporaria
    state.liberarReservaTemporaria();
    expect(state.selectedSlot, isNull);
    expect(state.selectedSlotModel, isNull);
    expect(
      state.timeSlots.firstWhere((s) => s.hora == '16:00').status,
      SlotStatus.disponivel,
    );
    expect(state.confirmarAgendamento(), isNull);

    // 4. confirmarAgendamento
    state.selecionarHorario('16:00');
    final created = state.confirmarAgendamento();
    expect(created, isNotNull);
    expect(created!.hora, '16:00');
    expect(created.status, AppointmentStatus.confirmado);
    expect(state.appointments.length, initialCount + 1);
    expect(state.selectedSlot, isNull);
    expect(
      state.timeSlots.firstWhere((s) => s.hora == '16:00').status,
      SlotStatus.ocupado,
    );

    // 5. alterarStatusAgendamento (inclui liberação de vaga ao cancelar)
    state.alterarStatusAgendamento(created.id, AppointmentStatus.emAndamento);
    expect(
      state.appointments.firstWhere((a) => a.id == created.id).status,
      AppointmentStatus.emAndamento,
    );

    state.alterarStatusAgendamento(created.id, AppointmentStatus.cancelado);
    expect(
      state.appointments.firstWhere((a) => a.id == created.id).status,
      AppointmentStatus.cancelado,
    );
    expect(
      state.timeSlots.firstWhere((s) => s.hora == '16:00').status,
      SlotStatus.disponivel,
    );

    // 6. reagendarEmUmToque
    final pastAppointment = state.appointments.firstWhere(
      (a) => a.servicoNome == 'Limpeza de Pele Profunda',
    );
    final rebookOk = state.reagendarEmUmToque(pastAppointment);
    expect(rebookOk, isTrue);
    expect(state.selectedService?.nome, 'Limpeza de Pele Profunda');
    expect(state.selectedSlot, isNotNull);
    expect(
      state.selectedSlotModel?.status,
      SlotStatus.emReservaTemporaria,
    );

    // 7. Regras do prestador e avaliação
    state.atualizarRegrasPrestador(janelaHoras: 4, toleranciaMinutos: 10);
    expect(state.janelaCancelamentoHoras, 4);
    expect(state.toleranciaAtrasoMinutos, 10);

    state.registrarAvaliacao(pastAppointment.id, 5, 'Excelente atendimento');
    final reviewed = state.appointments.firstWhere(
      (a) => a.id == pastAppointment.id,
    );
    expect(reviewed.avaliacaoEstrelas, 5);
    expect(reviewed.comentarioAvaliacao, 'Excelente atendimento');
  });

  testWidgets(
      'Tela 7 (SlotSelectorView) previne avanço sem horário selecionado e '
      'respeita alvos >= 48x48 dp', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = AppState()..liberarReservaTemporaria();

    await tester.pumpWidget(
      AgendaFacilApp(
        appState: state,
        initialRoute: AppRoutes.slotSelector,
      ),
    );
    await tester.pumpAndSettle();

    final slotChipSize = tester.getSize(find.byType(TimeSlotChip).first);
    expect(
        slotChipSize.width, greaterThanOrEqualTo(AppDimensions.minTouchTarget));
    expect(
      slotChipSize.height,
      greaterThanOrEqualTo(AppDimensions.minTouchTarget),
    );

    final proceedFinder = find.widgetWithText(
      FilledButton,
      'Concluir seleção',
    );
    expect(proceedFinder, findsOneWidget);
    expect(tester.widget<FilledButton>(proceedFinder).onPressed, isNull);

    // Tocar em slot ocupado ('14:00') não deve habilitar avanço.
    await tester.ensureVisible(find.text('14:00'));
    await tester.tap(find.text('14:00'));
    await tester.pumpAndSettle();
    expect(state.selectedSlot, isNull);
    expect(tester.widget<FilledButton>(proceedFinder).onPressed, isNull);

    // Tocar em slot livre ('16:00') ativa trava de 5 min e habilita avanço.
    await tester.ensureVisible(find.text('16:00'));
    await tester.tap(find.text('16:00'));
    await tester.pumpAndSettle();

    expect(state.selectedSlot, '16:00');
    expect(find.text('Horário selecionado'), findsOneWidget);
    expect(tester.widget<FilledButton>(proceedFinder).onPressed, isNotNull);
  });

  testWidgets(
      'Somente as telas 05, 06 e 07 estão disponíveis em tamanho compacto',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    expect(
        AppRouter.routes.keys,
        unorderedEquals([
          AppRoutes.catalogServices,
          AppRoutes.professionalDetail,
          AppRoutes.slotSelector,
        ]));
    expect(AppRouter.catalog.map((route) => route.screenNumber), [5, 6, 7]);

    for (final route in AppRouter.routes.keys) {
      await tester.pumpWidget(AgendaFacilApp(
        key: ValueKey(route),
        initialRoute: route,
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Erro ao abrir $route');
    }
  });
}

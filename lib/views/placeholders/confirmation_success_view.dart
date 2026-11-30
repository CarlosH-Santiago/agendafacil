import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/primary_cta_button.dart';
import '../../widgets/service_item_card.dart';
import 'placeholder_screen_scaffold.dart';

/// Tela 9 — Confirmação da Reserva e Sincronização com Agenda do Celular (09A).
///
/// Exibe feedback imediato com ícone animado de sucesso, comprovante do
/// agendamento e ações ancoradas na Zona do Polegar sem seta de voltar.
class ConfirmationSuccessView extends StatefulWidget {
  /// Cria a tela [ConfirmationSuccessView].
  const ConfirmationSuccessView({super.key});

  @override
  State<ConfirmationSuccessView> createState() =>
      _ConfirmationSuccessViewState();
}

class _ConfirmationSuccessViewState extends State<ConfirmationSuccessView> {
  bool _savedToDeviceCalendar = false;

  void _saveToCalendar() {
    HapticFeedback.mediumImpact();
    setState(() {
      _savedToDeviceCalendar = true;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Reserva salva na agenda do celular com lembrete!'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final booking = appState.ultimoAgendamentoConfirmado ??
        appState.proximoAgendamento ??
        (appState.appointments.isNotEmpty ? appState.appointments.first : null);
    final textTheme = Theme.of(context).textTheme;

    return PlaceholderScreenScaffold(
      screenNumber: 9,
      title: 'Reserva confirmada',
      description:
          'Feedback visual imediato da reserva efetivada com opção dedicada para salvar o compromisso na agenda do dispositivo móvel.',
      primaryActionLabel: 'Ver minhas reservas',
      primaryRoute: AppRoutes.customerHistory,
      showBackButton: false,
      bottomBarWidget: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PrimaryCtaButton(
            label: _savedToDeviceCalendar
                ? 'Salvo na Agenda do Celular'
                : 'Salvar na Agenda do Celular',
            icon: _savedToDeviceCalendar
                ? Icons.event_available_rounded
                : Icons.calendar_month_rounded,
            backgroundColor: _savedToDeviceCalendar
                ? AppColors.successForeground
                : AppColors.primary,
            onPressed: _saveToCalendar,
          ),
          const SizedBox(height: AppDimensions.spacingXs),
          PrimaryCtaButton(
            label: 'Ver minhas reservas',
            isOutlined: true,
            onPressed: () {
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.customerHistory,
                (route) => false,
              );
            },
          ),
        ],
      ),
      bodyContent: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingMd),
              child: Column(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.6, end: 1.0),
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutBack,
                    builder: (context, scale, child) {
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.secondaryContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: AppColors.successForeground,
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingSm),
                  Text(
                    'Agendamento confirmado',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    booking == null
                        ? 'Sua reserva foi registrada com sucesso.'
                        : 'Seu horário em ${booking.prestador} está confirmado.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  if (booking != null) ...[
                    const SizedBox(height: AppDimensions.spacingSm),
                    AppointmentStatusBadge(status: booking.status),
                  ],
                ],
              ),
            ),
          ),
          if (booking != null) ...[
            const SizedBox(height: AppDimensions.spacingSm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spacingSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.servicoNome,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.prestador,
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    _ReceiptRow(label: 'Data', value: booking.dataFormatada),
                    const SizedBox(height: 6),
                    _ReceiptRow(
                      label: 'Horário',
                      value: booking.horarioIntervalo,
                    ),
                    const SizedBox(height: 6),
                    _ReceiptRow(
                      label: 'Pagamento',
                      value: booking.metodoPagamento,
                    ),
                    const SizedBox(height: 6),
                    _ReceiptRow(
                      label: 'Total',
                      value: booking.valorFormatado,
                      highlight: true,
                    ),
                  ],
                ),
              ),
            ),
            if (_savedToDeviceCalendar) ...[
              const SizedBox(height: AppDimensions.spacingSm),
              Container(
                padding: const EdgeInsets.all(AppDimensions.spacingSm),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Evento salvo no calendário',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${booking.dataFormatada}, das ${booking.horarioIntervalo}.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Text(label, style: textTheme.bodyMedium),
        ),
        const SizedBox(width: AppDimensions.spacingXs),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.bodyLarge?.copyWith(
              color: highlight ? AppColors.primary : AppColors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

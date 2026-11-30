import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../models/service_model.dart';
import '../../state/app_state.dart';
import '../../widgets/primary_cta_button.dart';
import '../../widgets/slot_filter_chip.dart';
import 'placeholder_screen_scaffold.dart';

enum _PaymentMethod {
  pix('Pix', Icons.qr_code_rounded),
  cartaoLocal('Cartão no local', Icons.credit_card_rounded),
  dinheiro('Dinheiro', Icons.payments_outlined);

  const _PaymentMethod(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Tela 8 — Checkout, Identificação Progressiva (08A) e Recuperação (08B).
///
/// Mantém cartão sintético fixo no topo (Heurística 6), contador ao vivo da
/// trava de 5 minutos, opção de identificar visitante sem perder a seleção e
/// estado dedicado `08B · Horário liberado` caso o prazo expire.
class CheckoutView extends StatefulWidget {
  /// Cria a tela [CheckoutView].
  const CheckoutView({
    super.key,
    this.forceExpiredView = false,
  });

  /// Permite abrir diretamente o estado 08B (Horário liberado) via rota.
  final bool forceExpiredView;

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  bool _confirmedBooking = false;

  static const List<String> _fullWeekdays = [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
    'Domingo',
  ];

  String _formatDateWithWeekday(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final weekday = _fullWeekdays[date.weekday - 1];
    return '$weekday, $day/$month/${date.year}';
  }

  String _formatInterval(String? startHour, int durationMinutes) {
    if (startHour == null) return 'Não selecionado';
    final parts = startHour.split(':');
    if (parts.length != 2) return startHour;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return startHour;
    final total = (h * 60) + m + durationMinutes;
    final endH = ((total ~/ 60) % 24).toString().padLeft(2, '0');
    final endM = (total % 60).toString().padLeft(2, '0');
    return '$startHour–$endH:$endM';
  }

  Future<void> _openInlineAuthSheet(
    BuildContext context,
    AppState appState,
  ) async {
    HapticFeedback.selectionClick();
    final emailController = TextEditingController(text: appState.userEmail);
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            4,
            AppDimensions.screenPadding,
            bottomInset + AppDimensions.spacingMd,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (appState.selectedSlot != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warningContainer,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.controlRadius,
                      ),
                    ),
                    child: Text(
                      '${appState.selectedSlot} reservado por ${appState.tempoRestanteFormatado}. Sua seleção será mantida enquanto você entra.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.warningForeground,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                const SizedBox(height: AppDimensions.spacingSm),
                Text(
                  'Entrar para confirmar',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Entre na sua conta para acompanhar este agendamento.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppDimensions.spacingSm),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'E-mail',
                    hintText: 'voce@exemplo.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty ||
                        !text.contains('@') ||
                        !text.contains('.')) {
                      return 'Informe um e-mail válido.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppDimensions.spacingXs),
                TextFormField(
                  controller: passwordController,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Senha',
                    hintText: 'Digite sua senha',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                  validator: (value) {
                    if ((value ?? '').length < 4) {
                      return 'Informe ao menos 4 caracteres.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppDimensions.spacingSm),
                PrimaryCtaButton(
                  label: 'Entrar e revisar reserva',
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    final ok = appState.autenticarComCredenciais(
                      emailController.text,
                      passwordController.text,
                      perfil: UserProfile.cliente,
                    );
                    if (!ok) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            backgroundColor: AppColors.error,
                            content: Text(
                              'Senha incorreta para a conta de teste. Use 123456.',
                            ),
                          ),
                        );
                      return;
                    }
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    emailController.dispose();
    passwordController.dispose();
  }

  Widget _buildExpiredView(
    BuildContext context,
    AppState appState,
    ServiceModel service,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final slotLabel = _formatInterval(
      appState.expiredSlotHora ?? '10:00',
      service.duracaoMinutos,
    );

    return PlaceholderScreenScaffold(
      screenNumber: 8,
      title: 'Horário liberado',
      description:
          'Recuperação amigável quando o prazo temporário de 5 minutos expira.',
      primaryActionLabel: 'Escolher horário novamente',
      primaryRoute: AppRoutes.slotSelector,
      onPrimaryAction: () {
        appState.liberarReservaTemporaria();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          Navigator.of(context).pushReplacementNamed(AppRoutes.slotSelector);
        }
      },
      bodyContent: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.spacingSm),
            decoration: BoxDecoration(
              color: AppColors.errorContainer,
              borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'O prazo de cinco minutos terminou',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.errorForeground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'O horário voltou a ficar disponível. Escolha outro para continuar.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spacingSm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.nome,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    service.prestadorNome,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  _SummaryInfoRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'Data',
                    value: _formatDateWithWeekday(appState.selectedDate),
                  ),
                  const SizedBox(height: AppDimensions.spacingXs),
                  _SummaryInfoRow(
                    icon: Icons.schedule_rounded,
                    label: 'Horário',
                    value: slotLabel,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final service = appState.selectedService ?? appState.services.first;
    final textTheme = Theme.of(context).textTheme;
    final selectedSlot = appState.selectedSlot;

    if (widget.forceExpiredView || appState.reservaExpirada) {
      return _buildExpiredView(context, appState, service);
    }

    return PopScope<void>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_confirmedBooking && appState.selectedSlot != null) {
          appState.liberarReservaTemporaria();
        }
      },
      child: PlaceholderScreenScaffold(
        screenNumber: 8,
        title: 'Revisar reserva',
        description:
            'Consolida o cartão sintético da reserva no topo, forma de pagamento preferencial e regras transparentes de cancelamento.',
        primaryActionLabel: 'Confirmar agendamento',
        primaryRoute: AppRoutes.confirmationSuccess,
        primaryIcon: Icons.check_circle_outline_rounded,
        primaryEnabled: selectedSlot != null,
        secondaryActionLabel: 'Alterar horário',
        secondaryRoute: AppRoutes.slotSelector,
        onSecondaryAction: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            Navigator.of(context).pushReplacementNamed(AppRoutes.slotSelector);
          }
        },
        onPrimaryAction: () {
          _confirmedBooking = true;
          final created = appState.confirmarAgendamento();
          if (created == null) {
            _confirmedBooking = false;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content:
                      Text('Selecione um horário livre antes de confirmar.'),
                ),
              );
            return;
          }
          Navigator.of(context).pushReplacementNamed(
            AppRoutes.confirmationSuccess,
          );
        },
        bodyContent: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (selectedSlot != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warningContainer,
                  borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Horário reservado por ${appState.tempoRestanteFormatado}',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.warningForeground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Confirme antes que o tempo termine.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.spacingSm),
            ],
            if (appState.isGuest) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: AppDimensions.spacingXs),
                    Expanded(
                      child: Text(
                        'Deseja salvar em sua conta antes de confirmar?',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          _openInlineAuthSheet(context, appState),
                      child: const Text('Entrar'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.spacingSm),
            ],
            // Cartão sintético fixo no topo (Heurística 6).
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacingSm),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                border: Border.all(color: AppColors.primary, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.primaryContainer,
                        foregroundColor: AppColors.primaryDark,
                        child: Icon(Icons.person_rounded, size: 24),
                      ),
                      const SizedBox(width: AppDimensions.spacingSm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service.nome,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              service.prestadorNome,
                              style: textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingSm),
                  const Divider(),
                  const SizedBox(height: AppDimensions.spacingXs),
                  _SummaryInfoRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'Data',
                    value: _formatDateWithWeekday(appState.selectedDate),
                  ),
                  const SizedBox(height: AppDimensions.spacingXs),
                  _SummaryInfoRow(
                    icon: Icons.schedule_rounded,
                    label: 'Horário',
                    value:
                        '${_formatInterval(selectedSlot, service.duracaoMinutos)} • ${service.duracaoFormatada}',
                  ),
                  const SizedBox(height: AppDimensions.spacingXs),
                  const Divider(),
                  const SizedBox(height: AppDimensions.spacingXs),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Total',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingXs),
                      Text(
                        service.precoFormatado,
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spacingSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pagamento no local',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingXs),
                    Wrap(
                      spacing: AppDimensions.spacingXs,
                      runSpacing: AppDimensions.spacingXs,
                      children: _PaymentMethod.values.map((method) {
                        return AgendaFilterChip(
                          label: method.label,
                          icon: method.icon,
                          selected: appState.metodoPagamentoSelecionado ==
                              method.label,
                          onTap: () =>
                              appState.selecionarMetodoPagamento(method.label),
                        );
                      }).toList(growable: false),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingSm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spacingSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Política de cancelamento',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingXs),
                    _PolicyBullet(
                      icon: Icons.event_available_rounded,
                      color: AppColors.successForeground,
                      text:
                          'Cancelamento grátis até ${appState.janelaCancelamentoHoras} horas antes do atendimento.',
                    ),
                    const SizedBox(height: AppDimensions.spacingXs),
                    _PolicyBullet(
                      icon: Icons.timer_outlined,
                      color: AppColors.warningForeground,
                      text:
                          'Tolerância de atraso de ${appState.toleranciaAtrasoMinutos} minutos.',
                    ),
                    const SizedBox(height: AppDimensions.spacingXs),
                    const _PolicyBullet(
                      icon: Icons.verified_outlined,
                      color: AppColors.primary,
                      text: 'Sem taxas ocultas ou cobranças extras na reserva.',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryInfoRow extends StatelessWidget {
  const _SummaryInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: AppDimensions.spacingXs),
        Expanded(
          child: Text(label, style: textTheme.bodyMedium),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _PolicyBullet extends StatelessWidget {
  const _PolicyBullet({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: AppDimensions.spacingXs),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

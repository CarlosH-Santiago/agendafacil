import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../models/appointment_model.dart';
import '../../state/app_state.dart';
import '../../widgets/primary_cta_button.dart';
import '../../widgets/service_item_card.dart';

/// Tela 13 — Avaliação do Serviço por Estrelas e Confirmação de Envio (13A).
///
/// Oferece escala interativa de 1 a 5 estrelas com alvos >= 48x48 dp,
/// comentário opcional, CTA na Zona do Polegar (56 dp) e tela dedicada de
/// confirmação pós-envio (`13A`).
class RatingReviewView extends StatefulWidget {
  /// Cria a tela [RatingReviewView].
  const RatingReviewView({super.key});

  @override
  State<RatingReviewView> createState() => _RatingReviewViewState();
}

class _RatingReviewViewState extends State<RatingReviewView> {
  final TextEditingController _commentController = TextEditingController();
  int _selectedStars = 5;
  bool _initializedFromTarget = false;
  bool _submitted = false;

  static const Map<int, String> _starLabels = {
    1: 'Ruim',
    2: 'Regular',
    3: 'Bom',
    4: 'Muito bom',
    5: 'Excelente',
  };

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  AppointmentModel? _resolveTarget(AppState appState, Object? routeArgs) {
    final appointments = appState.appointments;
    if (appointments.isEmpty) return null;

    if (routeArgs is String) {
      for (final apt in appointments) {
        if (apt.id == routeArgs) return apt;
      }
    }
    for (final apt in appointments) {
      if (apt.status == AppointmentStatus.finalizado) return apt;
    }
    return appointments.first;
  }

  void _submitReview(AppState appState, AppointmentModel target) {
    HapticFeedback.selectionClick();
    appState.registrarAvaliacao(
      target.id,
      _selectedStars,
      _commentController.text,
    );
    setState(() {
      _submitted = true;
    });
  }

  void _backToReservations() {
    HapticFeedback.selectionClick();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.customerHistory,
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    final target = _resolveTarget(appState, routeArgs);
    final textTheme = Theme.of(context).textTheme;

    if (target != null && !_initializedFromTarget) {
      _initializedFromTarget = true;
      if (target.avaliacaoEstrelas != null) {
        _selectedStars = target.avaliacaoEstrelas!;
      }
      if ((target.comentarioAvaliacao ?? '').isNotEmpty) {
        _commentController.text = target.comentarioAvaliacao!;
      }
    }

    if (_submitted && target != null) {
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          titleSpacing: AppDimensions.screenPadding,
          title: const Text('Avaliação'),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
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
                  const SizedBox(height: AppDimensions.spacingMd),
                  Text(
                    'Avaliação enviada',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppDimensions.spacingXs),
                  Text(
                    'Sua avaliação de $_selectedStars estrela(s) foi registrada para ${target.prestador}.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: ThumbZoneBottomBar(
          child: PrimaryCtaButton(
            label: 'Voltar às reservas',
            onPressed: _backToReservations,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          constraints: const BoxConstraints(
            minWidth: AppDimensions.minTouchTarget,
            minHeight: AppDimensions.minTouchTarget,
          ),
          onPressed: _backToReservations,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Avaliar atendimento'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          children: [
            if (target == null)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(AppDimensions.spacingSm),
                  child: Text('Nenhum atendimento disponível para avaliação.'),
                ),
              )
            else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacingSm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppointmentStatusBadge(status: target.status),
                      const SizedBox(height: 10),
                      Text(
                        target.servicoNome,
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${target.prestador} • ${target.dataFormatada} às ${target.hora}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacingMd),
              Text(
                'Como foi o atendimento?',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: AppDimensions.spacingXs),
              Wrap(
                spacing: AppDimensions.spacingXs,
                runSpacing: AppDimensions.spacingXs,
                children: List.generate(5, (index) {
                  final starValue = index + 1;
                  final isFilled = starValue <= _selectedStars;
                  return InkWell(
                    borderRadius:
                        BorderRadius.circular(AppDimensions.controlRadius),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedStars = starValue);
                    },
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: isFilled
                            ? AppColors.warningContainer
                            : AppColors.surface,
                        borderRadius:
                            BorderRadius.circular(AppDimensions.controlRadius),
                        border: Border.all(
                          color: isFilled
                              ? AppColors.warning
                              : AppColors.outline,
                        ),
                      ),
                      child: Icon(
                        Icons.star_rounded,
                        size: 26,
                        color: isFilled
                            ? AppColors.warningForeground
                            : AppColors.outline,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppDimensions.spacingXs),
              Text(
                '$_selectedStars de 5 • ${_starLabels[_selectedStars] ?? ''}',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingSm),
              TextFormField(
                controller: _commentController,
                maxLines: 3,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Comentário (opcional)',
                  hintText: 'Conte como foi sua experiência.',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: target == null
          ? null
          : ThumbZoneBottomBar(
              child: PrimaryCtaButton(
                label: 'Enviar avaliação',
                onPressed: () => _submitReview(appState, target),
              ),
            ),
    );
  }
}

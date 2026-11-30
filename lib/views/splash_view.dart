import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/routes.dart';
import '../core/theme.dart';
import '../widgets/primary_cta_button.dart';

/// Tela 1 — Boas-vindas com identidade visual da marca e acesso ao Login.
///
/// Apresenta identidade leve em fundo off-white anti-fadiga, ilustração
/// conceitual de calendário e ação principal ancorada na Zona do Polegar.
class SplashView extends StatefulWidget {
  /// Cria a tela inicial [SplashView].
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleStart() {
    HapticFeedback.selectionClick();
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.screenPadding),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight -
                          (AppDimensions.screenPadding * 2))
                      .clamp(0.0, double.infinity),
                ),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primaryDark,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.controlRadius,
                                ),
                              ),
                              child: const Icon(
                                Icons.calendar_month_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'AgendaFácil',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleLarge?.copyWith(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.spacingMd),
                        const _CalendarIllustrationCard(),
                        const SizedBox(height: AppDimensions.spacingMd),
                        Text(
                          'Seu próximo horário começa aqui.',
                          style: textTheme.headlineMedium,
                        ),
                        const SizedBox(height: AppDimensions.spacingXs),
                        Text(
                          'Encontre serviços perto de você e escolha o melhor horário para a sua rotina.',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: ThumbZoneBottomBar(
        child: PrimaryCtaButton(
          label: 'Começar',
          onPressed: _handleStart,
        ),
      ),
    );
  }
}

class _CalendarIllustrationCard extends StatelessWidget {
  const _CalendarIllustrationCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: 200,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              border: Border.all(color: AppColors.outline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryDark,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppDimensions.cardRadius - 1),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _CalendarMockRow(activeIndex: -1),
                      SizedBox(height: 8),
                      _CalendarMockRow(activeIndex: 1),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 8,
            bottom: -6,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(AppDimensions.controlRadius),
                border: Border.all(color: AppColors.surface, width: 2),
              ),
              child: const Icon(
                Icons.check_rounded,
                color: AppColors.successForeground,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarMockRow extends StatelessWidget {
  const _CalendarMockRow({required this.activeIndex});

  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(4, (index) {
        final isSelected = index == activeIndex;
        return Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary
                : const Color(0xFFEAF2FF),
            borderRadius: BorderRadius.circular(8),
          ),
          child: isSelected
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
              : null,
        );
      }),
    );
  }
}

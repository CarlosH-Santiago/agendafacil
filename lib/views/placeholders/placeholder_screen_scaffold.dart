import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../widgets/primary_cta_button.dart';

/// Estrutura reutilizável para as telas modulares (Telas 4 a 14).
///
/// Reúne cabeçalho, conteúdo rolável e ação principal no rodapé.
class PlaceholderScreenScaffold extends StatelessWidget {
  /// Cria um esqueleto funcional padronizado para as telas 4 a 14.
  const PlaceholderScreenScaffold({
    super.key,
    required this.title,
    required this.primaryActionLabel,
    this.primaryRoute,
    this.primaryIcon = Icons.arrow_forward_rounded,
    this.primaryEnabled = true,
    this.secondaryActionLabel,
    this.secondaryRoute,
    this.bodyContent,
    this.slivers,
    this.onPrimaryAction,
    this.onSecondaryAction,
    this.onBackPressed,
    this.showHomeShortcut = true,
  }) : assert(
          bodyContent == null || slivers == null,
          'Forneça apenas bodyContent ou slivers, nunca ambos simultaneamente.',
        );

  /// Título exibido na `AppBar` e no contexto da tela.
  final String title;

  /// Rótulo do botão principal de avanço ancorado na Zona do Polegar.
  final String primaryActionLabel;

  /// Rota de destino padrão do botão principal.
  final String? primaryRoute;

  /// Permite ocultar o atalho quando a Home está fora do fluxo ativo.
  final bool showHomeShortcut;

  /// Ícone exibido no botão principal do rodapé.
  final IconData primaryIcon;

  /// Define se o botão principal está habilitado (Heurística 5).
  final bool primaryEnabled;

  /// Rótulo opcional do botão secundário dentro do corpo rolável.
  final String? secondaryActionLabel;

  /// Rota opcional associada ao botão secundário.
  final String? secondaryRoute;

  /// Conteúdo interativo principal em telas baseadas em `SingleChildScrollView`.
  final Widget? bodyContent;

  /// Lista opcional de slivers para telas em `CustomScrollView` (ex.: Tela 10).
  final List<Widget>? slivers;

  /// Callback executado ao pressionar o CTA principal em vez da navegação padrão.
  final VoidCallback? onPrimaryAction;

  /// Callback opcional executado ao pressionar o botão secundário.
  final VoidCallback? onSecondaryAction;

  /// Callback opcional para personalizar a ação do botão explícito de voltar.
  final VoidCallback? onBackPressed;

  void _handleBack(BuildContext context) {
    HapticFeedback.selectionClick();
    if (onBackPressed != null) {
      onBackPressed!();
      return;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(
        showHomeShortcut ? AppRoutes.homeCustomer : AppRoutes.catalogServices,
      );
    }
  }

  void _handlePrimary(BuildContext context) {
    if (!primaryEnabled) return;
    HapticFeedback.selectionClick();
    if (onPrimaryAction != null) {
      onPrimaryAction!();
      return;
    }
    if (primaryRoute case final route?) {
      Navigator.of(context).pushNamed(route);
    }
  }

  void _handleSecondary(BuildContext context) {
    HapticFeedback.selectionClick();
    if (onSecondaryAction != null) {
      onSecondaryAction!();
      return;
    }
    if (secondaryRoute != null) {
      Navigator.of(context).pushNamed(secondaryRoute!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final secondaryButton = secondaryActionLabel != null &&
            (secondaryRoute != null || onSecondaryAction != null)
        ? PrimaryCtaButton(
            label: secondaryActionLabel!,
            isOutlined: true,
            onPressed: () => _handleSecondary(context),
          )
        : null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          constraints: const BoxConstraints(
            minWidth: AppDimensions.minTouchTarget,
            minHeight: AppDimensions.minTouchTarget,
          ),
          onPressed: () => _handleBack(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: showHomeShortcut
            ? [
                IconButton(
                  tooltip: 'Voltar para Home',
                  constraints: const BoxConstraints(
                    minWidth: AppDimensions.minTouchTarget,
                    minHeight: AppDimensions.minTouchTarget,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.homeCustomer,
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.home_outlined),
                ),
                const SizedBox(width: AppDimensions.spacingXs),
              ]
            : null,
      ),
      body: SafeArea(
        child: slivers != null
            ? CustomScrollView(
                slivers: [
                  ...slivers!,
                  if (secondaryButton != null)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimensions.screenPadding,
                        AppDimensions.spacingSm,
                        AppDimensions.screenPadding,
                        AppDimensions.spacingMd,
                      ),
                      sliver: SliverToBoxAdapter(child: secondaryButton),
                    )
                  else
                    const SliverPadding(
                      padding: EdgeInsets.only(bottom: AppDimensions.spacingMd),
                    ),
                ],
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimensions.screenPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (bodyContent != null) bodyContent!,
                    if (secondaryButton != null) ...[
                      const SizedBox(height: AppDimensions.spacingMd),
                      secondaryButton,
                    ],
                  ],
                ),
              ),
      ),
      bottomNavigationBar: ThumbZoneBottomBar(
        child: PrimaryCtaButton(
          label: primaryActionLabel,
          icon: primaryIcon,
          onPressed: primaryEnabled ? () => _handlePrimary(context) : null,
        ),
      ),
    );
  }
}

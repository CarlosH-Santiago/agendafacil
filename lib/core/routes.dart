import 'package:flutter/material.dart';

import '../views/placeholders/catalog_services_view.dart';
import '../views/placeholders/professional_detail_view.dart';
import '../views/placeholders/slot_selector_view.dart';

/// Identificadores de rota do projeto, incluindo as telas arquivadas.
abstract final class AppRoutes {
  /// Tela 1: Splash Screen.
  static const String splash = '/';

  /// Tela 2: Login Progressivo.
  static const String login = '/login';

  /// Tela 3: Home / Dashboard do Cliente.
  static const String homeCustomer = '/home-customer';

  /// Tela 4: Perfil e Alternância de Modo.
  static const String profileSwitch = '/profile-switch';

  /// Tela 5: Catálogo de Serviços.
  static const String catalogServices = '/catalog-services';

  /// Tela 6: Detalhes do Profissional / Estúdio.
  static const String professionalDetail = '/professional-detail';

  /// Tela 7: Seletor de Data e Grid de Horários.
  static const String slotSelector = '/slot-selector';

  /// Tela 8: Checkout e Resumo da Reserva.
  static const String checkout = '/checkout';

  /// Tela 9: Confirmação e Salvar na Agenda.
  static const String confirmationSuccess = '/confirmation-success';

  /// Tela 10: Painel da Agenda do Prestador.
  static const String providerTimeline = '/provider-timeline';

  /// Tela 11: Controle de Status do Atendimento.
  static const String appointmentStatus = '/appointment-status';

  /// Tela 12: Histórico Unificado de Reservas.
  static const String customerHistory = '/customer-history';

  /// Tela 13: Tela de Avaliação do Serviço.
  static const String ratingReview = '/rating-review';

  /// Tela 14: Configuração de Regras e Políticas.
  static const String providerSettingsRules = '/provider-settings-rules';

  /// Alias compatível para [catalogServices].
  static const String catalog = catalogServices;

  /// Alias compatível para [professionalDetail].
  static const String serviceDetail = professionalDetail;

  /// Alias compatível para [confirmationSuccess].
  static const String bookingSuccess = confirmationSuccess;

  /// Alias compatível para [customerHistory].
  static const String customerAppointments = customerHistory;

  /// Alias compatível para [profileSwitch].
  static const String customerProfile = profileSwitch;

  /// Alias compatível para [appointmentStatus].
  static const String providerAppointmentDetail = appointmentStatus;

  /// Alias compatível para [providerSettingsRules].
  static const String providerServices = providerSettingsRules;

  /// Alias compatível para [providerSettingsRules].
  static const String providerMetrics = providerSettingsRules;
}

/// Metadado descritivo de cada tela para rastreabilidade da Matriz 4.4 do Manual.
class RouteDescriptor {
  /// Cria um descritor para o catálogo oficial de rotas.
  const RouteDescriptor({
    required this.screenNumber,
    required this.title,
    required this.routeName,
    required this.assignedDev,
    required this.gitBranch,
  });

  /// Número sequencial da tela (1 a 14).
  final int screenNumber;

  /// Título oficial da tela conforme Seção 4 do Manual.
  final String title;

  /// Caminho da rota nomeada correspondente.
  final String routeName;

  /// Desenvolvedor responsável conforme a Matriz 4.4 do Manual.
  final String assignedDev;

  /// Branch Git designada para a entrega da tela.
  final String gitBranch;
}

/// Mapeamento centralizado de rotas nomeadas e transições do aplicativo.
abstract final class AppRouter {
  /// Telas disponíveis no fluxo de consulta e escolha de horário.
  static const List<RouteDescriptor> catalog = [
    RouteDescriptor(
      screenNumber: 5,
      title: 'Catálogo de Serviços',
      routeName: AppRoutes.catalogServices,
      assignedDev: 'Dev 3',
      gitBranch: 'feature/catalogo-grid',
    ),
    RouteDescriptor(
      screenNumber: 6,
      title: 'Detalhes do Profissional / Estúdio',
      routeName: AppRoutes.professionalDetail,
      assignedDev: 'Dev 3',
      gitBranch: 'feature/catalogo-grid',
    ),
    RouteDescriptor(
      screenNumber: 7,
      title: 'Seletor de Data e Grid de Horários',
      routeName: AppRoutes.slotSelector,
      assignedDev: 'Dev 3',
      gitBranch: 'feature/catalogo-grid',
    ),
  ];

  /// Retorna o [RouteDescriptor] associado a [screenNumber], se existir.
  static RouteDescriptor? descriptorFor(int screenNumber) {
    for (final descriptor in catalog) {
      if (descriptor.screenNumber == screenNumber) {
        return descriptor;
      }
    }
    return null;
  }

  /// Rotas ativadas nesta versão.
  static Map<String, WidgetBuilder> get routes => {
        AppRoutes.catalogServices: (_) => const CatalogServicesView(),
        AppRoutes.professionalDetail: (_) => const ProfessionalDetailView(),
        AppRoutes.slotSelector: (_) => const SlotSelectorView(),
      };

  /// Abre o catálogo e fornece os destinos anteriores para links diretos.
  static List<Route<dynamic>> initialRoutes(String routeName) => [
        onGenerateRoute(const RouteSettings(name: AppRoutes.catalogServices)),
        if (routeName == AppRoutes.professionalDetail ||
            routeName == AppRoutes.slotSelector)
          onGenerateRoute(
              const RouteSettings(name: AppRoutes.professionalDetail)),
        if (routeName == AppRoutes.slotSelector)
          onGenerateRoute(const RouteSettings(name: AppRoutes.slotSelector)),
      ];

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final builder = routes[settings.name];
    return MaterialPageRoute<void>(
      settings: builder == null
          ? const RouteSettings(name: AppRoutes.catalogServices)
          : settings,
      builder: builder ?? routes[AppRoutes.catalogServices]!,
    );
  }
}

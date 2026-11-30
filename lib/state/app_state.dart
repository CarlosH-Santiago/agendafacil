import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';

import '../models/appointment_model.dart';
import '../models/service_model.dart';

/// Perfis suportados na arquitetura bilateral do aplicativo.
enum UserProfile {
  cliente('Cliente'),
  prestador('Prestador');

  const UserProfile(this.label);

  /// Nome amigável do perfil ativo.
  final String label;
}

/// Estados possíveis de disponibilidade para um horário na grade.
enum SlotStatus {
  disponivel,
  emReservaTemporaria,
  ocupado,
  passado,
}

/// Turnos do dia exibidos na organização da grade de horários.
enum DayPeriod {
  manha('Manhã'),
  tarde('Tarde'),
  noite('Noite');

  const DayPeriod(this.label);

  /// Rótulo amigável do turno exibido ao cliente.
  final String label;
}

/// Credencial pré-cadastrada para validação do fluxo autenticado em testes.
class TestAccount {
  /// Cria uma conta de teste imutável com [email], [senha], [nome] e [perfil].
  const TestAccount({
    required this.email,
    required this.senha,
    required this.nome,
    required this.perfil,
    required this.rotulo,
  });

  /// E-mail aceito no formulário de login.
  final String email;

  /// Senha esperada para autenticação da conta de teste.
  final String senha;

  /// Nome exibido na saudação e nos novos agendamentos.
  final String nome;

  /// Perfil padrão associado à conta de teste.
  final UserProfile perfil;

  /// Rótulo curto exibido no atalho de preenchimento na tela de login.
  final String rotulo;
}

/// Modelo imutável que representa um horário na grade de agendamentos.
class TimeSlotModel {
  /// Cria uma instância de [TimeSlotModel].
  const TimeSlotModel({
    required this.hora,
    required this.periodo,
    required this.status,
    this.reservaExpiraEm,
  });

  /// Horário formatado no padrão `HH:mm`.
  final String hora;

  /// Turno do dia ao qual o horário pertence.
  final DayPeriod periodo;

  /// Estado atual de disponibilidade ou bloqueio do horário.
  final SlotStatus status;

  /// Instante limite da trava temporária de cinco minutos, quando aplicável.
  final DateTime? reservaExpiraEm;

  /// Indica se o horário pode receber interação de seleção pelo usuário.
  bool get isDisponivelParaClique =>
      status == SlotStatus.disponivel ||
      status == SlotStatus.emReservaTemporaria;

  /// Indica se o horário está bloqueado por ocupação ou por já ter passado.
  bool get isIndisponivel =>
      status == SlotStatus.ocupado || status == SlotStatus.passado;

  /// Indica se o horário está reservado temporariamente para o usuário atual.
  bool get isReservadoTemporariamente =>
      status == SlotStatus.emReservaTemporaria;

  /// Retorna uma cópia do horário com os campos informados atualizados.
  ///
  /// Quando [clearReservaExpiraEm] é verdadeiro, limpa [reservaExpiraEm]
  /// definindo seu valor como `null`.
  TimeSlotModel copyWith({
    String? hora,
    DayPeriod? periodo,
    SlotStatus? status,
    DateTime? reservaExpiraEm,
    bool clearReservaExpiraEm = false,
  }) {
    return TimeSlotModel(
      hora: hora ?? this.hora,
      periodo: periodo ?? this.periodo,
      status: status ?? this.status,
      reservaExpiraEm: clearReservaExpiraEm
          ? null
          : (reservaExpiraEm ?? this.reservaExpiraEm),
    );
  }
}

/// Gerenciador de estado reativo em memória com dados simulados para o Demo Day.
///
/// Mantém serviços, grade de horários por data com trava temporária de 5 min,
/// agendamentos, políticas do prestador e perfil bilateral (Cliente e Prestador).
class AppState extends ChangeNotifier {
  /// Duração da trava temporária (Two-Phase Locking) ao selecionar um horário.
  static const Duration lockDuration = Duration(minutes: 5);

  /// Inicializa o estado com catálogo, horários distribuídos nos três turnos e agendamentos.
  AppState() {
    final hoje = DateTime.now();
    _selectedDate = _normalizeDate(hoje);
    _appointments.addAll([
      AppointmentModel(
        id: 'apt-001',
        cliente: _userName,
        prestador: 'Lucas Barbeiro • Studio Prime',
        data: _selectedDate,
        hora: '14:00',
        status: AppointmentStatus.confirmado,
        servicoNome: 'Corte Degradê + Barba',
        valor: 75.0,
        duracaoMinutos: 60,
      ),
      AppointmentModel(
        id: 'apt-002',
        cliente: 'Mariana Souza',
        prestador: 'Camila Estética • Studio Prime',
        data: _selectedDate.subtract(const Duration(days: 1)),
        hora: '10:30',
        status: AppointmentStatus.finalizado,
        servicoNome: 'Limpeza de Pele Profunda',
        valor: 110.0,
        duracaoMinutos: 50,
      ),
      AppointmentModel(
        id: 'apt-003',
        cliente: 'Rafael Costa',
        prestador: 'Lucas Barbeiro • Studio Prime',
        data: _selectedDate.add(const Duration(days: 1)),
        hora: '10:30',
        status: AppointmentStatus.confirmado,
        servicoNome: 'Corte Degradê Navalhado',
        valor: 45.0,
        duracaoMinutos: 40,
      ),
    ]);
    _slotsByDate[_selectedDate] = _buildSlotsForDate(_selectedDate);
    _selectedService = _services.first;
  }

  final List<ServiceModel> _services = const [
    ServiceModel(
      id: 'srv-01',
      nome: 'Corte Degradê Navalhado',
      preco: 45.0,
      duracaoMinutos: 40,
      categoria: ServiceCategory.cabelo,
      descricao: 'Corte moderno com acabamento na navalha e lavagem rápida.',
      prestadorNome: 'Lucas Barbeiro • Studio Prime',
      especialidade: 'Barbeiro',
      totalAvaliacoes: 128,
    ),
    ServiceModel(
      id: 'srv-02',
      nome: 'Barba Terapia com Toalha Quente',
      preco: 38.0,
      duracaoMinutos: 30,
      categoria: ServiceCategory.barba,
      descricao: 'Modelagem de barba, vapor de toalha quente e óleo hidratante.',
      prestadorNome: 'Lucas Barbeiro • Studio Prime',
      especialidade: 'Barbeiro',
      totalAvaliacoes: 96,
    ),
    ServiceModel(
      id: 'srv-03',
      nome: 'Combo Corte + Barba',
      preco: 75.0,
      duracaoMinutos: 60,
      categoria: ServiceCategory.cabelo,
      descricao: 'Pacote completo com corte personalizado e alinhamento de barba.',
      prestadorNome: 'Rafael Mendes • Studio Prime',
      especialidade: 'Visagista',
      totalAvaliacoes: 142,
    ),
    ServiceModel(
      id: 'srv-04',
      nome: 'Limpeza de Pele Profunda',
      preco: 110.0,
      duracaoMinutos: 50,
      categoria: ServiceCategory.estetica,
      descricao: 'Higienização facial, extração suave e máscara calmante.',
      prestadorNome: 'Camila Estética • Studio Prime',
      especialidade: 'Esteticista',
      totalAvaliacoes: 84,
    ),
    ServiceModel(
      id: 'srv-05',
      nome: 'Design de Sobrancelha',
      preco: 30.0,
      duracaoMinutos: 20,
      categoria: ServiceCategory.estetica,
      descricao: 'Alinhamento natural respeitando a simetria facial.',
      prestadorNome: 'Camila Estética • Studio Prime',
      especialidade: 'Designer de Sobrancelhas',
      totalAvaliacoes: 115,
    ),
  ];

  final Map<DateTime, List<TimeSlotModel>> _slotsByDate = {};
  final List<AppointmentModel> _appointments = [];

  Timer? _lockTimer;
  UserProfile _activeProfile = UserProfile.cliente;
  bool _isGuest = true;
  bool _isTestPreviewMode = false;
  String _userName = 'Visitante';
  String _userEmail = '';
  String _searchQuery = '';
  ServiceCategory? _selectedCategory;
  ServiceModel? _selectedService;
  String? _selectedSlot;
  late DateTime _selectedDate;
  bool _reservaExpirada = false;
  String? _expiredSlotHora;
  String _metodoPagamentoSelecionado = 'Pix';
  AppointmentModel? _ultimoAgendamentoConfirmado;

  int _janelaCancelamentoHoras = 2;
  int _toleranciaAtrasoMinutos = 15;
  final Set<String> _diasFuncionamento = {
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
  };
  String _horarioExpediente = '09:00–18:00';

  String? _providerFeedbackTitle;
  String? _providerFeedbackSubtitle;
  bool _providerFeedbackIsError = false;

  /// Conta de cliente pré-cadastrada para testes manuais e automatizados.
  static const TestAccount contaClienteTeste = TestAccount(
    email: 'cliente@agendafacil.com',
    senha: '123456',
    nome: 'Carlos Almeida',
    perfil: UserProfile.cliente,
    rotulo: 'Cliente Teste',
  );

  /// Conta de prestador pré-cadastrada para testes manuais e automatizados.
  static const TestAccount contaPrestadorTeste = TestAccount(
    email: 'prestador@agendafacil.com',
    senha: '123456',
    nome: 'Lucas Barbeiro',
    perfil: UserProfile.prestador,
    rotulo: 'Prestador Teste',
  );

  /// Lista oficial das contas de teste disponíveis na tela de autenticação.
  static const List<TestAccount> contasTeste = [
    contaClienteTeste,
    contaPrestadorTeste,
  ];

  static DateTime _normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  List<TimeSlotModel> _buildSlotsForDate(DateTime normalizedDate) {
    final today = _normalizeDate(DateTime.now());
    final isToday = normalizedDate == today;
    final isPastDay = normalizedDate.isBefore(today);

    final activeHoursOnDate = _appointments
        .where(
          (apt) =>
              apt.isAtivo &&
              _normalizeDate(apt.data) == normalizedDate,
        )
        .map((apt) => apt.hora)
        .toSet();

    SlotStatus statusFor(String hora, {SlotStatus defaultStatus = SlotStatus.disponivel}) {
      if (isPastDay) return SlotStatus.passado;
      if (activeHoursOnDate.contains(hora)) return SlotStatus.ocupado;
      return defaultStatus;
    }

    if (isToday) {
      return [
        TimeSlotModel(
          hora: '09:00',
          periodo: DayPeriod.manha,
          status: statusFor('09:00', defaultStatus: SlotStatus.passado),
        ),
        TimeSlotModel(
          hora: '10:30',
          periodo: DayPeriod.manha,
          status: statusFor('10:30'),
        ),
        TimeSlotModel(
          hora: '14:00',
          periodo: DayPeriod.tarde,
          status: statusFor('14:00', defaultStatus: SlotStatus.ocupado),
        ),
        TimeSlotModel(
          hora: '15:00',
          periodo: DayPeriod.tarde,
          status: statusFor('15:00'),
        ),
        TimeSlotModel(
          hora: '16:00',
          periodo: DayPeriod.tarde,
          status: statusFor('16:00'),
        ),
        TimeSlotModel(
          hora: '17:30',
          periodo: DayPeriod.tarde,
          status: statusFor('17:30'),
        ),
        TimeSlotModel(
          hora: '19:00',
          periodo: DayPeriod.noite,
          status: statusFor('19:00'),
        ),
      ];
    }

    return [
      TimeSlotModel(
        hora: '09:00',
        periodo: DayPeriod.manha,
        status: statusFor('09:00'),
      ),
      TimeSlotModel(
        hora: '10:30',
        periodo: DayPeriod.manha,
        status: statusFor('10:30'),
      ),
      TimeSlotModel(
        hora: '11:30',
        periodo: DayPeriod.manha,
        status: statusFor('11:30'),
      ),
      TimeSlotModel(
        hora: '14:00',
        periodo: DayPeriod.tarde,
        status: statusFor('14:00'),
      ),
      TimeSlotModel(
        hora: '15:00',
        periodo: DayPeriod.tarde,
        status: statusFor('15:00'),
      ),
      TimeSlotModel(
        hora: '16:00',
        periodo: DayPeriod.tarde,
        status: statusFor('16:00'),
      ),
      TimeSlotModel(
        hora: '17:30',
        periodo: DayPeriod.tarde,
        status: statusFor('17:30'),
      ),
      TimeSlotModel(
        hora: '19:00',
        periodo: DayPeriod.noite,
        status: statusFor('19:00'),
      ),
    ];
  }

  List<TimeSlotModel> _slotsForDate(DateTime date) {
    final normalized = _normalizeDate(date);
    return _slotsByDate.putIfAbsent(
      normalized,
      () => _buildSlotsForDate(normalized),
    );
  }

  /// Perfil ativo no momento ([UserProfile.cliente] ou [UserProfile.prestador]).
  UserProfile get activeProfile => _activeProfile;

  /// Indica se o usuário entrou utilizando o fluxo progressivo de visitante.
  bool get isGuest => _isGuest;

  /// Indica se o modo de visualização de teste com rótulos "Tela X" está ativo.
  bool get isTestPreviewMode => _isTestPreviewMode;

  /// Nome exibido nas saudações e novos agendamentos do cliente.
  String get userName => _userName;

  /// E-mail informado no login tradicional, quando houver.
  String get userEmail => _userEmail;

  /// Termo digitado na barra de busca da Home do cliente.
  String get searchQuery => _searchQuery;

  /// Categoria selecionada no carrossel (`null` representa "Todos").
  ServiceCategory? get selectedCategory => _selectedCategory;

  /// Serviço atualmente selecionado para agendamento.
  ServiceModel? get selectedService => _selectedService;

  /// Horário selecionado no fluxo de agendamento (ex.: `15:00`).
  String? get selectedSlot => _selectedSlot;

  /// Data selecionada para o novo agendamento.
  DateTime get selectedDate => _selectedDate;

  /// Indica se a última trava temporária de 5 minutos expirou sem confirmação.
  bool get reservaExpirada => _reservaExpirada;

  /// Último horário que expirou por decurso de prazo, quando aplicável.
  String? get expiredSlotHora => _expiredSlotHora;

  /// Forma de pagamento selecionada no checkout.
  String get metodoPagamentoSelecionado => _metodoPagamentoSelecionado;

  /// Último agendamento consolidado nesta sessão.
  AppointmentModel? get ultimoAgendamentoConfirmado =>
      _ultimoAgendamentoConfirmado;

  /// Janela mínima em horas para cancelamento gratuito pelo cliente.
  int get janelaCancelamentoHoras => _janelaCancelamentoHoras;

  /// Tolerância máxima de atraso em minutos configurada pelo prestador.
  int get toleranciaAtrasoMinutos => _toleranciaAtrasoMinutos;

  /// Dias da semana habilitados pelo prestador para atendimento.
  UnmodifiableSetView<String> get diasFuncionamento =>
      UnmodifiableSetView(_diasFuncionamento);

  /// Horário de expediente configurado pelo prestador.
  String get horarioExpediente => _horarioExpediente;

  /// Título do banner contextual recente no painel do prestador.
  String? get providerFeedbackTitle => _providerFeedbackTitle;

  /// Subtítulo do banner contextual recente no painel do prestador.
  String? get providerFeedbackSubtitle => _providerFeedbackSubtitle;

  /// Indica se o banner contextual do prestador representa um cancelamento/erro.
  bool get providerFeedbackIsError => _providerFeedbackIsError;

  /// Catálogo completo e imutável de serviços disponíveis.
  UnmodifiableListView<ServiceModel> get services =>
      UnmodifiableListView(_services);

  /// Lista completa e imutável da grade de horários do dia selecionado.
  UnmodifiableListView<TimeSlotModel> get timeSlots =>
      UnmodifiableListView(_slotsForDate(_selectedDate));

  /// Lista de horários configurados excluindo horários passados para compatibilidade.
  List<String> get availableSlots => UnmodifiableListView(
        _slotsForDate(_selectedDate)
            .where((slot) => slot.status != SlotStatus.passado)
            .map((slot) => slot.hora),
      );

  /// Modelo completo do horário atualmente selecionado, ou `null` se nenhum estiver ativo.
  TimeSlotModel? get selectedSlotModel {
    final slotHora = _selectedSlot;
    if (slotHora == null) return null;
    for (final slot in _slotsForDate(_selectedDate)) {
      if (slot.hora == slotHora) {
        return slot;
      }
    }
    return null;
  }

  /// Tempo restante da trava temporária ativa na data atual.
  Duration? get tempoRestanteReserva {
    final expiresAt = selectedSlotModel?.reservaExpiraEm;
    if (expiresAt == null) return null;
    final diff = expiresAt.difference(DateTime.now());
    if (diff.isNegative) return Duration.zero;
    return diff;
  }

  /// Tempo restante formatado como `M:SS` (ex.: `5:00` ou `4:59`).
  String get tempoRestanteFormatado {
    final remaining = tempoRestanteReserva;
    if (remaining == null) return '5:00';
    final totalSeconds =
        (remaining.inMilliseconds / 1000).ceil().clamp(0, 300);
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Lista completa de agendamentos registrados em memória.
  UnmodifiableListView<AppointmentModel> get appointments =>
      UnmodifiableListView(_appointments);

  /// Serviços filtrados em tempo real pela categoria e pelo termo de busca.
  List<ServiceModel> get filteredServices => servicesMatching(_searchQuery);

  /// Aplica a categoria compartilhada e o termo de busca da tela atual.
  List<ServiceModel> servicesMatching(String searchTerm) {
    final query = searchTerm.trim().toLowerCase();
    return _services.where((service) {
      final matchesCategory =
          _selectedCategory == null || service.categoria == _selectedCategory;
      final matchesQuery = query.isEmpty ||
          service.nome.toLowerCase().contains(query) ||
          service.categoria.label.toLowerCase().contains(query) ||
          service.prestadorNome.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList(growable: false);
  }

  /// Agendamentos ainda ativos (confirmados ou em andamento).
  List<AppointmentModel> get agendamentosAtivos =>
      _appointments.where((a) => a.isAtivo).toList(growable: false);

  /// Próximo agendamento ativo para o cartão de destaque na Home do cliente.
  AppointmentModel? get proximoAgendamento {
    for (final appointment in _appointments) {
      if (appointment.isAtivo) {
        return appointment;
      }
    }
    return null;
  }

  /// Retorna os horários da data selecionada filtrados por [periodo].
  List<TimeSlotModel> slotsPorPeriodo(DayPeriod periodo) {
    return _slotsForDate(_selectedDate)
        .where((slot) => slot.periodo == periodo)
        .toList(growable: false);
  }

  /// Retorna o primeiro horário livre na data selecionada (ou próxima disponível).
  String? get proximoHorarioDisponivelLabel {
    for (final slot in _slotsForDate(_selectedDate)) {
      if (slot.status == SlotStatus.disponivel) {
        return slot.hora;
      }
    }
    return null;
  }

  /// Alterna instantaneamente o perfil ativo entre Cliente e Prestador.
  void alternarPerfil([UserProfile? perfilEspecifico]) {
    final nextProfile = perfilEspecifico ??
        (_activeProfile == UserProfile.cliente
            ? UserProfile.prestador
            : UserProfile.cliente);
    if (_activeProfile == nextProfile) return;
    _activeProfile = nextProfile;
    notifyListeners();
  }

  /// Ativa ou desativa o modo de visualização de teste com prefixos "Tela X".
  void definirModoVisualizacaoTeste(bool ativo) {
    if (_isTestPreviewMode == ativo) return;
    _isTestPreviewMode = ativo;
    notifyListeners();
  }

  /// Autentica no modo visitante com fricção zero e desativa rótulos de teste.
  void entrarComoVisitante() {
    _isGuest = true;
    _isTestPreviewMode = false;
    _userName = 'Visitante';
    _userEmail = '';
    _activeProfile = UserProfile.cliente;
    notifyListeners();
  }

  /// Autentica com o [email] informado no formulário e opcionalmente define [perfil].
  void autenticarComEmail(String email, {UserProfile? perfil}) {
    final cleanEmail = email.trim();
    final matchedAccount = _findTestAccount(cleanEmail);
    final extractedName = cleanEmail.contains('@')
        ? cleanEmail.split('@').first
        : (cleanEmail.isEmpty ? 'Cliente' : cleanEmail);
    final formattedName = matchedAccount?.nome ??
        (extractedName.isEmpty
            ? 'Cliente'
            : '${extractedName[0].toUpperCase()}${extractedName.substring(1)}');

    _isGuest = false;
    _isTestPreviewMode = false;
    _userEmail = matchedAccount?.email ?? cleanEmail;
    _userName = formattedName;
    if (perfil != null) {
      _activeProfile = perfil;
    } else if (matchedAccount != null) {
      _activeProfile = matchedAccount.perfil;
    }
    notifyListeners();
  }

  /// Valida [email] e [senha] contra as contas de teste ou credencial genérica.
  ///
  /// Retorna `true` quando autenticado com sucesso e garante a desativação do
  /// modo de visualização de teste no fluxo logado.
  bool autenticarComCredenciais(
    String email,
    String senha, {
    UserProfile? perfil,
  }) {
    final cleanEmail = email.trim();
    final matchedAccount = _findTestAccount(cleanEmail);

    if (matchedAccount != null) {
      if (senha != matchedAccount.senha) {
        return false;
      }
      _isGuest = false;
      _isTestPreviewMode = false;
      _userEmail = matchedAccount.email;
      _userName = matchedAccount.nome;
      _activeProfile = perfil ?? matchedAccount.perfil;
      notifyListeners();
      return true;
    }

    if (cleanEmail.isEmpty ||
        !cleanEmail.contains('@') ||
        senha.length < 4) {
      return false;
    }

    autenticarComEmail(cleanEmail, perfil: perfil);
    return true;
  }

  TestAccount? _findTestAccount(String email) {
    final normalized = email.trim().toLowerCase();
    for (final account in contasTeste) {
      if (account.email.toLowerCase() == normalized) {
        return account;
      }
    }
    return null;
  }

  /// Atualiza o filtro textual de busca dos serviços com o valor de [query].
  void atualizarBusca(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  /// Seleciona ou limpa a [categoria] ativa do carrossel.
  void selecionarCategoria(ServiceCategory? categoria) {
    if (_selectedCategory == categoria) return;
    _selectedCategory = categoria;
    notifyListeners();
  }

  /// Define o [servico] escolhido para iniciar o fluxo de agendamento.
  void selecionarServico(ServiceModel servico) {
    _selectedService = servico;
    notifyListeners();
  }

  /// Define a forma de pagamento selecionada no checkout.
  void selecionarMetodoPagamento(String metodo) {
    if (_metodoPagamentoSelecionado == metodo) return;
    _metodoPagamentoSelecionado = metodo;
    notifyListeners();
  }

  void _clearLocksInSlots([String? specificHour]) {
    for (final entry in _slotsByDate.entries) {
      final list = entry.value;
      for (var i = 0; i < list.length; i++) {
        if (list[i].status == SlotStatus.emReservaTemporaria &&
            (specificHour == null || list[i].hora == specificHour)) {
          list[i] = list[i].copyWith(
            status: SlotStatus.disponivel,
            clearReservaExpiraEm: true,
          );
        }
      }
    }
  }

  void _onLockTick(Timer timer) {
    final expiresAt = selectedSlotModel?.reservaExpiraEm;
    if (expiresAt == null) {
      timer.cancel();
      return;
    }
    if (!DateTime.now().isBefore(expiresAt)) {
      expirarReservaTemporaria();
    } else {
      notifyListeners();
    }
  }

  /// Seleciona o [horario] informado aplicando trava temporária de cinco minutos.
  ///
  /// Ignora a operação se o horário não existir ou estiver indisponível.
  void selecionarHorario(String horario) {
    final slots = _slotsForDate(_selectedDate);
    final targetIndex = slots.indexWhere((slot) => slot.hora == horario);
    if (targetIndex == -1 || slots[targetIndex].isIndisponivel) {
      return;
    }

    _lockTimer?.cancel();
    _reservaExpirada = false;
    _expiredSlotHora = null;
    _clearLocksInSlots();

    slots[targetIndex] = slots[targetIndex].copyWith(
      status: SlotStatus.emReservaTemporaria,
      reservaExpiraEm: DateTime.now().add(lockDuration),
    );
    _selectedSlot = horario;
    _lockTimer = Timer.periodic(const Duration(seconds: 1), _onLockTick);
    notifyListeners();
  }

  /// Expira a trava temporária ativa quando o prazo de cinco minutos termina.
  void expirarReservaTemporaria() {
    _lockTimer?.cancel();
    _lockTimer = null;
    final previousHour = _selectedSlot;
    _clearLocksInSlots();
    _selectedSlot = null;
    _expiredSlotHora = previousHour;
    _reservaExpirada = true;
    notifyListeners();
  }

  /// Libera qualquer trava temporária ativa e limpa a seleção de horário.
  void liberarReservaTemporaria([String? horario]) {
    _lockTimer?.cancel();
    _lockTimer = null;
    _clearLocksInSlots(horario);
    if (horario == null || _selectedSlot == horario) {
      _selectedSlot = null;
    }
    _reservaExpirada = false;
    _expiredSlotHora = null;
    notifyListeners();
  }

  /// Atualiza a data escolhida para o atendimento com base em [data].
  void selecionarData(DateTime data) {
    final day = _normalizeDate(data);
    if (_selectedDate == day) return;
    _selectedDate = day;
    liberarReservaTemporaria();
  }

  /// Cria e confirma um novo agendamento ocupando o horário selecionado.
  ///
  /// Utiliza [servico], [clienteNome] e [metodoPagamento] quando informados,
  /// ou os valores ativos no estado. Retorna `null` se não houver horário válido.
  AppointmentModel? confirmarAgendamento({
    ServiceModel? servico,
    String? clienteNome,
    String? metodoPagamento,
  }) {
    final targetService = servico ?? _selectedService ?? _services.first;
    final slotHora = _selectedSlot;
    if (slotHora == null || slotHora.isEmpty) {
      return null;
    }

    final slots = _slotsForDate(_selectedDate);
    final slotIndex = slots.indexWhere((slot) => slot.hora == slotHora);
    if (slotIndex != -1 && slots[slotIndex].isIndisponivel) {
      return null;
    }

    _lockTimer?.cancel();
    _lockTimer = null;
    _reservaExpirada = false;
    _expiredSlotHora = null;

    if (slotIndex != -1) {
      slots[slotIndex] = slots[slotIndex].copyWith(
        status: SlotStatus.ocupado,
        clearReservaExpiraEm: true,
      );
    }

    final resolvedClient = clienteNome ??
        (_isGuest ? 'Visitante' : _userName);
    final resolvedPayment = metodoPagamento ?? _metodoPagamentoSelecionado;

    final newAppointment = AppointmentModel(
      id: 'apt-${DateTime.now().millisecondsSinceEpoch}',
      cliente: resolvedClient,
      prestador: targetService.prestadorNome,
      data: _selectedDate,
      hora: slotHora,
      status: AppointmentStatus.confirmado,
      servicoNome: targetService.nome,
      valor: targetService.preco,
      metodoPagamento: resolvedPayment,
      duracaoMinutos: targetService.duracaoMinutos,
    );

    _appointments.insert(0, newAppointment);
    _ultimoAgendamentoConfirmado = newAppointment;
    _selectedSlot = null;
    notifyListeners();
    return newAppointment;
  }

  /// Altera o status do agendamento [appointmentId] para [novoStatus].
  ///
  /// Quando [novoStatus] for [AppointmentStatus.cancelado], libera o horário
  /// correspondente na data exata do agendamento.
  void alterarStatusAgendamento(
    String appointmentId,
    AppointmentStatus novoStatus,
  ) {
    final index = _appointments.indexWhere((item) => item.id == appointmentId);
    if (index == -1) return;

    final target = _appointments[index];
    _appointments[index] = target.copyWith(status: novoStatus);

    if (novoStatus == AppointmentStatus.cancelado) {
      final targetDate = _normalizeDate(target.data);
      final slots = _slotsByDate[targetDate];
      if (slots != null) {
        final slotIndex = slots.indexWhere((slot) => slot.hora == target.hora);
        if (slotIndex != -1 && slots[slotIndex].status == SlotStatus.ocupado) {
          slots[slotIndex] = slots[slotIndex].copyWith(
            status: SlotStatus.disponivel,
            clearReservaExpiraEm: true,
          );
        }
      }
    }

    notifyListeners();
  }

  /// Registra um aviso contextual exibido no topo da agenda do prestador.
  void setProviderFeedback({
    required String title,
    required String subtitle,
    bool isError = false,
  }) {
    _providerFeedbackTitle = title;
    _providerFeedbackSubtitle = subtitle;
    _providerFeedbackIsError = isError;
    notifyListeners();
  }

  /// Limpa o aviso contextual do painel do prestador.
  void clearProviderFeedback() {
    if (_providerFeedbackTitle == null) return;
    _providerFeedbackTitle = null;
    _providerFeedbackSubtitle = null;
    _providerFeedbackIsError = false;
    notifyListeners();
  }

  /// Prepara o reagendamento rápido em um toque a partir de [referencia].
  ///
  /// Seleciona o serviço equivalente ao agendamento de referência (ou ao
  /// primeiro agendamento disponível), reserva o primeiro horário livre e
  /// retorna `true`. Retorna `false` caso nenhum horário livre esteja disponível.
  bool reagendarEmUmToque([AppointmentModel? referencia]) {
    final targetAppointment = referencia ??
        proximoAgendamento ??
        (_appointments.isNotEmpty ? _appointments.first : null);

    var matchedService = _services.first;
    if (targetAppointment != null) {
      final targetName = targetAppointment.servicoNome.trim().toLowerCase();
      final exactIndex = _services.indexWhere(
        (service) => service.nome.toLowerCase() == targetName,
      );
      if (exactIndex != -1) {
        matchedService = _services[exactIndex];
      } else {
        final partialIndex = _services.indexWhere(
          (service) =>
              service.nome.toLowerCase().contains(targetName) ||
              targetName.contains(service.nome.toLowerCase()) ||
              (service.preco == targetAppointment.valor &&
                  service.prestadorNome == targetAppointment.prestador),
        );
        if (partialIndex != -1) {
          matchedService = _services[partialIndex];
        } else {
          final priceIndex = _services.indexWhere(
            (service) => service.preco == targetAppointment.valor,
          );
          if (priceIndex != -1) {
            matchedService = _services[priceIndex];
          }
        }
      }
    }

    _selectedService = matchedService;

    final slots = _slotsForDate(_selectedDate);
    TimeSlotModel? targetSlot;
    for (final slot in slots) {
      if (slot.status == SlotStatus.disponivel) {
        targetSlot = slot;
        break;
      }
    }
    if (targetSlot == null && _selectedSlot != null) {
      for (final slot in slots) {
        if (slot.hora == _selectedSlot && slot.isDisponivelParaClique) {
          targetSlot = slot;
          break;
        }
      }
    }

    if (targetSlot == null) {
      notifyListeners();
      return false;
    }

    selecionarHorario(targetSlot.hora);
    return true;
  }

  /// Atualiza as políticas operacionais do prestador em memória.
  void atualizarRegrasPrestador({
    int? janelaHoras,
    int? toleranciaMinutos,
    Set<String>? diasFuncionamento,
    String? horarioExpediente,
  }) {
    var changed = false;
    if (janelaHoras != null &&
        janelaHoras >= 0 &&
        janelaHoras != _janelaCancelamentoHoras) {
      _janelaCancelamentoHoras = janelaHoras;
      changed = true;
    }
    if (toleranciaMinutos != null &&
        toleranciaMinutos >= 0 &&
        toleranciaMinutos != _toleranciaAtrasoMinutos) {
      _toleranciaAtrasoMinutos = toleranciaMinutos;
      changed = true;
    }
    if (diasFuncionamento != null &&
        diasFuncionamento.isNotEmpty &&
        !_setsEqual(_diasFuncionamento, diasFuncionamento)) {
      _diasFuncionamento
        ..clear()
        ..addAll(diasFuncionamento);
      changed = true;
    }
    if (horarioExpediente != null &&
        horarioExpediente.isNotEmpty &&
        horarioExpediente != _horarioExpediente) {
      _horarioExpediente = horarioExpediente;
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }

  bool _setsEqual(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  /// Registra a avaliação em [estrelas] e o [comentario] para [appointmentId].
  void registrarAvaliacao(
    String appointmentId,
    int estrelas,
    String comentario,
  ) {
    final index = _appointments.indexWhere((item) => item.id == appointmentId);
    if (index == -1) return;

    final clampedStars = estrelas.clamp(1, 5);
    _appointments[index] = _appointments[index].copyWith(
      avaliacaoEstrelas: clampedStars,
      comentarioAvaliacao: comentario.trim(),
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    super.dispose();
  }
}

/// Provedor reativo nativo no topo da árvore de widgets para o [AppState].
///
/// Funciona com a semântica de atualização seletiva via `InheritedNotifier`
/// sem dependências externas.
class AppStateScope extends InheritedNotifier<AppState> {
  /// Cria um escopo que expõe [notifier] para toda a subárvore [child].
  const AppStateScope({
    super.key,
    required AppState notifier,
    required super.child,
  }) : super(notifier: notifier);

  /// Obtém o [AppState] em [context] e inscreve o widget para reconstrução reativa.
  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope não encontrado na árvore de widgets.');
    return scope!.notifier!;
  }

  /// Obtém o [AppState] em [context] sem inscrever o widget para reconstruções.
  static AppState read(BuildContext context) {
    final element =
        context.getElementForInheritedWidgetOfExactType<AppStateScope>();
    final scope = element?.widget as AppStateScope?;
    assert(scope != null, 'AppStateScope não encontrado na árvore de widgets.');
    return scope!.notifier!;
  }
}

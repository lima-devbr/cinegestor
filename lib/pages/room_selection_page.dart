import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/room_controller.dart';
import '../controllers/auth_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/room.dart';
import '../models/app_user.dart';
import '../widgets/apple_surfaces.dart';
import '../widgets/quick_issue_dialog.dart';
import '../widgets/common_sectors_sheet.dart';
import '../services/app_update_service.dart';
import 'user_management_page.dart';

class RoomSelectionPage extends StatefulWidget {
  final RoomController roomController;

  const RoomSelectionPage({super.key, required this.roomController});

  @override
  State<RoomSelectionPage> createState() => _RoomSelectionPageState();
}

class _RoomSelectionPageState extends State<RoomSelectionPage> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRooms();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = Provider.of<AuthController>(context, listen: false);
      if (auth.currentUser?.mustChangePassword ?? false) {
        showChangeOwnPasswordDialog(context, isMandatoryFirstAccess: true);
      }

      // Verifica silenciosamente se há nova versão cadastrada no Firebase
      final updateInfo = await AppUpdateService.checkForUpdate();
      if (updateInfo != null && mounted) {
        AppUpdateService.showUpdateDialog(context, updateInfo);
      }
    });
  }

  void _showCinemaSwitcherDialog(
    BuildContext context,
    AuthController authController,
  ) {
    final currentCinemaId = authController.currentUser?.cinemaId ?? '2159';
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Selecionar Unidade da Rede'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: CinemaUnit.availableCinemas.map((unit) {
                final isSelected = unit.id == currentCinemaId;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Icon(
                    Icons.theaters_rounded,
                    color: isSelected
                        ? AppleColors.accentBlue
                        : AppleColors.textSecondary,
                  ),
                  title: Text(
                    unit.name,
                    style: TextStyle(
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppleColors.accentBlue
                          : AppleColors.textPrimary,
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: AppleColors.accentBlue,
                        )
                      : null,
                  onTap: () async {
                    Navigator.pop(ctx);
                    await authController.switchActiveCinema(unit.id, unit.name);
                    await widget.roomController.loadRooms(cinemaId: unit.id);
                    if (context.mounted) {
                      showTopNotice(
                        context,
                        'Unidade alterada para ${unit.name}',
                      );
                    }
                  },
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Future<void> _loadRooms() async {
    try {
      final authController =
          Provider.of<AuthController>(context, listen: false);
      final userCinemaId = authController.currentUser?.cinemaId;
      await widget.roomController.loadRooms(cinemaId: userCinemaId);

      if (mounted) {
        setState(() {
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Erro ao carregar salas: $e';
        });
      }
    }
  }

  void _onRoomTap(Room room) {
    Navigator.pushNamed(
      context,
      '/maintenance',
      arguments: {
        'roomId': room.id,
        'room': room,
      },
    );
  }

  Widget _buildSyncStatusBanner(RoomController roomController) {
    final syncError = roomController.lastSyncError;
    final hasPending = roomController.hasPendingSync;
    final isOfflineCache = roomController.isFromCache;

    if (syncError == null && !hasPending && !isOfflineCache) {
      return const SizedBox.shrink();
    }

    late final Color accentColor;
    late final IconData icon;
    late final String message;

    if (syncError != null) {
      accentColor = AppleColors.systemRed;
      icon = Icons.sync_problem_rounded;
      message = syncError;
    } else if (hasPending) {
      final count = roomController.pendingSyncCount;
      accentColor = AppleColors.systemAmber;
      icon = Icons.cloud_upload_outlined;
      message = isOfflineCache
          ? '$count alteração${count > 1 ? "ões" : ""} salva${count > 1 ? "s" : ""} localmente • aguardando conexão'
          : 'Sincronizando $count alteração${count > 1 ? "ões" : ""} com a nuvem...';
    } else {
      accentColor = AppleColors.textSecondary;
      icon = Icons.cloud_off_rounded;
      message = 'Modo offline • exibindo dados salvos no aparelho';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppleGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        borderRadius: 12,
        borderColor: accentColor.withValues(alpha: 0.35),
        child: Row(
          children: [
            Icon(icon, size: 17, color: accentColor),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: syncError != null
                      ? accentColor
                      : AppleColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (syncError != null)
              InkWell(
                onTap: roomController.clearSyncError,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppleColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Faixa única e compacta de métricas no topo (3 colunas lado a lado)
  /// Poltronas com defeitos usuais (Capas, s/ Número, PC-E/D, S/Mola, Arremate)
  /// continuam Operacionais; apenas Encosto Solto e Assento Solto interditam a cadeira.
  Widget _buildCompactMetricsStrip(
    List<Room> rooms,
    RoomController roomController,
  ) {
    final totalSeats = rooms.fold<int>(0, (sum, r) => sum + r.totalSeats);
    final activeIssues =
        roomController.issues.where((i) => i.isActive).toList();
    final stagingCount = roomController.getStagingIssues().length;

    final seatIssues = activeIssues.where((i) => i.isSeatIssue).toList();
    final nonSeatIssuesCount = activeIssues.length - seatIssues.length;

    final blockingSeatsCount = seatIssues
        .where((i) => i.isBlockingSeat)
        .map((i) => '${i.roomId}_${i.seatId}')
        .toSet()
        .length;
    final affectedSeatsCount =
        seatIssues.map((i) => '${i.roomId}_${i.seatId}').toSet().length;

    final operationalSeats =
        (totalSeats - blockingSeatsCount).clamp(0, totalSeats);
    final operationalPercent = totalSeats > 0
        ? ((operationalSeats / totalSeats) * 100).toStringAsFixed(1)
        : '100.0';

    final String pendenciasSub = nonSeatIssuesCount > 0
        ? '$affectedSeatsCount poltrona(s) • $nonSeatIssuesCount geral'
        : '$affectedSeatsCount poltrona(s)';

    return AppleGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      borderRadius: 16,
      child: Row(
        children: [
          Expanded(
            child: _buildCompactMetricItem(
              label: 'OPERACIONAL',
              value: '$operationalPercent%',
              sub: blockingSeatsCount > 0
                  ? '$blockingSeatsCount interditada(s)'
                  : '$operationalSeats/$totalSeats lug.',
              color: blockingSeatsCount > 0
                  ? AppleColors.systemOrange
                  : AppleColors.systemGreen,
            ),
          ),
          Container(width: 1, height: 34, color: AppleColors.glassBorder),
          Expanded(
            child: InkWell(
              onTap: () => Navigator.pushNamed(context, '/defects'),
              borderRadius: BorderRadius.circular(8),
              child: _buildCompactMetricItem(
                label: 'PENDÊNCIAS',
                value: '${activeIssues.length}',
                sub: pendenciasSub,
                color: activeIssues.isNotEmpty
                    ? (blockingSeatsCount > 0
                        ? AppleColors.systemRed
                        : AppleColors.systemOrange)
                    : AppleColors.textSecondary,
              ),
            ),
          ),
          Container(width: 1, height: 34, color: AppleColors.glassBorder),
          Expanded(
            child: InkWell(
              onTap: () => Navigator.pushNamed(context, '/staging'),
              borderRadius: BorderRadius.circular(8),
              child: _buildCompactMetricItem(
                label: 'TRIAGEM',
                value: '$stagingCount',
                sub: stagingCount > 0 ? 'Avaliar agora' : 'Fila limpa',
                color: stagingCount > 0
                    ? AppleColors.systemAmber
                    : AppleColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactMetricItem({
    required String label,
    required String value,
    required String sub,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppleColors.textTertiary,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 1),
        Text(
          sub,
          style: TextStyle(
            color: AppleColors.textSecondary,
            fontSize: 10.5,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  /// Barra limpa de Acesso Rápido (Checklist OS, Triagem, Áreas Comuns e Histórico)
  Widget _buildQuickAccessBar(
    RoomController roomController,
    AppUser? currentUser,
  ) {
    final activeCount = roomController.activeIssues.length;
    final stagingCount = roomController.getStagingIssues().length;
    final commonCount =
        roomController.activeIssues.where((i) => i.isCommonSector).length;
    final showStaging =
        (currentUser?.role.canApproveStaging ?? false) || stagingCount > 0;

    return Row(
      children: [
        Expanded(
          child: _buildQuickAccessButton(
            icon: Icons.checklist_rtl_rounded,
            label: 'Checklist OS',
            badgeCount: activeCount,
            color: AppleColors.accentBlue,
            onTap: () => Navigator.pushNamed(context, '/defects'),
          ),
        ),
        if (showStaging) ...[
          const SizedBox(width: 8),
          Expanded(
            child: _buildQuickAccessButton(
              icon: Icons.pending_actions_rounded,
              label: 'Triagem',
              badgeCount: stagingCount,
              color: AppleColors.systemAmber,
              onTap: () => Navigator.pushNamed(context, '/staging'),
            ),
          ),
        ],
        const SizedBox(width: 8),
        Expanded(
          child: _buildQuickAccessButton(
            icon: Icons.storefront_rounded,
            label: 'Áreas Comuns',
            badgeCount: commonCount,
            color: AppleColors.systemOrange,
            onTap: () => CommonSectorsSheet.show(context, roomController),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildQuickAccessButton(
            icon: Icons.history_rounded,
            label: 'Histórico',
            badgeCount: 0,
            color: AppleColors.textSecondary,
            onTap: () => Navigator.pushNamed(context, '/history'),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAccessButton({
    required IconData icon,
    required String label,
    required int badgeCount,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AppleGlassCard(
      onTap: onTap,
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, size: 22, color: color),
              if (badgeCount > 0)
                Positioned(
                  top: -5,
                  right: -10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppleColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// Item compacto de Sala com Termômetro baseado em % da sala:
  /// - 0% a 5% usuais: Verde
  /// - 5.1% a 12% usuais: Amarelo
  /// - 12.1% a 20% usuais (ou 1-2 interditadas): Laranja
  /// - > 20% usuais (ou 3+ interditadas): Vermelho
  Widget _buildCompactRoomTile({
    required Room room,
    required int usualDefectSeats,
    required int blockingSeats,
    required int stagingCount,
  }) {
    final total = room.totalSeats > 0 ? room.totalSeats : 1;
    final totalAttentionSeats = usualDefectSeats + blockingSeats;
    final attentionPct = (totalAttentionSeats / total) * 100.0;

    final heat = AppleThermometerBar.calculateHeat(
      usualDefectSeats: usualDefectSeats,
      blockingSeats: blockingSeats,
      stagingCount: stagingCount,
      totalSeats: total,
    );
    final thermoColor = AppleThermometerBar.colorForHeat(heat);

    String statusText;
    if (blockingSeats > 0) {
      statusText =
          '$blockingSeats interd. • ${attentionPct.toStringAsFixed(1)}%';
    } else if (usualDefectSeats > 0) {
      statusText =
          '${attentionPct.toStringAsFixed(1)}% atenção ($usualDefectSeats)';
    } else if (stagingCount > 0) {
      statusText = '$stagingCount em triagem';
    } else {
      statusText = '100% OK';
    }

    final operationalInRoom = (total - blockingSeats).clamp(0, total);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppleGlassCard(
        onTap: () => _onRoomTap(room),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        borderRadius: 15,
        borderColor: totalAttentionSeats > 0
            ? thermoColor.withValues(alpha: 0.35)
            : AppleColors.glassBorder,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: thermoColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: thermoColor.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                room.id,
                style: TextStyle(
                  color: thermoColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        room.nome,
                        style: TextStyle(
                          color: AppleColors.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.25,
                        ),
                      ),
                      AppleStatusPill(
                        label: statusText,
                        color: thermoColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    blockingSeats > 0
                        ? '$operationalInRoom/${room.totalSeats} operacionais • $blockingSeats interditada(s)'
                        : '${room.totalSeats} poltronas • ${room.rows.length} fileiras',
                    style: TextStyle(
                      color: AppleColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppleThermometerBar(
                    usualDefectSeats: usualDefectSeats,
                    blockingSeats: blockingSeats,
                    stagingCount: stagingCount,
                    totalSeats: room.totalSeats,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              Icons.chevron_right_rounded,
              color: AppleColors.textTertiary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roomController = Provider.of<RoomController>(context);
    final authController = Provider.of<AuthController>(context);
    final themeController = Provider.of<ThemeController>(context);
    final currentUser = authController.currentUser;

    if (_loading || roomController.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Salas de Cinema')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Salas de Cinema')),
        body: Center(child: Text(_error!)),
      );
    }

    final rooms = roomController.rooms;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          QuickIssueDialog.show(
            context: context,
            roomController: roomController,
          );
        },
        backgroundColor: AppleColors.accentBlue,
        foregroundColor: Colors.white,
        tooltip: 'Novo Chamado',
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      appBar: AppBar(
        title: GestureDetector(
          onTap: (currentUser?.role.canSwitchCinema ?? false)
              ? () => _showCinemaSwitcherDialog(context, authController)
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      currentUser?.cinemaName ?? 'Salas de Cinema',
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (currentUser?.role.canSwitchCinema ?? false) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AppleColors.accentBlue,
                    ),
                  ],
                ],
              ),
              if (currentUser != null)
                Text(
                  '${currentUser.name} • ${currentUser.role.displayName}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppleColors.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Menu da Conta',
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: AppleColors.accentBlue.withValues(alpha: 0.16),
              child: Text(
                (currentUser?.name.isNotEmpty ?? false)
                    ? currentUser!.name.trim()[0].toUpperCase()
                    : 'U',
                style: TextStyle(
                  color: AppleColors.accentBlue,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ),
            onSelected: (value) {
              switch (value) {
                case 'toggle_theme':
                  themeController.toggleTheme();
                  break;
                case 'users':
                  Navigator.pushNamed(context, '/users');
                  break;
                case 'publish_update':
                  AppUpdateService.showPublishUpdateDialog(context);
                  break;
                case 'switch_cinema':
                  _showCinemaSwitcherDialog(context, authController);
                  break;
                case 'change_password':
                  showChangeOwnPasswordDialog(context);
                  break;
                case 'logout':
                  roomController.resetSession();
                  authController.logout(context);
                  break;
              }
            },
            itemBuilder: (context) => [
              if (currentUser?.role.canManageUsers ?? false)
                PopupMenuItem(
                  value: 'users',
                  child: ListTile(
                    leading: Icon(
                      Icons.manage_accounts_rounded,
                      color: AppleColors.accentBlue,
                    ),
                    title: const Text('Gestão de Equipe'),
                  ),
                ),
              if (currentUser?.role == UserRole.admin)
                PopupMenuItem(
                  value: 'publish_update',
                  child: ListTile(
                    leading: Icon(
                      Icons.rocket_launch_rounded,
                      color: AppleColors.systemGreen,
                    ),
                    title: const Text('Publicar Atualização do App'),
                  ),
                ),
              if (currentUser?.role.canSwitchCinema ?? false)
                PopupMenuItem(
                  value: 'switch_cinema',
                  child: ListTile(
                    leading: Icon(
                      Icons.theaters_rounded,
                      color: AppleColors.systemPurple,
                    ),
                    title: const Text('Trocar de Cinema'),
                  ),
                ),
              PopupMenuItem(
                value: 'toggle_theme',
                child: ListTile(
                  leading: Icon(
                    themeController.isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    color: themeController.isDarkMode
                        ? AppleColors.systemAmber
                        : AppleColors.accentIndigo,
                  ),
                  title: Text(
                    themeController.isDarkMode
                        ? 'Ativar Modo Claro'
                        : 'Ativar Modo Escuro',
                  ),
                ),
              ),
              const PopupMenuItem(
                value: 'change_password',
                child: ListTile(
                  leading: Icon(Icons.key_rounded),
                  title: Text('Alterar Minha Senha'),
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  leading: Icon(
                    Icons.logout_rounded,
                    color: AppleColors.systemRed,
                  ),
                  title: const Text('Encerrar Sessão'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
            children: [
              _buildSyncStatusBanner(roomController),
              _buildCompactMetricsStrip(rooms, roomController),
              const SizedBox(height: 12),
              _buildQuickAccessBar(roomController, currentUser),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  'SALAS DA UNIDADE',
                  style: TextStyle(
                    color: AppleColors.textTertiary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              ...rooms.map((room) {
                final roomActiveIssues =
                    roomController.getIssuesByRoom(room.id, onlyActive: true);
                final roomActiveSeatIssues =
                    roomActiveIssues.where((i) => i.isSeatIssue).toList();

                final blockingSeatIds = roomActiveSeatIssues
                    .where((i) => i.isBlockingSeat)
                    .map((i) => i.seatId)
                    .toSet();
                final usualSeatIds = roomActiveSeatIssues
                    .where((i) => !i.isBlockingSeat)
                    .map((i) => i.seatId)
                    .where((seatId) => !blockingSeatIds.contains(seatId))
                    .toSet();
                final roomStagingCount = roomController.issues
                    .where((i) => i.roomId == room.id && i.isStaging)
                    .length;

                return _buildCompactRoomTile(
                  room: room,
                  usualDefectSeats: usualSeatIds.length,
                  blockingSeats: blockingSeatIds.length,
                  stagingCount: roomStagingCount,
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

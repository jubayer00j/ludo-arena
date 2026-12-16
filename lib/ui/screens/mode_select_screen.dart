import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../services/haptics_service.dart';
import '../../services/settings_service.dart';
import '../../services/sound_service.dart';
import '../../theme/arena_theme.dart';
import '../widgets/arena_background.dart';
import '../widgets/arena_route.dart';
import '../widgets/arena_widgets.dart';
import 'game_screen.dart';
import 'home_screen.dart';
import 'snakes_game_screen.dart';

/// Match configuration screen for Ludo (Classic / Quick / Team 2v2) and
/// Snakes & Ladders (10x10). Bots always play at maximum strength — no
/// difficulty tiers to fiddle with.
class ModeSelectScreen extends StatefulWidget {
  const ModeSelectScreen({
    super.key,
    required this.preset,
    required this.settings,
    required this.sound,
    required this.haptics,
  });

  final ModePreset preset;
  final SettingsController settings;
  final SoundService sound;
  final HapticsService haptics;

  @override
  State<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<ModeSelectScreen> {
  late GameModeType _modeType;
  int _playerCount = 4;
  late List<bool> _seatIsHuman;
  late List<String> _seatNames;
  late List<String> _seatAvatars;

  static const _botNames = ['Ares', 'Athena', 'Leonidas', 'Orion'];

  bool get _isSnakes => widget.preset == ModePreset.snakesAndLadders;
  bool get _isTeam2v2 => !_isSnakes && _modeType == GameModeType.team2v2;

  @override
  void initState() {
    super.initState();
    final s = widget.settings.strings;
    _modeType = switch (widget.preset) {
      ModePreset.quickMode => GameModeType.quick,
      ModePreset.team2v2 => GameModeType.team2v2,
      _ => GameModeType.classic,
    };

    final isPassAndPlay = widget.preset == ModePreset.passAndPlay;
    _playerCount = 4;
    _seatIsHuman = isPassAndPlay
        ? [true, true, true, true]
        : [true, false, false, false];

    _seatNames = List<String>.generate(4, (i) {
      final saved = widget.settings.savedSeatName(i);
      if (saved != null && saved.isNotEmpty) return saved;
      if (_seatIsHuman[i]) {
        return i == 0 && !isPassAndPlay
            ? s.youDefaultName
            : s.playerDefaultName(i + 1);
      }
      return _botNames[(i - 1).clamp(0, _botNames.length - 1)];
    });

    _seatAvatars = List<String>.generate(4, (i) {
      return widget.settings.savedSeatAvatar(i, isBot: !_seatIsHuman[i]);
    });
  }

  void _toggleSeatType(int index) {
    widget.haptics.tap();
    widget.sound.playTap();
    final s = widget.settings.strings;
    setState(() {
      final nowHuman = !_seatIsHuman[index];
      _seatIsHuman[index] = nowHuman;
      if (nowHuman) {
        if (_botNames.contains(_seatNames[index])) {
          _seatNames[index] = widget.settings.savedSeatName(index) ??
              (index == 0 ? s.youDefaultName : s.playerDefaultName(index + 1));
        }
      } else {
        if (_seatNames[index] == s.playerDefaultName(index + 1) ||
            _seatNames[index] == s.youDefaultName) {
          _seatNames[index] = _botNames[index % _botNames.length];
        }
      }
    });
  }

  Future<void> _editPlayerProfile(
    int index,
    PlayerColorPalette color,
  ) async {
    widget.haptics.tap();
    widget.sound.playTap();
    final result = await showModalBottomSheet<({String name, String avatar})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditPlayerSheet(
        initialName: _seatNames[index],
        initialAvatar: _seatAvatars[index],
        color: color,
        settings: widget.settings,
        haptics: widget.haptics,
      ),
    );

    if (result != null && mounted) {
      final cleanName = result.name.trim();
      final finalName = cleanName.isEmpty ? _seatNames[index] : cleanName;
      setState(() {
        _seatNames[index] = finalName;
        _seatAvatars[index] = result.avatar;
      });
      await widget.settings.saveSeatProfile(
        index,
        name: finalName,
        avatar: result.avatar,
      );
    }
  }

  void _startMatch() {
    widget.haptics.tap();
    widget.sound.playTap();
    final board = BoardConfig.standard4Player;
    final effectiveCount = _isTeam2v2 ? 4 : _playerCount;
    final slotIndices = board.defaultSlotIndicesForPlayerCount(effectiveCount);
    final s = widget.settings.strings;

    final players = <PlayerConfig>[];
    for (var i = 0; i < slotIndices.length; i++) {
      final slotIdx = slotIndices[i];
      final isHuman = _seatIsHuman[i];
      final rawName = _seatNames[i].trim();
      final fallbackName = isHuman
          ? (i == 0 ? s.youDefaultName : s.playerDefaultName(i + 1))
          : _botNames[i % _botNames.length];

      players.add(
        PlayerConfig(
          id: 'player_$i',
          slotIndex: slotIdx,
          name: rawName.isEmpty ? fallbackName : rawName,
          type: isHuman ? PlayerType.human : PlayerType.bot,
          color: board.slot(slotIdx).color,
          avatar: _seatAvatars[i],
          teamId: _isTeam2v2 ? (slotIdx % 2) : null,
        ),
      );
    }

    if (_isSnakes) {
      Navigator.of(context).push(
        ArenaPageRoute<void>(
          builder: (_) => SnakesGameScreen(
            players: players,
            settings: widget.settings,
            sound: widget.sound,
            haptics: widget.haptics,
          ),
        ),
      );
      return;
    }

    final modeConfig = switch (_modeType) {
      GameModeType.quick => const GameModeConfig.quick(),
      GameModeType.team2v2 => const GameModeConfig.team2v2(),
      GameModeType.classic => const GameModeConfig.classic(),
    };

    final matchConfig = MatchConfig(
      boardConfig: board,
      modeConfig: modeConfig,
      players: players,
    );

    Navigator.of(context).push(
      ArenaPageRoute<void>(
        builder: (_) => GameScreen(
          matchConfig: matchConfig,
          settings: widget.settings,
          sound: widget.sound,
          haptics: widget.haptics,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final s = widget.settings.strings;
        final board = BoardConfig.standard4Player;
        final effectiveCount = _isTeam2v2 ? 4 : _playerCount;
        final activeSlots =
            board.defaultSlotIndicesForPlayerCount(effectiveCount);

        return Scaffold(
          appBar: AppBar(
            title: Text(_isSnakes ? s.snakesSetup : s.matchSetup),
          ),
          body: ArenaBackground(
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      children: [
                        // 1) Ruleset selector for Ludo: Classic / Quick / Team 2v2.
                        if (!_isSnakes) ...[
                          _SectionTitle(s.ruleset),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _ChoiceTile(
                                  title: s.classic,
                                  subtitle: s.classicDesc,
                                  icon: Icons.castle_rounded,
                                  selected: _modeType == GameModeType.classic,
                                  onTap: () {
                                    widget.haptics.tap();
                                    widget.sound.playTap();
                                    setState(
                                      () => _modeType = GameModeType.classic,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ChoiceTile(
                                  title: s.quick,
                                  subtitle: s.quickDesc,
                                  icon: Icons.bolt_rounded,
                                  selected: _modeType == GameModeType.quick,
                                  onTap: () {
                                    widget.haptics.tap();
                                    widget.sound.playTap();
                                    setState(
                                      () => _modeType = GameModeType.quick,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ChoiceTile(
                                  title: s.team2v2,
                                  subtitle: s.team2v2Desc,
                                  icon: Icons.shield_rounded,
                                  selected: _modeType == GameModeType.team2v2,
                                  onTap: () {
                                    widget.haptics.tap();
                                    widget.sound.playTap();
                                    setState(() {
                                      _modeType = GameModeType.team2v2;
                                      _playerCount = 4;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                        ],

                        // 2) Player count selector (hidden in Team 2v2 which is always 4P).
                        if (!_isTeam2v2) ...[
                          _SectionTitle(s.playersCount),
                          const SizedBox(height: 8),
                          Row(
                            children: [2, 3, 4].map((count) {
                              final selected = _playerCount == count;
                              return Expanded(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () {
                                      widget.haptics.tap();
                                      widget.sound.playTap();
                                      setState(() => _playerCount = count);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: selected
                                            ? const LinearGradient(
                                                colors: [
                                                  ArenaColors.goldLight,
                                                  ArenaColors.gold,
                                                ],
                                              )
                                            : null,
                                        color: selected
                                            ? null
                                            : ArenaColors.navySurface,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: selected
                                              ? ArenaColors.goldLight
                                              : ArenaColors.gold
                                                  .withValues(alpha: 0.28),
                                        ),
                                      ),
                                      child: Text(
                                        '$count P',
                                        style: TextStyle(
                                          color: selected
                                              ? ArenaColors.navyDeep
                                              : ArenaColors.textPrimary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 18),
                        ],

                        // Team 2v2 partner explainer pill.
                        if (_isTeam2v2) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: ArenaColors.navySurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: ArenaColors.gold.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _TeamChip(
                                      label: s.teamGoldShort,
                                      accent: ArenaColors.gold,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        s.teamGold,
                                        style: const TextStyle(
                                          color: ArenaColors.textPrimary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    _TeamChip(
                                      label: s.teamAzureShort,
                                      accent: ArenaColors.blue,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        s.teamAzure,
                                        style: const TextStyle(
                                          color: ArenaColors.textPrimary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // 3) Per-seat configuration (Tap to edit name & avatar, toggle Human/Bot).
                        _SectionTitle(s.seats),
                        const SizedBox(height: 8),
                        ...List.generate(effectiveCount, (i) {
                          final slotIdx = activeSlots[i];
                          final slotColor = board.slot(slotIdx).color;
                          final isHuman = _seatIsHuman[i];
                          final teamTag = _isTeam2v2
                              ? (slotIdx % 2 == 0
                                  ? s.teamGoldShort
                                  : s.teamAzureShort)
                              : null;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () => _editPlayerProfile(i, slotColor),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF1B3B66),
                                      ArenaColors.navySurface,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: Color(slotColor.primaryHex)
                                        .withValues(alpha: 0.55),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          center: const Alignment(-0.3, -0.3),
                                          colors: [
                                            Color(slotColor.lightHex),
                                            Color(slotColor.primaryHex),
                                            Color(slotColor.darkHex),
                                          ],
                                        ),
                                        border: Border.all(
                                          color: ArenaColors.gold,
                                          width: 1.6,
                                        ),
                                      ),
                                      child: Text(
                                        _seatAvatars[i],
                                        style: const TextStyle(fontSize: 19),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Row(
                                        children: [
                                          if (teamTag != null) ...[
                                            _TeamChip(
                                              label: teamTag,
                                              accent: slotIdx % 2 == 0
                                                  ? ArenaColors.gold
                                                  : ArenaColors.blue,
                                            ),
                                            const SizedBox(width: 7),
                                          ],
                                          Flexible(
                                            child: Text(
                                              _seatNames[i],
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: ArenaColors.textPrimary,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Icon(
                                            Icons.edit_rounded,
                                            size: 14,
                                            color: ArenaColors.gold
                                                .withValues(alpha: 0.78),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () => _toggleSeatType(i),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isHuman
                                              ? ArenaColors.gold
                                                  .withValues(alpha: 0.18)
                                              : ArenaColors.navyElevated,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: isHuman
                                                ? ArenaColors.gold
                                                : ArenaColors.navyBorder,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              isHuman
                                                  ? Icons.person_rounded
                                                  : Icons.smart_toy_rounded,
                                              size: 15,
                                              color: isHuman
                                                  ? ArenaColors.goldLight
                                                  : ArenaColors.textMuted,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              isHuman ? s.human : s.bot,
                                              style: TextStyle(
                                                color: isHuman
                                                    ? ArenaColors.goldLight
                                                    : ArenaColors.textPrimary,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),

                  // Glossy gold Start Match CTA.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                    child: ArenaGlossButton(
                      label: s.startMatch,
                      icon: Icons.play_arrow_rounded,
                      onPressed: _startMatch,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TeamChip extends StatelessWidget {
  const _TeamChip({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: accent, width: 1.0),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: accent == ArenaColors.gold
              ? ArenaColors.goldLight
              : Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: ArenaColors.gold,
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF244D85), ArenaColors.navyElevated],
                )
              : null,
          color: selected ? null : ArenaColors.navySurface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected
                ? ArenaColors.goldLight
                : ArenaColors.gold.withValues(alpha: 0.22),
            width: selected ? 2.0 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: selected ? ArenaColors.goldLight : ArenaColors.textMuted,
              size: 20,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected
                    ? ArenaColors.goldLight
                    : ArenaColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: ArenaColors.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditPlayerSheet extends StatefulWidget {
  const _EditPlayerSheet({
    required this.initialName,
    required this.initialAvatar,
    required this.color,
    required this.settings,
    required this.haptics,
  });

  final String initialName;
  final String initialAvatar;
  final PlayerColorPalette color;
  final SettingsController settings;
  final HapticsService haptics;

  @override
  State<_EditPlayerSheet> createState() => _EditPlayerSheetState();
}

class _EditPlayerSheetState extends State<_EditPlayerSheet> {
  late final TextEditingController _nameCtrl;
  late String _selectedAvatar;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _selectedAvatar = widget.initialAvatar;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings.strings;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      decoration: const BoxDecoration(
        color: ArenaColors.navyBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: ArenaColors.gold, width: 1.6),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ArenaColors.gold.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Color(widget.color.lightHex),
                          Color(widget.color.primaryHex),
                          Color(widget.color.darkHex),
                        ],
                      ),
                      border: Border.all(
                        color: ArenaColors.goldLight,
                        width: 2.0,
                      ),
                    ),
                    child: Text(
                      _selectedAvatar,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    s.editPlayer,
                    style: const TextStyle(
                      color: ArenaColors.goldLight,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameCtrl,
                maxLength: 14,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(
                  color: ArenaColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: s.playerNameLabel,
                  labelStyle: const TextStyle(color: ArenaColors.textMuted),
                  counterText: '',
                  filled: true,
                  fillColor: ArenaColors.navySurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: ArenaColors.gold.withValues(alpha: 0.35),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: ArenaColors.gold.withValues(alpha: 0.35),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: ArenaColors.gold,
                      width: 1.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                s.pickAvatar.toUpperCase(),
                style: const TextStyle(
                  color: ArenaColors.gold,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ArenaAvatars.all.map((av) {
                  final isPicked = av == _selectedAvatar;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      widget.haptics.tap();
                      setState(() => _selectedAvatar = av);
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isPicked
                            ? ArenaColors.gold.withValues(alpha: 0.25)
                            : ArenaColors.navySurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isPicked
                              ? ArenaColors.goldLight
                              : ArenaColors.navyBorder,
                          width: isPicked ? 1.8 : 1.0,
                        ),
                      ),
                      child: Text(av, style: const TextStyle(fontSize: 21)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(s.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(
                        (name: _nameCtrl.text, avatar: _selectedAvatar),
                      ),
                      child: Text(s.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

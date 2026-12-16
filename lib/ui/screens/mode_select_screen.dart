import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../services/haptics_service.dart';
import '../../services/settings_service.dart';
import '../../services/sound_service.dart';
import '../../theme/arena_theme.dart';
import 'game_screen.dart';
import 'home_screen.dart';

/// Match configuration screen supporting Vs AI Bots, Pass & Play (2-4 humans),
/// Quick Mode, AI difficulty (Easy/Medium/Hard), and per-seat Human/Bot customization.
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
  PlayerType _botDifficulty = PlayerType.botMedium;
  late List<bool> _seatIsHuman;
  late List<TextEditingController> _nameControllers;

  static const _botNames = ['Ares', 'Athena', 'Leonidas', 'Orion'];

  @override
  void initState() {
    super.initState();
    final s = widget.settings.strings;
    _modeType = widget.preset == ModePreset.quickMode
        ? GameModeType.quick
        : GameModeType.classic;

    if (widget.preset == ModePreset.passAndPlay) {
      _playerCount = 4;
      _seatIsHuman = [true, true, true, true];
      _nameControllers = List.generate(
        4,
        (i) => TextEditingController(text: s.playerDefaultName(i + 1)),
      );
    } else {
      _playerCount = 4;
      _seatIsHuman = [true, false, false, false];
      _nameControllers = [
        TextEditingController(text: s.youDefaultName),
        TextEditingController(text: _botNames[0]),
        TextEditingController(text: _botNames[1]),
        TextEditingController(text: _botNames[2]),
      ];
    }
  }

  @override
  void dispose() {
    for (final c in _nameControllers) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _hasAnyBot {
    for (var i = 0; i < _playerCount; i++) {
      if (!_seatIsHuman[i]) return true;
    }
    return false;
  }

  void _toggleSeatType(int index) {
    widget.haptics.tap();
    final s = widget.settings.strings;
    setState(() {
      final nowHuman = !_seatIsHuman[index];
      _seatIsHuman[index] = nowHuman;
      if (nowHuman) {
        if (_botNames.contains(_nameControllers[index].text.trim())) {
          _nameControllers[index].text =
              index == 0 ? s.youDefaultName : s.playerDefaultName(index + 1);
        }
      } else {
        if (_nameControllers[index].text.trim().isEmpty ||
            _nameControllers[index].text == s.playerDefaultName(index + 1) ||
            _nameControllers[index].text == s.youDefaultName) {
          _nameControllers[index].text = _botNames[index % _botNames.length];
        }
      }
    });
  }

  void _startMatch() {
    widget.haptics.tap();
    widget.sound.playTap();
    final board = BoardConfig.standard4Player;
    final slotIndices = board.defaultSlotIndicesForPlayerCount(_playerCount);
    final s = widget.settings.strings;

    final players = <PlayerConfig>[];
    for (var i = 0; i < slotIndices.length; i++) {
      final slotIdx = slotIndices[i];
      final isHuman = _seatIsHuman[i];
      final rawName = _nameControllers[i].text.trim();
      final fallbackName = isHuman
          ? (i == 0 ? s.youDefaultName : s.playerDefaultName(i + 1))
          : _botNames[i % _botNames.length];

      players.add(
        PlayerConfig(
          id: 'player_$i',
          slotIndex: slotIdx,
          name: rawName.isEmpty ? fallbackName : rawName,
          type: isHuman ? PlayerType.human : _botDifficulty,
          color: board.slot(slotIdx).color,
        ),
      );
    }

    final modeConfig = _modeType == GameModeType.quick
        ? const GameModeConfig.quick()
        : const GameModeConfig.classic();

    final matchConfig = MatchConfig(
      boardConfig: board,
      modeConfig: modeConfig,
      players: players,
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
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
        final activeSlots =
            board.defaultSlotIndicesForPlayerCount(_playerCount);

        return Scaffold(
          appBar: AppBar(title: Text(s.matchSetup)),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      // 1) Ruleset selector: Classic vs Quick.
                      _SectionTitle(s.ruleset),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _ChoiceTile(
                              title: s.classic,
                              subtitle: s.classicDesc,
                              icon: Icons.shield_rounded,
                              selected: _modeType == GameModeType.classic,
                              onTap: () {
                                widget.haptics.tap();
                                setState(
                                  () => _modeType = GameModeType.classic,
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ChoiceTile(
                              title: s.quick,
                              subtitle: s.quickDesc,
                              icon: Icons.bolt_rounded,
                              selected: _modeType == GameModeType.quick,
                              onTap: () {
                                widget.haptics.tap();
                                setState(() => _modeType = GameModeType.quick);
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // 2) Player count selector (2 / 3 / 4).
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
                                  setState(() => _playerCount = count);
                                },
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? ArenaColors.gold
                                        : ArenaColors.navySurface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: selected
                                          ? ArenaColors.goldLight
                                          : ArenaColors.gold
                                              .withValues(alpha: 0.25),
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

                      // 3) AI Difficulty (visible whenever at least 1 seat is a bot).
                      if (_hasAnyBot) ...[
                        const SizedBox(height: 18),
                        _SectionTitle(s.aiDifficulty),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            (PlayerType.botEasy, s.easy),
                            (PlayerType.botMedium, s.medium),
                            (PlayerType.botHard, s.hard),
                          ].map((entry) {
                            final selected = _botDifficulty == entry.$1;
                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    widget.haptics.tap();
                                    setState(() => _botDifficulty = entry.$1);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? ArenaColors.gold
                                          : ArenaColors.navySurface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected
                                            ? ArenaColors.goldLight
                                            : ArenaColors.gold
                                                .withValues(alpha: 0.25),
                                      ),
                                    ),
                                    child: Text(
                                      entry.$2,
                                      style: TextStyle(
                                        color: selected
                                            ? ArenaColors.navyDeep
                                            : ArenaColors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],

                      const SizedBox(height: 18),

                      // 4) Per-seat configuration (Color, Name, Human/Bot toggle).
                      _SectionTitle(s.seats),
                      const SizedBox(height: 8),
                      ...List.generate(_playerCount, (i) {
                        final slotColor = board.slot(activeSlots[i]).color;
                        final isHuman = _seatIsHuman[i];

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: ArenaColors.navySurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Color(slotColor.primaryHex)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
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
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _nameControllers[i],
                                  maxLength: 14,
                                  style: const TextStyle(
                                    color: ArenaColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                  decoration: const InputDecoration(
                                    counterText: '',
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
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
                                    borderRadius: BorderRadius.circular(20),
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
                        );
                      }),
                    ],
                  ),
                ),

                // Start Match CTA.
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _startMatch,
                      icon: const Icon(Icons.play_arrow_rounded, size: 26),
                      label: Text(s.startMatch),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
        fontSize: 12,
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
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? ArenaColors.navyElevated : ArenaColors.navySurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? ArenaColors.gold
                : ArenaColors.gold.withValues(alpha: 0.2),
            width: selected ? 2.0 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: selected ? ArenaColors.gold : ArenaColors.textMuted,
              size: 22,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: selected
                    ? ArenaColors.goldLight
                    : ArenaColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                color: ArenaColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

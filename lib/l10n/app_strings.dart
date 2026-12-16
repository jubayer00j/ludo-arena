/// Supported UI languages for Ludo Arena.
enum AppLanguage {
  en,
  bn;

  String get code => name;
  String get nativeLabel => this == AppLanguage.en ? 'English' : 'বাংলা';

  static AppLanguage fromCode(String? code) =>
      code == 'bn' ? AppLanguage.bn : AppLanguage.en;
}

/// Offline English & Bangla localization strings for Ludo Arena.
class AppStrings {
  const AppStrings._(this.lang);

  final AppLanguage lang;

  static AppStrings of(AppLanguage lang) => AppStrings._(lang);

  bool get _bn => lang == AppLanguage.bn;

  String get appTitle => _bn ? 'লুডো অ্যারেনা' : 'LUDO ARENA';
  String get tagline => _bn
      ? '১/৬ ন্যায্য ডাইস • স্মার্ট বট • সম্পূর্ণ অফলাইন'
      : 'True 1/6 Fair Dice • Smart AI • 100% Offline';

  // Home screen modes
  String get vsBotsTitle => _bn ? 'কম্পিউটারের সাথে খেলুন' : 'Play vs Computer';
  String get vsBotsSubtitle => _bn
      ? '১ জন খেলোয়াড় বনাম ৩ শক্তিশালী বট'
      : '1 Human vs 3 Strong AI Bots';
  String get passAndPlayTitle => _bn ? 'পাস অ্যান্ড প্লে' : 'Pass & Play';
  String get passAndPlaySubtitle => _bn
      ? 'এক ফোনে ২–৪ জন বন্ধু একসাথে'
      : '2–4 Humans on one phone';
  String get teamModeTitle => _bn ? 'টিম মোড (২ বনাম ২)' : 'Team Mode (2v2)';
  String get teamModeSubtitle => _bn
      ? 'লাল+হলুদ বনাম সবুজ+নীল • সঙ্গীর সাথে জিতুন'
      : 'Red+Yellow vs Green+Blue • Win together';
  String get quickModeTitle => _bn ? 'কুইক মোড' : 'Quick Mode';
  String get quickModeSubtitle => _bn
      ? 'দ্রুত ম্যাচ • ২টি গুটি ঘরে নিলেই জয়'
      : 'Fast match • First 2 tokens home wins';
  String get snakesLaddersTitle => _bn ? 'সাপ-লুডু' : 'Snakes & Ladders';
  String get snakesLaddersSubtitle => _bn
      ? '১০×১০ বোর্ড • মই বেয়ে উঠুন, সাপ এড়িয়ে ১০০-এ পৌঁছান'
      : '10×10 Classic • Climb ladders, dodge snakes to 100';

  String get offlineFairFooter => _bn
      ? 'ক্রিপ্টোগ্রাফিক ১/৬ ন্যায্য ডাইস • বিজ্ঞাপনমুক্ত • অফলাইন'
      : 'Cryptographic 1/6 Fair Dice • Zero Ads • 100% Offline';

  // Mode Select screen & Player Profile Editor
  String get matchSetup => _bn ? 'ম্যাচ সেটআপ' : 'Match Setup';
  String get snakesSetup => _bn ? 'সাপ-লুডু সেটআপ' : 'Snakes & Ladders Setup';
  String get ruleset => _bn ? 'খেলার নিয়ম' : 'Ruleset';
  String get classic => _bn ? 'ক্লাসিক' : 'Classic';
  String get classicDesc => _bn ? '৪টি গুটি ঘরে' : '4 tokens home';
  String get quick => _bn ? 'কুইক' : 'Quick';
  String get quickDesc => _bn ? '১টি বাইরে, ২টিতে জয়' : '1 out, 2 to win';
  String get team2v2 => _bn ? 'টিম ২×২' : 'Team 2v2';
  String get team2v2Desc => _bn ? 'সঙ্গীর সাথে জয়' : 'Opposite partners';
  String get teamGold => _bn ? 'টিম গোল্ড (লাল + হলুদ)' : 'Team Gold (Red + Yellow)';
  String get teamAzure => _bn ? 'টিম অ্যাজুর (সবুজ + নীল)' : 'Team Azure (Green + Blue)';
  String get teamGoldShort => _bn ? 'টিম ১' : 'T1';
  String get teamAzureShort => _bn ? 'টিম ২' : 'T2';
  String get playersCount => _bn ? 'খেলোয়াড় সংখ্যা' : 'Players';
  String get seats =>
      _bn ? 'খেলোয়াড় ও অ্যাভাটার (সম্পাদনায় ট্যাপ করুন)' : 'Players & Avatars (Tap to Edit)';
  String get editPlayer => _bn ? 'খেলোয়াড় সম্পাদনা' : 'Edit Player';
  String get playerNameLabel => _bn ? 'খেলোয়াড়ের নাম' : 'Player Name';
  String get pickAvatar => _bn ? 'অ্যাভাটার বেছে নিন' : 'Choose Avatar';
  String get save => _bn ? 'সংরক্ষণ করুন' : 'Save';
  String get cancel => _bn ? 'বাতিল' : 'Cancel';
  String get human => _bn ? 'মানুষ' : 'Human';
  String get bot => _bn ? 'বট' : 'Bot';
  String get startMatch => _bn ? 'খেলা শুরু করুন' : 'START MATCH';
  String get youDefaultName => _bn ? 'আপনি' : 'You';
  String playerDefaultName(int n) => _bn ? 'খেলোয়াড় $n' : 'Player $n';

  // Game screen turn prompts
  String get roll => _bn ? 'চাল' : 'ROLL';
  String get quickBadge => _bn ? 'কুইক • ২টিতে জয়' : 'QUICK • 2 TO WIN';
  String get classicBadge => _bn ? 'ক্লাসিক লুডো' : 'CLASSIC LUDO';
  String get teamBadge => _bn ? 'টিম মোড ২×২' : 'TEAM 2V2';
  String get snakesBadge => _bn ? 'সাপ-লুডু ১০×১০' : 'SNAKES & LADDERS';
  String get yourTurnBanner =>
      _bn ? 'আপনার চাল — ডাইসে ট্যাপ করুন' : 'Your turn — Tap your dice';
  String turnPromptRoll(String name) =>
      _bn ? '$name — ডাইসে ট্যাপ করুন' : "$name's turn — Tap dice";
  String turnPromptMove(String name) =>
      _bn ? '$name — গুটিতে ট্যাপ করে চাল দিন' : '$name — Tap a glowing token to move';
  String playingForPartner(String player, String partner) => _bn
      ? '$player খেলছে সঙ্গী $partner-এর গুটি!'
      : '$player is playing for partner $partner!';
  String botThinking(String name) =>
      _bn ? '$name ভাবছে...' : '$name is thinking...';
  String extraTurnSix(String name) =>
      _bn ? '$name ৬ পেয়েছে — বাড়তি চাল!' : '$name rolled 6 — Extra turn!';
  String extraTurnCapture(String name) =>
      _bn ? '$name গুটি কেটেছে — বাড়তি চাল!' : '$name captured! Bonus turn!';
  String extraTurnHome(String name) =>
      _bn ? '$name ঘরে পৌঁছেছে — বাড়তি চাল!' : '$name reached home! Bonus turn!';
  String tripleSixCancelled(String name) => _bn
      ? '$name পরপর তিনটি ৬ — চাল বাতিল!'
      : '$name rolled three 6s — Turn cancelled!';
  String noLegalMoves(String name) =>
      _bn ? '$name — কোনো বৈধ চাল নেই' : '$name — No legal moves';

  // Snakes & Ladders specific prompts
  String climbedLadder(String name, int from, int to) =>
      _bn ? '$name মই বেয়ে $from → $to!' : '$name climbed ladder $from → $to!';
  String bittenBySnake(String name, int from, int to) =>
      _bn ? '$name সাপে কামড়ে $from → $to!' : '$name slid down snake $from → $to!';
  String overshotHundred(String name, int need) =>
      _bn ? '$name — ১০০-এর জন্য ঠিক $need লাগবে' : '$name needs exact $need to finish!';
  String get laddersShort => _bn ? 'মই' : 'Ladders';
  String get snakesShort => _bn ? 'সাপ' : 'Snakes';
  String squareLabel(int sq) => _bn ? 'ঘর $sq' : 'Sq $sq';

  // Quick Chat & Emojis
  String get chatTitle => _bn ? 'কুইক চ্যাট ও ইমোজি' : 'Quick Chat & Emojis';
  String get quickPhrases => _bn ? 'কুইক বার্তা' : 'Quick Phrases';
  String get emojisTitle => _bn ? 'ইমোজি' : 'Reactions';

  List<String> get chatPhrases => _bn
      ? const [
          'শুভকামনা!',
          'দারুণ চাল!',
          'ওহ না!',
          'তাড়াতাড়ি করুন!',
          'চমৎকার খেলেছেন!',
          'হাহা!',
        ]
      : const [
          'Good luck!',
          'Nice move!',
          'Oh no!',
          'Hurry up!',
          'Well played!',
          'Haha!',
        ];

  static const List<String> chatEmojis = [
    '😂',
    '😎',
    '😱',
    '🔥',
    '😤',
    '🥳',
    '😈',
    '😭',
    '👏',
    '🤯',
    '🫡',
    '💀',
  ];

  // Fairness / Dice History
  String get fairnessTitle => _bn ? 'ন্যায্য ডাইস যাচাই' : 'Fair Dice Verification';
  String get fairnessSubtitle => _bn
      ? 'সবার জন্য ঠিক ১/৬ সম্ভাবনা • শূন্য পক্ষপাত'
      : 'Exact 1/6 probability for humans & bots • Unrigged';
  String get distributionTitle => _bn ? 'মোট ফলাফলের বিন্যাস' : 'Overall Roll Distribution';
  String get perPlayerStatsTitle =>
      _bn ? 'প্রতি খেলোয়াড়ের ফলাফল (১–৬)' : 'Per-Player Counts (Faces 1–6)';
  String get recentRollsTitle => _bn ? 'সাম্প্রতিক চালসমূহ' : 'Recent Rolls';
  String get noRollsYet => _bn ? 'এখনও কোনো চাল হয়নি' : 'No rolls recorded yet';
  String get tripleSixTag => _bn ? '৩×৬ বাতিল' : '3×6 CANCELLED';

  // Pause & Win podium dialogs
  String get paused => _bn ? 'খেলা বিরতি' : 'Game Paused';
  String get resume => _bn ? 'চালিয়ে যান' : 'Resume';
  String get restart => _bn ? 'নতুন করে শুরু' : 'Restart Match';
  String get quitHome => _bn ? 'হোম স্ক্রিনে ফিরুন' : 'Quit to Home';
  String get victory => _bn ? 'বিজয়ী!' : 'CHAMPION!';
  String get teamVictory => _bn ? 'টিম বিজয়ী!' : 'TEAM VICTORY!';
  String winnerBanner(String name) =>
      _bn ? '$name ম্যাচ জিতেছে!' : '$name wins the Arena!';
  String teamWinnerBanner(int teamId) => teamId == 0
      ? (_bn ? 'টিম গোল্ড (লাল + হলুদ) জয়ী!' : 'Team Gold (Red + Yellow) Wins!')
      : (_bn ? 'টিম অ্যাজুর (সবুজ + নীল) জয়ী!' : 'Team Azure (Green + Blue) Wins!');
  String get podiumRankings => _bn ? 'ফলাফল তালিকা' : 'Final Standings';
  String get rematch => _bn ? 'রিম্যাচ খেলুন' : 'Rematch';
  String get home => _bn ? 'হোম' : 'Home';
  String get viewFairness => _bn ? 'ডাইস ন্যায্যতা যাচাই' : 'Verify Dice Fairness';
  String get capturesShort => _bn ? 'কাটা' : 'Captures';
  String get sixesShort => _bn ? '৬' : '6s';
  String get rollsShort => _bn ? 'চাল' : 'Rolls';

  // Settings
  String get settings => _bn ? 'সেটিংস' : 'Settings';
  String get soundEffects => _bn ? 'সাউন্ড ইফেক্ট (SFX)' : 'Sound Effects (SFX)';
  String get soundEffectsDesc => _bn
      ? 'ডাইস, গুটি চলাচল, কাটা ও জয়ের শব্দ'
      : 'Dice rattle, token hop ticks, captures & fanfare';
  String get backgroundMusic => _bn ? 'ব্যাকগ্রাউন্ড মিউজিক' : 'Background Music';
  String get backgroundMusicDesc => _bn
      ? 'মৃদু অফলাইন অ্যারেনা মিউজিক লুপ'
      : 'Light ambient offline arena music loop';
  String get vibration => _bn ? 'ভাইব্রেশন (হ্যাপটিক্স)' : 'Vibration';
  String get vibrationDesc => _bn
      ? 'ডাইস চাল ও গুটি কাটার স্পর্শ অনুভূতি'
      : 'Tactile feedback on rolls, captures & finishes';
  String get language => _bn ? 'ভাষা' : 'Language';
  String get languageDesc =>
      _bn ? 'ইংরেজি বা বাংলা বেছে নিন' : 'Choose English or Bangla';
  String get fairnessPromiseTitle =>
      _bn ? 'কেন লুডো অ্যারেনা ১০০% ন্যায্য?' : '100% Fair Dice Guarantee';
  String get fairnessPromiseBody => _bn
      ? 'মানুষ হোক বা বট—প্রতিটি চাল ঠিক ১/৬ সম্ভাবনায় অ্যান্ড্রয়েডের ক্রিপ্টোগ্রাফিক Random.secure() দিয়ে তৈরি হয়। বট কখনোই ডাইসের ফলাফল প্রভাবিত করতে পারে না। খেলার যেকোনো সময় প্রতি খেলোয়াড়ের ১–৬ পরিসংখ্যান যাচাই করুন।'
      : 'Every single roll for both humans and bots has an exact 1/6 probability powered by OS cryptographic Random.secure(). AI never influences dice rolls. Inspect per-player 1–6 roll distributions live at any time.';
}

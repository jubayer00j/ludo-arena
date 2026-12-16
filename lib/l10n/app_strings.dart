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
      ? 'ন্যায্য ডাইস • স্মার্ট বট • সম্পূর্ণ অফলাইন'
      : 'Fair Dice • Smart Bots • 100% Offline';

  // Home screen modes
  String get vsBotsTitle => _bn ? 'বটদের সাথে খেলুন' : 'Play vs AI Bots';
  String get vsBotsSubtitle => _bn
      ? '১ জন খেলোয়াড় বনাম ৩ স্মার্ট বট'
      : '1 Human vs 3 Smart AI Bots';
  String get passAndPlayTitle => _bn ? 'পাস অ্যান্ড প্লে' : 'Pass & Play';
  String get passAndPlaySubtitle => _bn
      ? 'এক ফোনে ২–৪ জন বন্ধু একসাথে'
      : '2–4 Humans on one phone';
  String get quickModeTitle => _bn ? 'কুইক মোড' : 'Quick Mode';
  String get quickModeSubtitle => _bn
      ? 'দ্রুত ম্যাচ • ২টি গুটি ঘরে নিলেই জয়'
      : 'Fast match • First 2 tokens home wins';

  String get offlineFairFooter => _bn
      ? 'ক্রিপ্টোগ্রাফিক ন্যায্য ডাইস • কোনো বিজ্ঞাপন নেই • অফলাইন'
      : 'Cryptographic Fair Dice • Zero Ads • Offline Ready';

  // Mode Select screen & Player Profile Editor
  String get matchSetup => _bn ? 'ম্যাচ সেটআপ' : 'Match Setup';
  String get ruleset => _bn ? 'খেলার নিয়ম' : 'Ruleset';
  String get classic => _bn ? 'ক্লাসিক' : 'Classic';
  String get classicDesc => _bn ? '৪টি গুটি ঘরে' : '4 tokens home';
  String get quick => _bn ? 'কুইক' : 'Quick';
  String get quickDesc => _bn ? '১টি শুরুতে বাইরে, ২টিতে জয়' : '1 out, 2 to win';
  String get playersCount => _bn ? 'খেলোয়াড় সংখ্যা' : 'Players';
  String get aiDifficulty => _bn ? 'বট দক্ষতা' : 'AI Difficulty';
  String get easy => _bn ? 'সহজ' : 'Easy';
  String get medium => _bn ? 'মাঝারি' : 'Medium';
  String get hard => _bn ? 'কঠিন' : 'Hard';
  String get seats => _bn ? 'খেলোয়াড় ও অ্যাভাটার (ট্যাপ করুন)' : 'Players & Avatars (Tap to Edit)';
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
  String get classicBadge => _bn ? 'ক্লাসিক লুডো' : 'CLASSIC';
  String get yourTurnBanner => _bn ? 'আপনার চাল — ডাইসে ট্যাপ করুন' : 'Your turn — Tap your dice';
  String turnPromptRoll(String name) =>
      _bn ? '$name — ডাইসে ট্যাপ করুন' : "$name's turn — Tap dice";
  String turnPromptMove(String name) =>
      _bn ? '$name — গুটি বেছে নিন' : '$name — Choose a token';
  String get confirmMovePrompt =>
      _bn ? 'আবার ট্যাপ করুন বা লক্ষ্যে ট্যাপ করুন' : 'Tap again or tap target to move';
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
  String get fairnessTitle => _bn ? 'ন্যায্য ডাইস ইতিহাস' : 'Fair Dice History';
  String get fairnessSubtitle => _bn
      ? 'শূন্য পক্ষপাত • যাচাইযোগ্য এলোমেলো ফলাফল'
      : 'Zero bias • Verifiable random outcomes';
  String get distributionTitle => _bn ? 'ফলাফলের বিন্যাস' : 'Roll Distribution';
  String get recentRollsTitle => _bn ? 'সাম্প্রতিক চালসমূহ' : 'Recent Rolls';
  String get noRollsYet => _bn ? 'এখনও কোনো চাল হয়নি' : 'No rolls recorded yet';
  String get tripleSixTag => _bn ? '৩×৬ বাতিল' : '3×6 CANCELLED';

  // Pause & Win podium dialogs
  String get paused => _bn ? 'খেলা বিরতি' : 'Game Paused';
  String get resume => _bn ? 'চালিয়ে যান' : 'Resume';
  String get restart => _bn ? 'নতুন করে শুরু' : 'Restart Match';
  String get quitHome => _bn ? 'হোম স্ক্রিনে ফিরুন' : 'Quit to Home';
  String get victory => _bn ? 'বিজয়ী!' : 'CHAMPION!';
  String winnerBanner(String name) =>
      _bn ? '$name ম্যাচ জিতেছে!' : '$name wins the Arena!';
  String get podiumRankings => _bn ? 'ফলাফল তালিকা' : 'Final Standings';
  String get rematch => _bn ? 'রিম্যাচ খেলুন' : 'Rematch';
  String get home => _bn ? 'হোম' : 'Home';
  String get viewFairness => _bn ? 'ডাইস ইতিহাস দেখুন' : 'Verify Dice Fairness';
  String get capturesShort => _bn ? 'কাটা' : 'Captures';
  String get sixesShort => _bn ? '৬ সংখ্যা' : 'Sixes';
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
  String get languageDesc => _bn ? 'ইংরেজি বা বাংলা বেছে নিন' : 'Choose English or Bangla';
  String get fairnessPromiseTitle =>
      _bn ? 'কেন লুডো অ্যারেনা ন্যায্য?' : 'Why Ludo Arena Is Fair';
  String get fairnessPromiseBody => _bn
      ? 'অন্যান্য লুডো অ্যাপের মতো এখানে কোনো সাজানো ডাইস নেই। প্রতিটি চাল অ্যান্ড্রয়েডের ক্রিপ্টোগ্রাফিক Random.secure() দ্বারা তৈরি হয় এবং আপনি খেলার যেকোনো সময় ডাইস ইতিহাস যাচাই করতে পারবেন।'
      : 'Unlike rigged Ludo apps, every roll is generated by Android OS cryptographic Random.secure() with zero bot bias or rubber-banding. Open the live Dice History panel during any match to verify distribution in real time.';
}

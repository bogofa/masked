import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../data/models/coloring_image.dart';
import '../../../data/repositories/coloring_repository.dart';
import '../../../data/services/rate_app_service.dart';
import '../../core/app_theme.dart';
import '../../core/glass_widgets.dart';
import '../gallery/gallery_screen.dart';

enum _QuizMode { trivia, personality }

class _TriviaQuestion {
  const _TriviaQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.emoji,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String emoji;
}

class _PersonalityOption {
  const _PersonalityOption({
    required this.label,
    required this.heroKey,
  });

  final String label;
  final String heroKey; // 'fox' | 'phoenix' | 'dino'
}

class _PersonalityQuestion {
  const _PersonalityQuestion({
    required this.question,
    required this.emoji,
    required this.options,
  });

  final String question;
  final String emoji;
  final List<_PersonalityOption> options;
}

class _HeroProfile {
  const _HeroProfile({
    required this.name,
    required this.title,
    required this.power,
    required this.description,
    required this.imageAsset,
    required this.accentColor,
  });

  final String name;
  final String title;
  final String power;
  final String description;
  final String imageAsset;
  final Color accentColor;
}

const _triviaQuestions = <_TriviaQuestion>[
  _TriviaQuestion(
    emoji: '🎨',
    question: 'Which two colors do you mix to make bright Purple?',
    options: ['Red + Blue', 'Yellow + Green', 'Orange + White', 'Blue + Yellow'],
    correctIndex: 0,
    explanation: 'Red and Blue blend together to make royal Midnight Purple!',
  ),
  _TriviaQuestion(
    emoji: '🦊',
    question: 'What is Starlight Fox famous for during midnight missions?',
    options: [
      'Super-speed leaps across rooftops',
      'Baking giant pancakes',
      'Sleeping all night',
      'Digging underground tunnels',
    ],
    correctIndex: 0,
    explanation: 'Starlight Fox uses agile rooftop leaps and keen night vision!',
  ),
  _TriviaQuestion(
    emoji: '🌙',
    question: 'Which phase of the Moon looks like a glowing full circle?',
    options: ['Crescent Moon', 'Full Moon', 'Half Moon', 'New Moon'],
    correctIndex: 1,
    explanation: 'A Full Moon shines as a bright, complete circle in the night sky.',
  ),
  _TriviaQuestion(
    emoji: '🔥',
    question: 'What color do you get when you mix Red and Yellow paint?',
    options: ['Green', 'Orange', 'Violet', 'Teal'],
    correctIndex: 1,
    explanation: 'Warm Red + sunny Yellow creates bright Hero Orange!',
  ),
  _TriviaQuestion(
    emoji: '🦅',
    question: 'How does Sky Phoenix light up the dark clouds?',
    options: [
      'With a flashlight hat',
      'With shimmering feather-glider wings',
      'With ice skates',
      'With a submarine',
    ],
    correctIndex: 1,
    explanation: 'Sky Phoenix soars high with glowing feather-glider wings!',
  ),
  _TriviaQuestion(
    emoji: '🦖',
    question: 'Which hero has unstoppable shield strength and a mighty stomp?',
    options: [
      'Shadow Dino',
      'Bubble Fish',
      'Sleepy Sloth',
      'Paper Airplane',
    ],
    correctIndex: 0,
    explanation: 'Shadow Dino protects the squad with super shield strength!',
  ),
  _TriviaQuestion(
    emoji: '🌈',
    question: 'How many main colors are in a classic rainbow?',
    options: ['3', '5', '7', '12'],
    correctIndex: 2,
    explanation: 'A classic rainbow has 7 bands: Red, Orange, Yellow, Green, Blue, Indigo, Violet!',
  ),
  _TriviaQuestion(
    emoji: '⭐',
    question: 'What is the best way for the Midnight Heroes to solve a tough puzzle?',
    options: [
      'Working together as a team',
      'Hiding the clues',
      'Running away',
      'Shouting loudly',
    ],
    correctIndex: 0,
    explanation: 'Teamwork makes every Midnight Hero stronger and smarter!',
  ),
];

const _personalityQuestions = <_PersonalityQuestion>[
  _PersonalityQuestion(
    emoji: '🌌',
    question: 'It is midnight and an alarm rings! How do you reach the park first?',
    options: [
      _PersonalityOption(
        label: 'Dash swiftly from rooftop to rooftop',
        heroKey: 'fox',
      ),
      _PersonalityOption(
        label: 'Soar through the starry clouds above',
        heroKey: 'phoenix',
      ),
      _PersonalityOption(
        label: 'Charge straight through with unstoppable power',
        heroKey: 'dino',
      ),
    ],
  ),
  _PersonalityQuestion(
    emoji: '🎨',
    question: 'Pick your favorite hero cape color!',
    options: [
      _PersonalityOption(
        label: 'Electric Blue & Starlight Cyan',
        heroKey: 'fox',
      ),
      _PersonalityOption(
        label: 'Blazing Magenta & Sunset Gold',
        heroKey: 'phoenix',
      ),
      _PersonalityOption(
        label: 'Emerald Green & Cosmic Teal',
        heroKey: 'dino',
      ),
    ],
  ),
  _PersonalityQuestion(
    emoji: '🛠️',
    question: 'Choose one special gadget for your belt:',
    options: [
      _PersonalityOption(
        label: 'Night-Vision Holo Scanner',
        heroKey: 'fox',
      ),
      _PersonalityOption(
        label: 'Solar Feather Jet-Boosters',
        heroKey: 'phoenix',
      ),
      _PersonalityOption(
        label: 'Mega Force-Field Shield',
        heroKey: 'dino',
      ),
    ],
  ),
  _PersonalityQuestion(
    emoji: '🍕',
    question: 'After saving the city, how do you celebrate with friends?',
    options: [
      _PersonalityOption(
        label: 'Play a fast game of hide-and-seek',
        heroKey: 'fox',
      ),
      _PersonalityOption(
        label: 'Draw and paint a giant sky mural',
        heroKey: 'phoenix',
      ),
      _PersonalityOption(
        label: 'Build the tallest block tower ever',
        heroKey: 'dino',
      ),
    ],
  ),
  _PersonalityQuestion(
    emoji: '💫',
    question: 'What is your biggest hero strength?',
    options: [
      _PersonalityOption(
        label: 'Quick thinking and clever plans',
        heroKey: 'fox',
      ),
      _PersonalityOption(
        label: 'Creativity and seeing the big picture',
        heroKey: 'phoenix',
      ),
      _PersonalityOption(
        label: 'Bravery and protecting everyone',
        heroKey: 'dino',
      ),
    ],
  ),
];

const _heroProfiles = <String, _HeroProfile>{
  'fox': _HeroProfile(
    name: 'Starlight Fox',
    title: 'Master of Speed & Clever Plans',
    power: 'Starlight Dash & Night Vision',
    description:
        'You are quick, curious, and always spot the clues nobody else sees. Your agility keeps the whole team one step ahead!',
    imageAsset: 'assets/coloring/classic/hero_fox.png',
    accentColor: AppTheme.neonCyan,
  ),
  'phoenix': _HeroProfile(
    name: 'Sky Phoenix',
    title: 'Guardian of the Starry Skies',
    power: 'Feather Glider & Dawn Spark',
    description:
        'You are creative, bright, and fearless. You lift your friends up and see possibilities from high above the clouds!',
    imageAsset: 'assets/coloring/classic/hero_phoenix.png',
    accentColor: AppTheme.neonMagenta,
  ),
  'dino': _HeroProfile(
    name: 'Shadow Dino',
    title: 'Protector of the Midnight Squad',
    power: 'Titan Shield & Thunder Stomp',
    description:
        'You are loyal, brave, and super strong. When anyone needs help, you are always the first to stand tall!',
    imageAsset: 'assets/coloring/classic/hero_dino.png',
    accentColor: Color(0xFF4ADE80),
  ),
};

class HeroQuizScreen extends StatefulWidget {
  const HeroQuizScreen({super.key, required this.repository});

  final ColoringRepository repository;

  @override
  State<HeroQuizScreen> createState() => _HeroQuizScreenState();
}

class _HeroQuizScreenState extends State<HeroQuizScreen> {
  static const _bestScoreKey = 'midnight_quiz_best_score';

  _QuizMode _mode = _QuizMode.trivia;

  // Trivia state
  int _triviaIndex = 0;
  int _score = 0;
  int _streak = 0;
  int _bestScore = 0;
  int? _selectedOption;
  bool _triviaFinished = false;

  // Personality state
  int _personalityIndex = 0;
  final Map<String, int> _heroVotes = {'fox': 0, 'phoenix': 0, 'dino': 0};
  bool _personalityFinished = false;

  @override
  void initState() {
    super.initState();
    _loadBestScore();
  }

  Future<void> _loadBestScore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final best = prefs.getInt(_bestScoreKey) ?? 0;
      if (mounted) {
        setState(() => _bestScore = best);
      }
    } catch (_) {
      // Ignore storage failures in constrained environments.
    }
  }

  Future<void> _saveBestScore(int candidate) async {
    if (candidate <= _bestScore) return;
    setState(() => _bestScore = candidate);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_bestScoreKey, candidate);
    } catch (_) {
      // Ignore storage failures.
    }
  }

  void _selectTriviaOption(int index) {
    if (_selectedOption != null) return;
    final question = _triviaQuestions[_triviaIndex];
    final isCorrect = index == question.correctIndex;
    setState(() {
      _selectedOption = index;
      if (isCorrect) {
        _score += 10 + (_streak * 2);
        _streak += 1;
      } else {
        _streak = 0;
      }
    });
  }

  void _nextTrivia() {
    if (_triviaIndex + 1 >= _triviaQuestions.length) {
      _saveBestScore(_score);
      setState(() => _triviaFinished = true);
      unawaited(RateAppService.instance.recordPositiveMilestoneAndMaybePrompt());
    } else {
      setState(() {
        _triviaIndex += 1;
        _selectedOption = null;
      });
    }
  }

  void _restartTrivia() {
    setState(() {
      _triviaIndex = 0;
      _score = 0;
      _streak = 0;
      _selectedOption = null;
      _triviaFinished = false;
    });
  }

  void _selectPersonalityOption(String heroKey) {
    _heroVotes[heroKey] = (_heroVotes[heroKey] ?? 0) + 1;
    if (_personalityIndex + 1 >= _personalityQuestions.length) {
      setState(() => _personalityFinished = true);
      unawaited(RateAppService.instance.recordPositiveMilestoneAndMaybePrompt());
    } else {
      setState(() => _personalityIndex += 1);
    }
  }

  void _restartPersonality() {
    setState(() {
      _personalityIndex = 0;
      _heroVotes
        ..['fox'] = 0
        ..['phoenix'] = 0
        ..['dino'] = 0;
      _personalityFinished = false;
    });
  }

  _HeroProfile _winningHero() {
    var bestKey = 'fox';
    var bestVotes = -1;
    for (final entry in _heroVotes.entries) {
      if (entry.value > bestVotes) {
        bestVotes = entry.value;
        bestKey = entry.key;
      }
    }
    return _heroProfiles[bestKey]!;
  }

  String _triviaRankTitle() {
    if (_score >= 100) return 'Grand Midnight Master';
    if (_score >= 65) return 'Starlight Guardian';
    if (_score >= 35) return 'Midnight Cadet';
    return 'Junior Explorer';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StudioBackdrop(
        includePeachOrb: true,
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildModeSwitcher(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: _mode == _QuizMode.trivia
                          ? (_triviaFinished
                              ? _buildTriviaSummary()
                              : _buildTriviaCard())
                          : (_personalityFinished
                              ? _buildPersonalityResult()
                              : _buildPersonalityCard()),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          GlassCircleButton(
            icon: Icons.arrow_back_ios_new_rounded,
            tooltip: 'Back',
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '⚡ Midnight Hero Quiz',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Test your knowledge or discover your hero',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.headerSubtitle,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x28FFFFFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x55FFFFFF)),
            ),
            child: Text(
              '🏆 Best: $_bestScore',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSwitcher() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0x22FFFFFF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0x45FFFFFF)),
          ),
          child: Row(
            children: [
              Expanded(
                child: _ModeTabButton(
                  label: '🧠 Hero Trivia',
                  selected: _mode == _QuizMode.trivia,
                  onTap: () => setState(() => _mode = _QuizMode.trivia),
                ),
              ),
              Expanded(
                child: _ModeTabButton(
                  label: '🦸 Which Hero Are You?',
                  selected: _mode == _QuizMode.personality,
                  onTap: () => setState(() => _mode = _QuizMode.personality),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTriviaCard() {
    final q = _triviaQuestions[_triviaIndex];
    final answered = _selectedOption != null;
    final progress = (_triviaIndex + 1) / _triviaQuestions.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0x20FFFFFF),
        border: Border.all(color: const Color(0x4DFFFFFF), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Question ${_triviaIndex + 1} / ${_triviaQuestions.length}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.lavenderText,
                ),
              ),
              const Spacer(),
              if (_streak > 1)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x45FF6D00),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x99FFAB40)),
                  ),
                  child: Text(
                    '🔥 $_streak Streak',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x3500F5FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '⭐ $_score pts',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0x28FFFFFF),
              valueColor: const AlwaysStoppedAnimation(AppTheme.neonCyan),
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: Text(q.emoji, style: const TextStyle(fontSize: 44)),
          ),
          const SizedBox(height: 12),
          Text(
            q.question,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < q.options.length; i++) ...[
            _buildTriviaOptionTile(q, i),
            if (i < q.options.length - 1) const SizedBox(height: 10),
          ],
          if (answered) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _selectedOption == q.correctIndex
                    ? const Color(0x3022C55E)
                    : const Color(0x30F97316),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _selectedOption == q.correctIndex
                      ? const Color(0x904ADE80)
                      : const Color(0x90FB923C),
                ),
              ),
              child: Text(
                '${_selectedOption == q.correctIndex ? 'Awesome! ' : 'Nice try! '}${q.explanation}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _nextTrivia,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.neonBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                _triviaIndex + 1 >= _triviaQuestions.length
                    ? 'See My Hero Rank →'
                    : 'Next Question →',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTriviaOptionTile(_TriviaQuestion q, int index) {
    final answered = _selectedOption != null;
    final isSelected = _selectedOption == index;
    final isCorrect = index == q.correctIndex;

    Color bg = const Color(0x1EFFFFFF);
    Color border = const Color(0x45FFFFFF);
    if (answered) {
      if (isCorrect) {
        bg = const Color(0x4522C55E);
        border = const Color(0xFF4ADE80);
      } else if (isSelected) {
        bg = const Color(0x45EF4444);
        border = const Color(0xFFF87171);
      }
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: answered ? null : () => _selectTriviaOption(index),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 1.4),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: const Color(0x30FFFFFF),
                child: Text(
                  String.fromCharCode(65 + index),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  q.options[index],
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              if (answered && isCorrect)
                const Icon(Icons.check_circle_rounded, color: Color(0xFF4ADE80))
              else if (answered && isSelected)
                const Icon(Icons.cancel_rounded, color: Color(0xFFF87171)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTriviaSummary() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0x24FFFFFF),
        border: Border.all(color: const Color(0x55FFFFFF), width: 1.5),
      ),
      child: Column(
        children: [
          const Text('🏆', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 10),
          Text(
            _triviaRankTitle(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Final Score: $_score points',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.neonCyan,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Best Record: $_bestScore points',
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.subtleLavender,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _restartTrivia,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0x65FFFFFF)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('Play Again'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () =>
                      setState(() => _mode = _QuizMode.personality),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.neonPink,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('Find My Hero →'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalityCard() {
    final q = _personalityQuestions[_personalityIndex];
    final progress = (_personalityIndex + 1) / _personalityQuestions.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0x20FFFFFF),
        border: Border.all(color: const Color(0x4DFFFFFF), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Step ${_personalityIndex + 1} of ${_personalityQuestions.length}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppTheme.lavenderText,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0x28FFFFFF),
              valueColor: const AlwaysStoppedAnimation(AppTheme.neonPink),
            ),
          ),
          const SizedBox(height: 22),
          Center(child: Text(q.emoji, style: const TextStyle(fontSize: 44))),
          const SizedBox(height: 12),
          Text(
            q.question,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < q.options.length; i++) ...[
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _selectPersonalityOption(q.options[i].heroKey),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x22FFFFFF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0x4AFFFFFF),
                      width: 1.4,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          q.options[i].label,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: AppTheme.lavenderText,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (i < q.options.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildPersonalityResult() {
    final hero = _winningHero();
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0x24FFFFFF),
        border: Border.all(color: hero.accentColor, width: 1.8),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: hero.accentColor.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: hero.accentColor),
            ),
            child: const Text(
              'YOUR MIDNIGHT HERO MATCH',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 180,
              height: 180,
              color: Colors.white,
              padding: const EdgeInsets.all(8),
              child: Image.asset(hero.imageAsset, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hero.name,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hero.title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: hero.accentColor,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x22FFFFFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '✨ Power: ${hero.power}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hero.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.subtleLavender,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _restartPersonality,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0x65FFFFFF)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('Retake Quiz'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => GalleryScreen(
                          repository: widget.repository,
                          initialMode: ColoringMode.easy,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.neonBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('Color Heroes →'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? const Color(0x38FFFFFF) : Colors.transparent,
          border: selected
              ? Border.all(color: const Color(0x70FFFFFF))
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : AppTheme.subtleLavender,
          ),
        ),
      ),
    );
  }
}

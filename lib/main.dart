import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const GuessApp());
}

class GuessApp extends StatelessWidget {
  const GuessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Guess the Number',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'DMSans',
        scaffoldBackgroundColor: const Color(0xFFF8F6F2),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF534AB7),
          background: const Color(0xFFF8F6F2),
        ),
      ),
      home: const GameScreen(),
    );
  }
}

// ─── Constants ───────────────────────────────────────────────────────────────

const _purple       = Color(0xFF534AB7);
const _purpleLight  = Color(0xFFEEEDFE);
const _purpleMid    = Color(0xFF7F77DD);
const _textPrimary  = Color(0xFF2C2C2A);
const _textMuted    = Color(0xFF888780);
const _border       = Color(0xFFD3D1C7);
const _bgCard       = Color(0xFFFFFFFF);

const _greenBg      = Color(0xFFE1F5EE);
const _greenText    = Color(0xFF0F6E56);
const _greenBorder  = Color(0xFF9FE1CB);
const _greenFill    = Color(0xFFEAF3DE);
const _greenStrong  = Color(0xFF3B6D11);

const _redBg        = Color(0xFFFAECE7);
const _redText      = Color(0xFF993C1D);
const _redBorder    = Color(0xFFF5C4B3);

const _blueBg       = Color(0xFFE6F1FB);
const _blueText     = Color(0xFF185FA5);
const _blueBorder   = Color(0xFFB5D4F4);

const int _maxAttempts = 8;

// ─── Game Screen ─────────────────────────────────────────────────────────────

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late int _secret;
  int _attempts = 0;
  final List<_GuessRecord> _history = [];
  _FeedbackState _feedback = _FeedbackState.empty;
  int? _lastGuess;
  bool _won = false;
  bool _lost = false;

  final _controller = TextEditingController();
  final _focusNode  = FocusNode();
  late AnimationController _shakeController;
  late Animation<double>   _shakeAnim;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
    _startGame();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _startGame() {
    setState(() {
      _secret   = Random().nextInt(100) + 1;
      _attempts = 0;
      _history.clear();
      _feedback  = _FeedbackState.empty;
      _lastGuess = null;
      _won  = false;
      _lost = false;
      _controller.clear();
    });
  }

  void _submitGuess() {
    final val = int.tryParse(_controller.text.trim());
    if (val == null || val < 1 || val > 100) {
      _shakeController.forward(from: 0);
      return;
    }

    setState(() {
      _attempts++;
      _lastGuess = val;

      if (val == _secret) {
        _won      = true;
        _feedback = _FeedbackState.correct;
        _history.add(_GuessRecord(val, _FeedbackState.correct));
      } else if (val > _secret) {
        _feedback = _FeedbackState.high;
        _history.add(_GuessRecord(val, _FeedbackState.high));
      } else {
        _feedback = _FeedbackState.low;
        _history.add(_GuessRecord(val, _FeedbackState.low));
      }

      if (_attempts >= _maxAttempts && !_won) {
        _lost = true;
      }
    });

    _controller.clear();
    if (!_won && !_lost) _focusNode.requestFocus();
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _RangeBadge(),
              const SizedBox(height: 16),
              _Title(),
              const SizedBox(height: 6),
              _Subtitle(),
              const SizedBox(height: 24),
              _AttemptDots(used: _attempts, max: _maxAttempts),
              const SizedBox(height: 24),
              _InputField(
                controller: _controller,
                focusNode: _focusNode,
                shakeAnim: _shakeAnim,
                disabled: _won || _lost,
                onSubmit: _submitGuess,
              ),
              const SizedBox(height: 14),
              _GuessButton(
                onTap: (_won || _lost) ? null : _submitGuess,
              ),
              const SizedBox(height: 4),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.15),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: _FeedbackCard(
                  key: ValueKey('$_feedback-$_attempts'),
                  state: _feedback,
                  guess: _lastGuess,
                  secret: _won || _lost ? _secret : null,
                  attempts: _attempts,
                  lost: _lost,
                ),
              ),
              const SizedBox(height: 16),
              _HistoryRow(history: _history),
              const SizedBox(height: 16),
              _RestartButton(onTap: _startGame),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Widgets ──────────────────────────────────────────────────────────────────

class _RangeBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: _greenBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        '1 — 100',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: _greenText,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Text(
      'Guess the Number 🎯',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: _textPrimary,
        height: 1.2,
      ),
    );
  }
}

class _Subtitle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Text(
      "I'm thinking of a number.\nCan you figure it out?",
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 13.5,
        color: _textMuted,
        height: 1.5,
      ),
    );
  }
}

class _AttemptDots extends StatelessWidget {
  const _AttemptDots({required this.used, required this.max});
  final int used, max;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(max, (i) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i < used ? _purpleMid : _border,
          ),
        );
      }),
    );
  }
}

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.focusNode,
    required this.shakeAnim,
    required this.disabled,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final Animation<double> shakeAnim;
  final bool disabled;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shakeAnim,
      builder: (context, child) {
        final offset = sin(shakeAnim.value * pi * 4) * 8;
        return Transform.translate(
          offset: Offset(offset, 0),
          child: child,
        );
      },
      child: Column(
        children: [
          TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: !disabled,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            onSubmitted: (_) => onSubmit(),
            style: const TextStyle(
              fontFamily: 'DMMono',
              fontSize: 22,
              color: _textPrimary,
              fontWeight: FontWeight.w400,
            ),
            decoration: InputDecoration(
              hintText: '?',
              hintStyle: const TextStyle(
                fontFamily: 'DMMono',
                fontSize: 22,
                color: _border,
              ),
              filled: true,
              fillColor: _bgCard,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _border, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _purpleMid, width: 1.5),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: _border.withOpacity(0.5),
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Enter your guess',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: _textMuted,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _GuessButton extends StatelessWidget {
  const _GuessButton({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: _purple,
          disabledBackgroundColor: _border,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white70,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
        child: const Text('Guess'),
      ),
    );
  }
}

enum _FeedbackState { empty, high, low, correct }

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({
    super.key,
    required this.state,
    required this.guess,
    required this.secret,
    required this.attempts,
    required this.lost,
  });

  final _FeedbackState state;
  final int? guess;
  final int? secret;
  final int attempts;
  final bool lost;

  @override
  Widget build(BuildContext context) {
    if (state == _FeedbackState.empty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: _bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _border,
            width: 1.5,
            style: BorderStyle.solid,
          ),
        ),
        child: const Text(
          'Your result will appear here',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: _textMuted),
        ),
      );
    }

    final cfg = _cardConfig(state, guess, secret, attempts, lost);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: cfg.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cfg.borderColor, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(cfg.icon, style: const TextStyle(fontSize: 26)),
          const SizedBox(height: 4),
          Text(
            cfg.title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: cfg.textColor,
            ),
          ),
          if (cfg.sub != null) ...[
            const SizedBox(height: 2),
            Text(
              cfg.sub!,
              style: const TextStyle(fontSize: 12, color: _textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _CardConfig {
  const _CardConfig({
    required this.bg,
    required this.borderColor,
    required this.textColor,
    required this.icon,
    required this.title,
    this.sub,
  });
  final Color bg, borderColor, textColor;
  final String icon, title;
  final String? sub;
}

_CardConfig _cardConfig(
  _FeedbackState state,
  int? guess,
  int? secret,
  int attempts,
  bool lost,
) {
  if (lost) {
    return _CardConfig(
      bg: _redBg,
      borderColor: _redBorder,
      textColor: _redText,
      icon: '😔',
      title: 'It was $secret',
      sub: 'No attempts left — try again!',
    );
  }
  switch (state) {
    case _FeedbackState.high:
      return _CardConfig(
        bg: _redBg,
        borderColor: _redBorder,
        textColor: _redText,
        icon: '⬆️',
        title: 'Too High',
        sub: guess != null ? '$guess is too large' : null,
      );
    case _FeedbackState.low:
      return _CardConfig(
        bg: _blueBg,
        borderColor: _blueBorder,
        textColor: _blueText,
        icon: '⬇️',
        title: 'Too Low',
        sub: guess != null ? '$guess is too small' : null,
      );
    case _FeedbackState.correct:
      return _CardConfig(
        bg: _greenFill,
        borderColor: _greenBorder,
        textColor: _greenStrong,
        icon: '🎉',
        title: 'Correct! You got it!',
        sub: 'Found in $attempts attempt${attempts > 1 ? 's' : ''}',
      );
    default:
      return _CardConfig(
        bg: _bgCard,
        borderColor: _border,
        textColor: _textMuted,
        icon: '—',
        title: '',
      );
  }
}

class _GuessRecord {
  const _GuessRecord(this.value, this.state);
  final int value;
  final _FeedbackState state;
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.history});
  final List<_GuessRecord> history;

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) return const SizedBox(height: 24);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: history.map((r) {
        Color bg, text, border;
        if (r.state == _FeedbackState.high) {
          bg = _redBg; text = _redText; border = _redBorder;
        } else if (r.state == _FeedbackState.low) {
          bg = _blueBg; text = _blueText; border = _blueBorder;
        } else {
          bg = _greenFill; text = _greenStrong; border = _greenBorder;
        }
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Text(
            '${r.value}',
            style: TextStyle(
              fontFamily: 'DMMono',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: text,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _RestartButton extends StatelessWidget {
  const _RestartButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.refresh_rounded, size: 16),
        label: const Text('Restart Game'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF5F5E5A),
          side: const BorderSide(color: _border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.1,
          ),
        ),
      ),
    );
  }
}
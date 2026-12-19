import '../../../app/edition.dart';

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';

/// One short story the example plays: a message, and what the AI makes of it.
class AiDemoExample {
  const AiDemoExample({
    required this.input,
    required this.title,
    required this.detail,
    required this.color,
    required this.icon,
  });

  final AppString input;
  final AppString title;
  final AppString detail;
  final Color color;
  final IconData icon;
}

/// The three stories, one per module, in the module colours of the logo.
const List<AiDemoExample> _fullDemoExamples = [
  AiDemoExample(
    input: Strings.demoMoneyInput,
    title: Strings.demoMoneyTitle,
    detail: Strings.demoMoneyDetail,
    color: AppColors.money,
    icon: Icons.account_balance_wallet_outlined,
  ),
  AiDemoExample(
    input: Strings.demoHealthInput,
    title: Strings.demoHealthTitle,
    detail: Strings.demoHealthDetail,
    color: AppColors.health,
    icon: Icons.favorite_border,
  ),
  AiDemoExample(
    input: Strings.demoTimeInput,
    title: Strings.demoTimeTitle,
    detail: Strings.demoTimeDetail,
    color: AppColors.time,
    icon: Icons.schedule_outlined,
  ),
];

/// The Google Play edition shows a weight example where the full app shows
/// blood pressure.
List<AiDemoExample> get aiDemoExamples => Edition.medical
    ? _fullDemoExamples
    : [
        for (final e in _fullDemoExamples)
          if (e.input == Strings.demoHealthInput)
            AiDemoExample(
              input: Strings.demoHealthInputPlay,
              title: Strings.demoHealthTitlePlay,
              detail: Strings.demoHealthDetailPlay,
              color: e.color,
              icon: e.icon,
            )
          else
            e,
      ];

/// A scripted example of what the AI will do: a message is typed, the AI
/// "thinks", and a card appears. It is an animation only, not the real AI, and
/// it says so with an "Example" label. With reduce-motion it shows one
/// finished example and does not move.
class AiDemoCard extends StatefulWidget {
  const AiDemoCard({super.key});

  // Times in milliseconds, from the start of one example.
  static const int typingMs = 1400;
  static const int thinkingMs = 450;
  static const int cardInMs = 500;
  static const int holdMs = 2400;
  static const int fadeOutMs = 450;

  static const int cycleMs =
      typingMs + thinkingMs + cardInMs + holdMs + fadeOutMs;

  /// The height of the whole example.
  static const double height = 238;

  @override
  State<AiDemoCard> createState() => _AiDemoCardState();
}

class _AiDemoCardState extends State<AiDemoCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: AiDemoCard.cycleMs),
  );

  int _index = 0;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _index = (_index + 1) % aiDemoExamples.length);
        _controller.forward(from: 0);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      // Less motion: stop on a finished example (message typed, card shown).
      _controller.value =
          (AiDemoCard.typingMs + AiDemoCard.thinkingMs + AiDemoCard.cardInMs) /
          AiDemoCard.cycleMs;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: Strings.demoSemantics.text,
      excludeSemantics: true,
      child: SizedBox(
        height: AiDemoCard.height,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final ms = _controller.value * AiDemoCard.cycleMs;
            return _DemoFrame(example: aiDemoExamples[_index], ms: ms);
          },
        ),
      ),
    );
  }
}

/// Draws the example at one moment, [ms] after it began.
class _DemoFrame extends StatelessWidget {
  const _DemoFrame({required this.example, required this.ms});

  final AiDemoExample example;
  final double ms;

  @override
  Widget build(BuildContext context) {
    const typingEnd = AiDemoCard.typingMs;
    const thinkingEnd = typingEnd + AiDemoCard.thinkingMs;
    const cardEnd = thinkingEnd + AiDemoCard.cardInMs;
    const fadeStart = AiDemoCard.cycleMs - AiDemoCard.fadeOutMs;

    final typed = (ms / typingEnd).clamp(0.0, 1.0);
    final thinking = ms >= typingEnd && ms < thinkingEnd;
    final cardT = ((ms - thinkingEnd) / AiDemoCard.cardInMs).clamp(0.0, 1.0);
    final fadeOut = ms <= fadeStart
        ? 1.0
        : (1 - (ms - fadeStart) / AiDemoCard.fadeOutMs).clamp(0.0, 1.0);
    final caretOn = ms < cardEnd && (ms ~/ 450).isEven;

    return Opacity(
      opacity: fadeOut,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 8.w,
            child: _MessagePill(
              text: example.input.text,
              shown: typed,
              caret: caretOn,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 88.w,
            child: thinking
                ? _ThinkingDots(ms: ms)
                : cardT == 0
                // Before its moment there is no card at all (not an invisible one).
                ? const SizedBox.shrink()
                : Opacity(
                    opacity: Curves.easeOut.transform(cardT),
                    child: Transform.translate(
                      offset: Offset(
                        0,
                        24 * (1 - Curves.easeOut.transform(cardT)),
                      ),
                      child: _ResultCard(example: example),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _cardLook(BuildContext context, {Gradient? gradient}) {
  final scheme = Theme.of(context).colorScheme;
  return BoxDecoration(
    color: gradient == null ? scheme.surface : null,
    gradient: gradient,
    borderRadius: BorderRadius.circular(22.w),
    border: gradient == null ? Border.all(color: scheme.outline) : null,
    boxShadow: [
      BoxShadow(
        color: Color(0x210F1B18),
        blurRadius: 44.w,
        offset: Offset(0, 22.w),
      ),
    ],
  );
}

class _MessagePill extends StatelessWidget {
  const _MessagePill({
    required this.text,
    required this.shown,
    required this.caret,
  });

  final String text;

  /// How much of [text] has been typed so far, 0 to 1.
  final double shown;
  final bool caret;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // By whole characters as the user sees them, so a Bengali joined letter is
    // never shown half-typed.
    final letters = text.characters;
    final visible = letters.take((letters.length * shown).ceil()).toString();

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.w),
      decoration: _cardLook(context),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, size: 20.w, color: AppColors.ai),
          SizedBox(width: 10.w),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: visible),
                  // A thin blinking bar, so it looks like someone is typing.
                  TextSpan(
                    text: '|',
                    style: TextStyle(
                      color: caret ? AppColors.ai : Colors.transparent,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          const _ExampleBadge(),
        ],
      ),
    );
  }
}

/// The small "Example" tag, so nobody mistakes this for the working AI.
class _ExampleBadge extends StatelessWidget {
  const _ExampleBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.w),
      decoration: BoxDecoration(
        color: AppColors.ai.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99.w),
      ),
      child: Text(
        Strings.demoBadge.text,
        style: TextStyle(
          fontSize: 10.5.sp,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).brightness == Brightness.dark
              ? scheme.onSurface
              : AppColors.ai,
        ),
      ),
    );
  }
}

class _ThinkingDots extends StatelessWidget {
  const _ThinkingDots({required this.ms});

  final double ms;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.w),
        decoration: _cardLook(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: EdgeInsets.only(right: i == 2 ? 0 : 6),
                child: Opacity(
                  // The three dots light up one after another.
                  opacity: ((ms ~/ 150) % 3 == i) ? 1 : 0.35,
                  child: Container(
                    width: 8.w,
                    height: 8.w,
                    decoration: BoxDecoration(
                      color: scheme.onSurfaceVariant,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.example});

  final AiDemoExample example;

  @override
  Widget build(BuildContext context) {
    final dark = Color.lerp(example.color, Colors.black, 0.28)!;
    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: _cardLook(
        context,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [example.color, dark],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(example.icon, color: Colors.white),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  example.title.text,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 2.w),
                Text(
                  example.detail.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22.sp,
                    height: 1.2.w,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

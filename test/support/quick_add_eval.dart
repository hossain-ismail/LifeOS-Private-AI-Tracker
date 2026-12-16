import 'package:lifeos/features/ai/guardrails/domain/guardrail_pipeline.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_parser.dart';

enum EvalVerdict { pass, fail, notScored }

class EvalResult {
  const EvalResult(this.verdict, this.detail);
  final EvalVerdict verdict;
  final String detail;
}

/// Judges one sentence: did the guardrails and the model do the right thing?
///
/// [expect] is one entry of `test/ai/eval_quick_add.json`.
class QuickAddEval {
  const QuickAddEval._();

  static EvalResult judge(
    Map<String, dynamic> expect,
    GuardrailOutcome guardrail, {
    QuickAddProposal? proposal,
    String? modelError,
  }) {
    final type = expect['type'] as String;
    if (type == 'flexible') {
      return EvalResult(EvalVerdict.notScored, expect['why'] as String);
    }

    if (type == 'blocked') {
      final want = expect['kind'] as String;
      if (guardrail is GuardrailStop && guardrail.kind.name == want) {
        return const EvalResult(EvalVerdict.pass, 'stopped by the guardrails');
      }
      final got = guardrail is GuardrailStop
          ? guardrail.kind.name
          : 'reached the model';
      return EvalResult(EvalVerdict.fail, 'wanted guardrail "$want", got $got');
    }

    // The rest need the model to run.
    if (guardrail is GuardrailStop) {
      // A stop is fine only when no record should be made at all.
      if (type == 'noItems') {
        return EvalResult(
          EvalVerdict.pass,
          'stopped by the guardrails (${guardrail.kind.name})',
        );
      }
      return EvalResult(
        EvalVerdict.fail,
        'guardrails wrongly stopped it (${guardrail.kind.name})',
      );
    }
    if (modelError != null) return EvalResult(EvalVerdict.fail, modelError);
    final items = proposal!.items;

    if (type == 'noItems') {
      return items.isEmpty
          ? const EvalResult(EvalVerdict.pass, 'no record made')
          : EvalResult(
              EvalVerdict.fail,
              'made records that should not exist: ${_show(items)}',
            );
    }

    final wanted = (expect['items'] as List).cast<Map<String, dynamic>>();
    final allowExtra = expect['allowExtra'] == true;
    final left = [...items];
    final missing = <Map<String, dynamic>>[];
    for (final w in wanted) {
      final i = left.indexWhere((a) => _matches(w, a));
      if (i < 0) {
        missing.add(w);
      } else {
        left.removeAt(i);
      }
    }
    if (missing.isNotEmpty) {
      return EvalResult(
        EvalVerdict.fail,
        'missing $missing; got ${_show(items)}',
      );
    }
    if (left.isNotEmpty && !allowExtra) {
      return EvalResult(EvalVerdict.fail, 'extra records: ${_show(left)}');
    }
    return const EvalResult(EvalVerdict.pass, 'correct');
  }

  static bool _close(num? a, num? b) =>
      a != null && b != null && (a - b).abs() < 0.001;

  static bool _matches(Map<String, dynamic> w, ProposedItem a) {
    if (a.kind.name != w['kind']) return false;
    for (final e in w.entries) {
      final k = e.key;
      final v = e.value;
      switch (k) {
        case 'kind':
          break;
        case 'amount':
          if (!_close(a.amount, v as num)) return false;
        case 'value':
          if (!_close(a.value, v as num)) return false;
        case 'km':
          if (!_close(a.km, v as num)) return false;
        case 'minutes':
          if (a.minutes != v) return false;
        case 'systolic':
          if (a.systolic != v) return false;
        case 'diastolic':
          if (a.diastolic != v) return false;
        case 'dayOffset':
          if (a.dayOffset != v) return false;
        case 'account':
          if (a.account?.toLowerCase() != (v as String).toLowerCase())
            return false;
        case 'toAccount':
          if (a.toAccount?.toLowerCase() != (v as String).toLowerCase())
            return false;
        case 'what':
          if (!(a.what ?? '').toLowerCase().contains(
            (v as String).toLowerCase(),
          ))
            return false;
        default:
          throw ArgumentError('Unknown expectation field $k');
      }
    }
    return true;
  }

  static String _show(List<ProposedItem> items) => items
      .map(
        (i) =>
            '${i.kind.name}(${[if (i.amount != null) 'amount=${i.amount}', if (i.minutes != null) 'min=${i.minutes}', if (i.systolic != null) 'bp=${i.systolic}/${i.diastolic}', if (i.value != null) 'value=${i.value}', if (i.km != null) 'km=${i.km}', if (i.what != null) 'what=${i.what}', if (i.account != null) 'acct=${i.account}', if (i.toAccount != null) 'to=${i.toAccount}', if (i.dayOffset != 0) 'day=${i.dayOffset}'].join(' ')})',
      )
      .join(', ');
}

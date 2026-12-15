import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../shared/format/current_language.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../domain/default_activities.dart';
import '../domain/duration_parser.dart';
import '../domain/time_entry.dart';
import '../domain/time_rules.dart';
import '../domain/time_use_cases.dart';
import 'time_labels.dart';

/// The quick duration buttons, in minutes.
const List<int> quickDurations = [15, 30, 60, 120, 180, 300];

/// What the user chose when a line for the same topic exists.
enum MergeChoice { addToIt, separate, cancel }

/// State of the add / change time entry screen (S13).
class TimeFormController extends GetxController {
  TimeFormController({
    required this.addEntry,
    required this.updateEntry,
    required this.deleteEntry,
    required this.addCategory,
    required this.loadDay,
    required WatchActivityCategories watchCategories,
    required WatchTopics watchTopics,
    required UserContext context,
    this.editing,
    CalendarDay? initialDay,
    void Function()? onDone,
  }) : _watchCategories = watchCategories,
       _watchTopics = watchTopics,
       _context = context,
       _onDone = onDone ?? Get.back,
       _initialDay = initialDay;

  final AddTimeEntry addEntry;
  final UpdateTimeEntry updateEntry;
  final DeleteTimeEntry deleteEntry;
  final AddActivityCategory addCategory;
  final LoadDay loadDay;
  final WatchActivityCategories _watchCategories;
  final WatchTopics _watchTopics;
  final UserContext _context;
  final void Function() _onDone;
  final CalendarDay? _initialDay;

  /// The entry being changed, or null when adding.
  final TimeEntry? editing;
  bool get isEditing => editing != null;

  UserClock get clock => _context.clock.value;

  // ---- what the user is entering ------------------------------------------

  late final TextEditingController durationField;
  late final TextEditingController topicField;
  late final TextEditingController noteField;
  final RxString durationText = ''.obs;
  final RxString topic = ''.obs;
  final RxString note = ''.obs;
  final Rxn<String> categoryId = Rxn<String>();
  late final Rx<CalendarDay> day = (_initialDay ?? clock.today()).obs;

  // ---- what the screen shows ----------------------------------------------

  final RxList<ActivityCategory> categories = <ActivityCategory>[].obs;
  final RxList<String> pastTopics = <String>[].obs;
  final Rxn<DurationError> durationError = Rxn<DurationError>();
  final Rxn<TimeError> topicError = Rxn<TimeError>();
  final Rxn<TimeError> noteError = Rxn<TimeError>();
  final Rxn<TimeError> categoryError = Rxn<TimeError>();
  final Rxn<TimeError> dateError = Rxn<TimeError>();
  final RxBool saveFailed = false.obs;
  final RxBool isSaving = false.obs;

  final List<StreamSubscription<Object?>> _subscriptions = [];

  @override
  void onInit() {
    super.onInit();
    final e = editing;
    durationField = TextEditingController(
      text: e == null ? '' : DurationText.format(e.minutes, currentLanguage()),
    );
    topicField = TextEditingController(text: e?.topic ?? '');
    noteField = TextEditingController(text: e?.note ?? '');
    durationText.value = durationField.text;
    topic.value = topicField.text;
    note.value = noteField.text;
    categoryId.value = e?.categoryId;
    if (e != null) day.value = e.day;
    _subscriptions
      ..add(
        _watchCategories().listen((list) {
          categories.assignAll([
            for (final c in list)
              // A category that was hidden still shows for the entry using it.
              if (!c.archived || c.id == editing?.categoryId) c,
          ]);
          // A new entry starts on the first category, so one tap is enough.
          if (categoryId.value == null && categories.isNotEmpty) {
            categoryId.value = categories.first.id;
          }
        }),
      )
      ..add(_watchTopics().listen(pastTopics.assignAll));
  }

  // ---- changes -------------------------------------------------------------

  /// What the typed duration means right now, or null when it is not valid.
  int? get minutes {
    // Reading first, always: GetX needs every Obx to read an observable.
    final text = durationText.value;
    return DurationParser.parse(text).minutes;
  }

  void setDuration(String value) {
    durationText.value = value;
    durationError.value = null;
    saveFailed.value = false;
  }

  /// Fills the box from a quick button.
  void useQuickDuration(int minutes) {
    final text = DurationText.format(minutes, currentLanguage());
    durationField.text = text;
    durationField.selection = TextSelection.collapsed(offset: text.length);
    setDuration(text);
  }

  void setTopic(String value) {
    topic.value = value;
    topicError.value = null;
  }

  void useTopic(String value) {
    topicField.text = value;
    topicField.selection = TextSelection.collapsed(offset: value.length);
    setTopic(value);
  }

  void setNote(String value) {
    note.value = value;
    noteError.value = null;
  }

  void setCategory(String id) {
    categoryId.value = id;
    categoryError.value = null;
  }

  void setDay(CalendarDay value) {
    day.value = value;
    dateError.value = null;
  }

  /// Topics from before that match what is being typed, never the exact text
  /// already typed.
  List<String> get topicSuggestions {
    final typed = TimeRules.key(topic.value);
    return [
      for (final t in pastTopics)
        if (TimeRules.key(t) != typed && TimeRules.key(t).contains(typed)) t,
    ].take(8).toList();
  }

  /// Adds a category of the user's own and selects it. Returns an error to
  /// show, or null when it worked.
  Future<TimeError?> createCategory(String name) async {
    // The built-in names are translated, so only the screen knows them: a
    // name equal to one that is shown counts as taken.
    final wanted = TimeRules.key(name);
    if (wanted.isNotEmpty &&
        categories.any((c) => TimeRules.key(activityLabel(c)) == wanted)) {
      return TimeError.nameTaken;
    }
    try {
      final created = await addCategory(
        ActivityCategoryDraft(
          name: name,
          iconKey: ownCategoryIcon,
          colorValue: DefaultActivities
              .colors[categories.length % DefaultActivities.colors.length],
        ),
      );
      categoryId.value = created.id;
      return null;
    } on TimeException catch (e) {
      return e.error;
    } catch (_) {
      return TimeError.notFound;
    }
  }

  // ---- saving --------------------------------------------------------------

  /// Checks, asks the two questions when they apply, and saves. [askMerge] is
  /// asked when this day already has a line for the same topic; [askOver] when
  /// the day would pass 24 hours (it gets the new total).
  Future<void> save({
    required Future<MergeChoice> Function(TimeEntry existing) askMerge,
    required Future<bool> Function(int totalMinutes) askOver,
  }) async {
    if (isSaving.value) return;
    durationError.value = null;
    topicError.value = null;
    noteError.value = null;
    categoryError.value = null;
    dateError.value = null;
    saveFailed.value = false;

    final parsed = DurationParser.parse(durationText.value);
    if (!parsed.isValid) {
      durationError.value = parsed.error;
      return;
    }
    final chosen = categoryId.value;
    if (chosen == null) {
      categoryError.value = TimeError.categoryUnavailable;
      return;
    }
    final draft = TimeEntryDraft(
      categoryId: chosen,
      topic: topic.value,
      minutes: parsed.minutes!,
      day: day.value,
      note: note.value,
    );
    final problem = TimeRules.draftProblem(draft, clock.today());
    if (problem != null) {
      _show(problem);
      return;
    }

    isSaving.value = true;
    try {
      final others = await loadDay(draft.day);
      var target = draft;
      String? mergeInto;

      if (!isEditing) {
        final same = TimeRules.sameTopic(
          others,
          categoryId: chosen,
          topic: draft.topic,
        );
        if (same != null) {
          final choice = await askMerge(same);
          if (choice == MergeChoice.cancel) return;
          if (choice == MergeChoice.addToIt) {
            mergeInto = same.id;
            target = TimeEntryDraft(
              categoryId: same.categoryId,
              topic: same.topic,
              minutes: same.minutes + draft.minutes,
              day: same.day,
              note: (same.note ?? '').isEmpty ? draft.note : same.note,
            );
            if (TimeRules.durationProblem(target.minutes) != null) {
              durationError.value = DurationError.tooLong;
              return;
            }
          }
        }
      }

      final already = TimeRules.dayTotal(others, except: editing?.id);
      if (TimeRules.exceedsDay(already, draft.minutes)) {
        if (!await askOver(already + draft.minutes)) return;
      }

      if (mergeInto != null) {
        await updateEntry(mergeInto, target);
      } else if (isEditing) {
        await updateEntry(editing!.id, target);
      } else {
        await addEntry(target);
      }
      _onDone();
    } on TimeException catch (e) {
      _show(e.error);
    } catch (_) {
      saveFailed.value = true;
    } finally {
      isSaving.value = false;
    }
  }

  void _show(TimeError error) {
    switch (error) {
      case TimeError.durationInvalid:
      case TimeError.durationTooLong:
        durationError.value = error == TimeError.durationTooLong
            ? DurationError.tooLong
            : DurationError.tooShort;
      case TimeError.topicTooLong:
        topicError.value = error;
      case TimeError.noteTooLong:
        noteError.value = error;
      case TimeError.futureDate:
        dateError.value = error;
      case TimeError.categoryUnavailable:
        categoryError.value = error;
      default:
        saveFailed.value = true;
    }
  }

  Future<void> delete() async {
    if (!isEditing || isSaving.value) return;
    isSaving.value = true;
    try {
      await deleteEntry(editing!.id);
      _onDone();
    } catch (_) {
      saveFailed.value = true;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    durationField.dispose();
    topicField.dispose();
    noteField.dispose();
    super.onClose();
  }
}

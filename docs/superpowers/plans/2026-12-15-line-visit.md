# Liniýa duşuşygy we sanaw kolaýlyklary — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Start a Soraglar-style visit from a procurement line for one supplier, transfer its answers into the supplier's questionnaire through the existing review screen, and add a collapsible/searchable question picker, app-wide draggable scrollbars and a "…" menu + blurred delete confirmation.

**Architecture:** Visits stay in `QaController` (`qa_v1`) with an optional id-only link to procurement. `AppController` composes procurement + QA (builds visit questions from a published form version, builds an `AnswerImport` from a visit). UI reuses `VisitScreen`, `AnswerReviewScreen` and one shared `showQuestionPicker`.

**Tech Stack:** Flutter 3.47 / Dart 3.13, provider, lucide_icons_flutter, ARB l10n (tk/ru).

**Spec:** `docs/superpowers/specs/2026-12-15-line-visit-design.md`

## Global Constraints
- UI text only via ARB (tk default, ru); no Turkish in UI. Add keys with an `arbN.py` script inserted before `b"}\nru = {"` in `gen_arb2.py`, then `python -I gen_arb2.py <project>` and `flutter gen-l10n`.
- Screens talk only to `AppController`; `QaController` never imports procurement.
- Icons Lucide. `dart format -l 120` only on touched files; revert unrelated reformatting.
- Python writes with `newline=''`.
- Each task ends with `flutter test` (whole suite) green and `flutter analyze --no-pub` clean, then a Turkmen commit with the Co-Authored-By line, then fast-forward main.

## Review Focus
1. Visit started from a line whose form has only a draft → must ask to publish; with neither draft nor version → not started (snackbar).
2. Transfer when supplier already has a different answer (manual or Word) → old kept until the user picks the new one (review screen `overwrite`).
3. Locked project → transfer refused with message, nothing written.
4. Library template deleted after the form was published → visit still gets the question (from the form snapshot), just without ✗/✓.
5. Old `qa_v1` JSON without `proc` / `formQuestionId` loads unchanged; visits without a link show no transfer action.

---

### Task 1: Shared picker — fold search, collapsible groups, exclude, «Täze sorag»

**Files:**
- Modify: `lib/services/library_search.dart` (`fold` adds `'ё':'е'`)
- Modify: `lib/ui/qa/question_picker.dart`
- Modify: `lib/ui/proc/questionnaire_screen.dart` (`pickQuestions` → `showQuestionPicker`; delete `_QuestionPicker`)
- Test: `test/question_picker_test.dart` (new), existing proc tests using `qp-done` / `qp-group-*` / `qp-<id>`

**Interfaces:**
- Produces: `showQuestionPicker(context, {choices, keyPrefix, heading, addLabel, withTitle=false, Set<String> exclude = const {}, VoidCallback? onNew})`. Keys added: `$p-toggle-<gid|none>` (expand/collapse), `$p-expand-all`, `$p-new`. Excluded rows: checked + disabled, subtitle `l.formInForm`. Search uses `fold`, matches title/reject/accept/tags.
- `pickQuestions(context, exclude:)` keeps its signature, uses prefix `qp`, add key `qp-add` (replaces `qp-done`).

- [ ] Tests: fold matches «Öndürijilik» for query «ondu» and «ОНДУ»-style case; with 2 groups both start collapsed (question rows absent), tapping `$p-toggle-g1` shows them; typing a query shows matching rows without toggling; excluded id is disabled; `$p-expand-all` opens all. Run → FAIL.
- [ ] Implement; update proc tests' keys. Run whole suite → PASS. Commit `feat(soraglar): katlanýan toparlar we harp tapawutsyz gözleg`.

### Task 2: App-wide draggable scrollbar

**Files:** Modify `lib/ui/app.dart` (`scrollBehavior: const AppScrollBehavior()`), create `lib/ui/scroll_behavior.dart`; test `test/scroll_behavior_test.dart`.
- `AppScrollBehavior extends MaterialScrollBehavior`; `buildScrollbar` returns `Scrollbar(controller: details.controller, interactive: true, thickness: 6, radius: Radius.circular(8), child: child)` for vertical axis on every platform, child unchanged for horizontal.
- [ ] Test: long `ListView` under `MaterialApp(scrollBehavior: AppScrollBehavior())` on Android target platform finds `Scrollbar`; horizontal list finds none. FAIL → implement → PASS. Commit `feat: uzyn sanawlarda süýşürilýän zolak`.

### Task 3: Blurred confirmation and «…» row menus

**Files:** Create `lib/ui/confirm_remove.dart`; modify `lib/ui/qa/qa_widgets.dart` (`confirmQaDelete` delegates), `questionnaire_screen.dart` (`_QuestionTile`, extras row), `line_screen.dart` (candidate row), `location_qa_screen.dart` (`lq-remove`), `company_screen.dart` (`co-logo-remove`); tests in existing proc/qa test files.

**Interfaces:**
- `Future<bool> confirmRemove(BuildContext context, {required String name, String? message})`: `showGeneralDialog` with `BackdropFilter(ImageFilter.blur(6,6))`, bold `name`, `message ?? l.removeConfirmQ`, buttons `l.answerNo` (key `rm-no`) / `l.answerYes` red (key `qa-confirm-delete`). `confirmQaDelete(context, msg)` = `confirmRemove(context, name: '', message: msg)`.
- Form tile: `PopupMenuButton` key `fq-menu-<sourceId>`, items `fq-req-<sourceId>` (✱, label `l.qaRequired`, check when on) and `fq-del-<sourceId>` (✕ `l.removeAction`). Extras: `fx-menu-<sid>-<qid>` → `fx-del-…`. Candidate: `cand-menu-<id>` → `cand-remove-<id>`.
- ARB: `removeConfirmQ` («Hakykatdan aýyrmak isleýärsiňizmi?» / «Действительно удалить?»), `removeAction` («Aýyr» / «Убрать»).
- [ ] Tests: tapping `fq-menu` → `fq-del` → dialog shows question title and `BackdropFilter`; `rm-no` keeps it, `qa-confirm-delete` removes; `fq-req` toggles required; `lq-remove` now asks. FAIL → implement → PASS. Commit `feat: «…» menýu we bulanyk aýyrmak tassyklamasy`.

### Task 4: Visit link model and QaController.startLinkedVisit

**Files:** `lib/models/qa.dart`, `lib/state/qa_controller.dart`, `test/qa_models_test.dart`, `test/qa_controller_test.dart`.
- `class VisitLink {lineId, supplierId, versionNo}` with JSON; `Visit.proc: VisitLink?` (JSON key `proc`, omitted when null); `VisitQuestion.formQuestionId: String?` (key `fq`, omitted when null).
- `Future<Visit> startLinkedVisit({required String title, required VisitLink link, required List<VisitQuestion> questions})` → inProgress, locationId `''`, ids/orders reassigned.
- `List<Visit> visitsFor(String lineId)` newest first.
- [ ] Tests: round-trip with and without link (old JSON unchanged); startLinkedVisit stores link and order. FAIL → PASS. Commit.

### Task 5: AppController — line visit and transfer

**Files:** `lib/state/app_controller.dart`, `lib/services/answer_import.dart` (export `visitImport` helper), `test/line_visit_test.dart` (new).
- `Future<Visit?> startLineVisit(String lineId, String supplierId)`: uses `procurement.currentVersion(lineId)`; null → returns null. Questions: version questions then `procurement.extras(lineId, supplierId)`; each `VisitQuestion` from the `FormQuestion` snapshot (title, type, options, required, description), `formQuestionId = fq.id`, `sourceId = fq.sourceId`, reject/accept from `qa.templateById(sourceId)` if present. Title `'${supplier.details.name} — ${line.name}'`.
- `AnswerImport? visitAnswerImport(String visitId)`: null when no link/line; items per linked question: no answer in visit → `missing`; existing none → `matched`; `_sameAnswer` → `same`; else `overwrite`. `incoming` = value, notApplicable, note, verdict (no attachments). `file: null`.
- `confirmAnswerImport`: file optional; no Kitaphana doc when null. `bool canTransfer(visitId)` false when project locked.
- [ ] Tests: draft-only → null; version + extras order; deleted template keeps question without criteria; transfer kinds matched/same/overwrite/missing; confirm writes chosen into `answers(line, sup, v)` and keeps manual answer unless chosen; locked → `canTransfer` false. FAIL → PASS. Commit.

### Task 6: UI — line «Duşuşyk» card, visit transfer, badge

**Files:** `lib/ui/proc/line_screen.dart`, `lib/ui/qa/visit_screen.dart`, `lib/ui/qa/visit_row.dart`, ARB, `test/line_visit_ui_test.dart` (new).
- Line screen card key `line-visit` → bottom sheet of candidates (`lv-sup-<id>`); no version but draft → dialog (`lv-publish` publishes then starts; `lv-use-current` when version exists); nothing → snackbar `l.lvNoForm`. Then push `VisitScreen`. Under the card: visits of this line (`lv-visit-<id>`: title, «done/total · ✓a ✗r»).
- Visit screen: linked visit → menu item `visit-transfer`; after `visit-complete` on linked visit → dialog `l.lvTransferQ(supplier)` (`lv-transfer-yes`) → `AnswerReviewScreen(imp)`; locked → snackbar `l.procLocked`.
- Visit row: linked → `QaBadge` «Satyn alyş · <line>» (key `visit-proc-<id>`).
- ARB keys: `lvTitle`, `lvHint`, `lvPickSupplier`, `lvNoForm`, `lvPublishStart`, `lvUseCurrent(n)`, `lvTransfer`, `lvTransferQ(name)`, `lvBadge(line)`, `lvNoSuppliers`.
- [ ] Widget tests for each path above. FAIL → PASS. Commit `feat(satyn alyş): liniýa duşuşygy we jogaplary soragnama geçirmek`.

### Task 7: Docs, version 1.6.0+8, release
- README + CLAUDE.md decisions line; `pubspec.yaml` 1.6.0+8; full suite, analyze; APK build, aapt2/apksigner check; release v1.6.0 with tk/ru notes; public source push. Commit `chore: wersiýa 1.6.0+8`.

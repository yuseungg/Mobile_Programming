// S11 설정 바꾸기 — 주인: C · 요건 (d) 설정을 변경하는 화면
// 질문 모델 · 비교 모델(각각 하나 선택), 말투(둘 중 하나), 대화 기록 지우기, 저장.
// - 저장하면 Repositories.settings에 쓰고 S10으로 돌아간다. 바뀐 게 없으면 저장 버튼은 꺼져 있다.
//   (노트 디자인 11/30: 저장은 AppBar 글씨 단추에서 화면 아래 노란 붓 자국으로 옮겼다)
// - 바꾼 걸 저장 안 하고 뒤로 가면(위 화살표 · 기기 뒤로) 한 번 묻는다 — S06(#106)과 같은 방식
// - 대화 기록 지우기는 확인 창을 거친다. 모든 읽기의 대화만 비우고,
//   저장한 해석 · 뱃지 · 누적일수 · 공개한 대화는 남긴다 (ReadingRepository.clearConversations).
import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models/settings.dart';
import '../../data/repositories.dart';
import '../../data/settings_options.dart';
import '../../shared/widgets/language_toggle.dart';
import '../../shared/widgets/note_buttons.dart';
import '../../shared/widgets/paper_background.dart';
import 'settings_note_widgets.dart';
import 'settings_screen.dart' show settingsTitleStyle, toneLabel;

class SettingsEditScreen extends StatefulWidget {
  const SettingsEditScreen({super.key});

  @override
  State<SettingsEditScreen> createState() => _SettingsEditScreenState();
}

class _SettingsEditScreenState extends State<SettingsEditScreen> {
  Settings? _saved; // 저장소에 있는 값 — 다 읽기 전에는 null
  Settings? _draft; // 화면에서 고르는 중인 값
  bool _hasLoadFailed = false;
  bool _isSaving = false;
  bool _isDeleting = false;

  bool get _isChanged {
    final saved = _saved;
    final draft = _draft;
    if (saved == null || draft == null) return false;
    return saved.questionModel != draft.questionModel ||
        saved.comparisonModel != draft.comparisonModel ||
        saved.tone != draft.tone;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await Repositories.settings.load();
      if (!mounted) return;
      setState(() {
        _saved = settings;
        _draft = settings;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasLoadFailed = true);
    }
  }

  void _update(Settings Function(Settings draft) change) {
    final draft = _draft;
    if (draft == null) return;
    setState(() => _draft = change(draft));
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null || !_isChanged || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await Repositories.settings.save(draft);
      if (!mounted) return;
      _showMessage(AppStrings.settingsEditSaved);
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage(AppStrings.settingsEditSaveFailed);
    }
  }

  Future<void> _deleteHistory() async {
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.settingsDeleteDialogTitle),
        content: Text(
          AppStrings.settingsDeleteDialogBody,
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppStrings.settingsDeleteCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.settingsEditDeleteAction),
          ),
        ],
      ),
    );
    if (isConfirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await Repositories.reading.clearConversations(Repositories.userId);
      if (!mounted) return;
      _showMessage(AppStrings.settingsDeleteDone);
    } catch (_) {
      if (!mounted) return;
      _showMessage(AppStrings.settingsDeleteFailed);
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(AppStrings.settingsLeaveMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppStrings.settingsLeaveStay),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.saveLeaveGo),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isChanged || _isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: _scaffold(),
    );
  }

  Widget _scaffold() {
    final draft = _draft;

    // 노트 디자인 (11/30): 종이 위에 바로 — 고른 것에 연필 동그라미, 아래 노란 붓 자국 「저장」
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(AppStrings.settingsEditTitle, style: settingsTitleStyle),
        actions: const [LanguageToggle()],
      ),
      body: PaperBackground(
        child: SafeArea(
          child: _hasLoadFailed
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      AppStrings.settingsLoadFailed,
                      style: AppText.bodySub,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : draft == null
                  ? const Center(child: CircularProgressIndicator())
                  : _content(draft),
        ),
      ),
    );
  }

  Widget _content(Settings draft) {
    const line = Divider(color: AppColors.border, height: 1);
    return Center(
      // 태블릿에서는 가운데 한 폭으로
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
          children: [
            Text(
              AppStrings.settingsEditGuide,
              style: AppText.caption,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            line,
            const SizedBox(height: 24),
            SettingsHeading(AppStrings.settingsEditQuestionModel, strong: true),
            const SizedBox(height: 10),
            _ModelPicker(
              selected: draft.questionModel,
              onSelected: (model) =>
                  _update((d) => d.copyWith(questionModel: model)),
            ),
            const SizedBox(height: 20),
            line,
            const SizedBox(height: 24),
            SettingsHeading(AppStrings.settingsEditComparisonModel,
                strong: true),
            const SizedBox(height: 10),
            _ModelPicker(
              selected: draft.comparisonModel,
              onSelected: (model) =>
                  _update((d) => d.copyWith(comparisonModel: model)),
            ),
            const SizedBox(height: 20),
            line,
            const SizedBox(height: 24),
            SettingsHeading(AppStrings.settingsEditTone),
            const SizedBox(height: 8),
            Wrap(
              spacing: 36,
              runSpacing: 8,
              children: [
                for (final tone in Tone.values)
                  ToneOption(
                    label: toneLabel(tone),
                    selected: draft.tone == tone,
                    onTap: () => _update((d) => d.copyWith(tone: tone)),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            line,
            const SizedBox(height: 20),
            // 대화 기록 지우기 — 오른쪽에 밑줄 친 빨간 「지우기」
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SettingsHeading(AppStrings.settingsEditDeleteHistory),
                      const SizedBox(height: 6),
                      Text(
                        AppStrings.settingsEditDeleteHistoryCaption,
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _isDeleting ? null : _deleteHistory,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    textStyle: AppText.bodyStrong.copyWith(
                      fontSize: 17,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.accent,
                    ),
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(AppStrings.settingsEditDeleteAction),
                ),
              ],
            ),
            const SizedBox(height: 44),
            // 노란 붓 자국 「저장」 (속은 FilledButton) — 바뀐 게 없으면 꺼져 있다
            Center(
              child: SizedBox(
                width: 320,
                child: HighlighterButton(
                  label: AppStrings.settingsEditSave,
                  image: AppImages.brushYellow,
                  height: 60,
                  onPressed: _isChanged && !_isSaving ? _save : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 모델 하나 고르기 — 반드시 하나는 선택된 상태. 고른 것에 연필 동그라미
class _ModelPicker extends StatelessWidget {
  const _ModelPicker({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final option in modelOptions)
          ModelOption(
            model: option.model,
            description: modelDescriptionOf(option.model),
            selected: option.model == selected,
            onTap: () => onSelected(option.model),
          ),
      ],
    );
  }
}

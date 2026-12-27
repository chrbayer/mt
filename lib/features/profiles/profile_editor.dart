import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../domain/lesson.dart';
import '../../domain/school_level.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../../l10n/l10n.dart';
import '../../l10n/choice_texts.dart';
import '../../l10n/lesson_texts.dart';

enum _Step { name, look, level }

/// Create or edit a profile. This is the only place in the app that shows the
/// system keyboard - everywhere else input goes through the big keypad.
///
/// It asks in two steps on purpose. The keyboard is only needed for the name,
/// and in the app's forced landscape it swallows most of the screen: a dialog
/// holding a text field, sixteen avatars and eight colours cannot fit above
/// it, least of all on a phone. So step one is nothing but the name - short
/// enough to sit above any keyboard - and step two has the whole dialog to
/// itself because no keyboard is open any more.
///
/// A **new** profile gets a third step, the school class, which decides what
/// is in its catalogue from the start. An existing one never does: its areas
/// were set by someone, and editing a picture must not move them.
class ProfileEditorDialog extends ConsumerStatefulWidget {
  /// Null when creating a new profile.
  final User? user;

  /// Whether the name may be edited. Children get to pick their own picture
  /// and colour, but naming (and therefore creating) a profile belongs to the
  /// parent area.
  final bool allowRename;

  const ProfileEditorDialog({
    super.key,
    this.user,
    this.allowRename = true,
  });

  static Future<void> show(
    BuildContext context, {
    User? user,
    bool allowRename = true,
  }) =>
      showDialog<void>(
        context: context,
        builder: (_) => ProfileEditorDialog(
          user: user,
          allowRename: allowRename,
        ),
      );

  @override
  ConsumerState<ProfileEditorDialog> createState() =>
      _ProfileEditorDialogState();
}

class _ProfileEditorDialogState extends ConsumerState<ProfileEditorDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.user?.name ?? '');
  late String _avatar = widget.user?.avatar ?? avatarChoices.first;
  late int _colorIndex = widget.user?.colorIndex ?? 0;
  late _Step _step = widget.allowRename ? _Step.name : _Step.look;

  /// Deliberately without a default: any preselection would be saved unread.
  SchoolLevel? _level;

  bool get _creating => widget.user == null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _toLook() {
    if (_name.text.trim().isEmpty) return;
    // Closing the keyboard first gives the grids the room they need.
    FocusScope.of(context).unfocus();
    setState(() => _step = _Step.look);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;

    final level = _level;
    if (_creating && level == null) return;

    final navigator = Navigator.of(context);
    final repository = ref.read(userRepositoryProvider);
    if (_creating) {
      await repository.createUser(
        name: name,
        avatar: _avatar,
        colorIndex: _colorIndex,
        hidden: LessonGroup.values.toSet().difference(visibleGroupsFor(level!)),
      );
    } else {
      await repository.updateUser(
        id: widget.user!.id,
        name: name,
        avatar: _avatar,
        colorIndex: _colorIndex,
      );
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          // Each step starts at its own top, however far the last one was
          // scrolled.
          key: ValueKey(_step),
          padding: const EdgeInsets.all(28),
          child: switch (_step) {
            _Step.name => _buildNameStep(),
            _Step.look => _buildLookStep(),
            _Step.level => _buildLevelStep(),
          },
        ),
      ),
    );
  }

  Widget _buildNameStep() {
    // On a phone in landscape the keyboard can leave under 200 dp. Anything
    // beyond the field itself then gets clipped, so the heading is dropped
    // rather than half-drawn and the whole step becomes a single row.
    final media = MediaQuery.of(context);
    final free = media.size.height - media.viewInsets.bottom;
    final compact = free < 280;

    final closeButton = IconButton(
      tooltip: context.l10n.commonCancel,
      iconSize: 30,
      icon: const Icon(Icons.close),
      onPressed: () => Navigator.of(context).pop(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!compact) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.user == null
                      ? context.l10n.profileEditorNew
                      : context.l10n.profileEditorChangeName,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              closeButton,
            ],
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _name,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                maxLength: 20,
                style: const TextStyle(fontSize: 30),
                decoration: InputDecoration(
                  labelText: context.l10n.profileEditorNameLabel,
                  border: const OutlineInputBorder(),
                  // The character counter costs a line the keyboard has
                  // already taken.
                  counterText: '',
                  hintText: compact
                      ? (widget.user == null
                          ? context.l10n.profileEditorNew
                          : null)
                      : null,
                ),
                // The keyboard's own key works too, so the button never has
                // to be reached from behind it.
                onSubmitted: (_) => _toLook(),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              icon: const Icon(Icons.arrow_forward, size: 28),
              label: Text(context.l10n.profileEditorNext),
              onPressed: _name.text.trim().isEmpty ? null : _toLook,
            ),
            if (compact) closeButton,
          ],
        ),
      ],
    );
  }

  /// The child being set up, above the second and third step.
  Widget _buildHeader() => Row(
        children: [
          Text(_avatar, style: const TextStyle(fontSize: 40)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              _name.text.trim().isEmpty
                  ? context.l10n.profileEditorLookTitle
                  : _name.text.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .headlineLarge
                  ?.copyWith(color: AppColors.profileColor(_colorIndex)),
            ),
          ),
        ],
      );

  Widget _buildLevelStep() {
    const columns = 3;
    const noteStyle = TextStyle(fontSize: 17, color: AppColors.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHeader(),
        const SizedBox(height: 12),
        Text(context.l10n.profileEditorClassTitle,
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        for (var row = 0; row < SchoolLevel.values.length; row += columns)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                for (final (i, level) in SchoolLevel.values
                    .skip(row)
                    .take(columns)
                    .indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _LevelButton(
                      key: Key('level-${level.name}'),
                      label: schoolLevelTitle(context.l10n, level),
                      selected: level == _level,
                      onTap: () => setState(() => _level = level),
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 6),
        // An IndexedStack is as tall as its tallest child, so the room for the
        // longest list is there before anything is chosen and the dialog does
        // not jump under the finger.
        IndexedStack(
          index: _level?.index,
          children: [
            for (final level in SchoolLevel.values)
              Text(
                [
                  for (final group in LessonGroup.values)
                    if (visibleGroupsFor(level).contains(group))
                      groupTitle(context.l10n, group),
                ].join(', '),
                style: const TextStyle(fontSize: 17, color: AppColors.text),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(context.l10n.profileEditorClassNote, style: noteStyle),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              icon: const Icon(Icons.arrow_back, size: 26),
              label: Text(context.l10n.profileEditorLookTitle),
              onPressed: () => setState(() => _step = _Step.look),
            ),
            const SizedBox(width: 16),
            FilledButton(
              onPressed: _level == null ? null : _save,
              child: Text(context.l10n.profileEditorSave),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLookStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHeader(),
        const SizedBox(height: 16),
        Text(context.l10n.profileEditorPicture, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final emoji in avatarChoices)
              _ChoiceChip(
                selected: emoji == _avatar,
                onTap: () => setState(() => _avatar = emoji),
                child: Text(emoji, style: const TextStyle(fontSize: 34)),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Text(context.l10n.profileEditorColor, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < AppColors.profile.length; i++)
              _ChoiceChip(
                selected: i == _colorIndex,
                onTap: () => setState(() => _colorIndex = i),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.profileColor(i),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (widget.allowRename)
              TextButton.icon(
                icon: const Icon(Icons.arrow_back, size: 26),
                label: Text(context.l10n.profileEditorChangeName),
                onPressed: () => setState(() => _step = _Step.name),
              )
            else
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.l10n.commonCancel),
              ),
            const SizedBox(width: 16),
            if (_creating)
              FilledButton(
                onPressed: () => setState(() => _step = _Step.level),
                child: Text(context.l10n.profileEditorNext),
              )
            else
              FilledButton(
                onPressed: _save,
                child: Text(context.l10n.profileEditorSave),
              ),
          ],
        ),
      ],
    );
  }
}

/// One school class to choose.
class _LevelButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LevelButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary.withValues(alpha: 0.12) : null,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.divider,
              width: selected ? 3 : 1.5,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  const _ChoiceChip({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.12) : null,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
            width: selected ? 3 : 1.5,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      ),
    );
  }
}

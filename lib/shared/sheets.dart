/// 아래에서 올라오는 확인, 로그인 안내, 그룹 시트.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import 'widgets.dart';

Future<T?> showAppSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  Color barrier = const Color(0x7312343B),
  EdgeInsets padding = const EdgeInsets.fromLTRB(16, 20, 16, 16),
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    barrierColor: barrier,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: padding,
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}

class _SheetBody extends StatelessWidget {
  const _SheetBody({
    required this.title,
    required this.confirm,
    required this.onConfirm,
    this.message,
    this.child,
    this.cancel = '취소',
    this.danger = false,
    this.messageGap = 6,
  });

  final double messageGap;
  final String title;
  final String? message;
  final Widget? child;
  final String cancel;
  final String confirm;
  final VoidCallback? onConfirm;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: ts(15, weight: FontWeight.w700)),
        if (message != null) ...[
          SizedBox(height: messageGap),
          Text(
            message!,
            style: ts(12.5, color: AppColors.secondary, height: 1.6),
          ),
        ],
        if (child != null) ...[const SizedBox(height: 10), child!],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: AppButton(
                cancel,
                kind: ButtonKind.outline,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AppButton(
                confirm,
                kind: danger ? ButtonKind.dangerSolid : ButtonKind.primary,
                onPressed: onConfirm,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Future<bool> confirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  bool danger = false,
}) async {
  final ok = await showAppSheet<bool>(
    context,
    (context) => _SheetBody(
      title: title,
      message: message,
      confirm: confirm,
      danger: danger,
      onConfirm: () => Navigator.pop(context, true),
    ),
  );
  return ok ?? false;
}

/// 로그인이 필요한 기능을 누르면 확인합니다. 로그인 상태면 true.
Future<bool> requireLogin(BuildContext context, WidgetRef ref) async {
  if (ref.read(sessionProvider).loggedIn) return true;
  final ok = await showAppSheet<bool>(
    context,
    (context) => _SheetBody(
      title: '로그인 후 쓸 수 있어요',
      message: '좋아요, 북마크, 기록은 계정에 저장돼요.',
      cancel: '닫기',
      confirm: 'Google로 연동',
      messageGap: 4,
      onConfirm: () => Navigator.pop(context, true),
    ),
    // 캔버스 .lgs: 뒤 어둡게 .4, 안쪽 18/16/18.
    barrier: const Color(0x6612343B),
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
  );
  if (ok != true || !context.mounted) return false;
  return signInWithToast(context, ref);
}

/// Google 로그인 창을 띄우고, 실패하면 안내합니다. 로그인하면 true.
Future<bool> signInWithToast(BuildContext context, WidgetRef ref) async {
  try {
    return await ref.read(sessionProvider.notifier).logIn();
  } catch (_) {
    if (context.mounted) showToast(context, '로그인하지 못했어요. 잠시 뒤에 다시 해 주세요');
    return false;
  }
}

/// 이름만 받는 시트(새 그룹, 이름 바꾸기).
Future<String?> nameSheet(
  BuildContext context, {
  required String title,
  required String confirm,
  String initial = '',
}) {
  return showAppSheet<String>(
    context,
    (context) => _NameSheet(title: title, confirm: confirm, initial: initial),
  );
}

class _NameSheet extends StatefulWidget {
  const _NameSheet({
    required this.title,
    required this.confirm,
    required this.initial,
  });

  final String title;
  final String confirm;
  final String initial;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    void submit() => Navigator.pop(context, name);
    return _SheetBody(
      title: widget.title,
      confirm: widget.confirm,
      onConfirm: name.isEmpty ? null : submit,
      child: TextField(
        controller: _name,
        autofocus: true,
        maxLength: 20,
        decoration: const InputDecoration(hintText: '그룹 이름', counterText: ''),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (_name.text.trim().isNotEmpty) {
            Navigator.pop(context, _name.text.trim());
          }
        },
      ),
    );
  }
}

/// "어느 그룹에 담을까요?"
Future<void> groupPickerSheet(BuildContext context, String cardId) {
  return showAppSheet<void>(context, (context) => _GroupPicker(cardId));
}

class _GroupPicker extends ConsumerStatefulWidget {
  const _GroupPicker(this.cardId);

  final String cardId;

  @override
  ConsumerState<_GroupPicker> createState() => _GroupPickerState();
}

class _GroupPickerState extends ConsumerState<_GroupPicker> {
  late final _picked = {
    for (final g in ref.read(libraryProvider).groups)
      if (g.cardIds.contains(widget.cardId)) g.id,
  };

  Future<void> _create() async {
    final library = ref.read(libraryProvider.notifier);
    final name = await nameSheet(context, title: '새 그룹', confirm: '만들기');
    if (name == null || !mounted) return;
    setState(() => _picked.add(library.addGroup(name)));
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(libraryProvider).groups;
    return _SheetBody(
      title: '어느 그룹에 담을까요?',
      confirm: '완료',
      onConfirm: () {
        ref
            .read(libraryProvider.notifier)
            .setCardGroups(widget.cardId, _picked);
        Navigator.pop(context);
      },
      child: Container(
        constraints: const BoxConstraints(maxHeight: 260),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        ),
        child: Material(
          color: AppColors.card,
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              for (final g in groups) ...[
                ListRow(
                  title: g.name,
                  subtitle: '카드 ${g.cardIds.length}개',
                  leading: CheckMark(_picked.contains(g.id)),
                  trailing: const SizedBox.shrink(),
                  onTap: () => setState(() {
                    if (!_picked.remove(g.id)) _picked.add(g.id);
                  }),
                ),
                const Divider(),
              ],
              InkWell(
                onTap: _create,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    '+ 새 그룹',
                    style: ts(
                      13.5,
                      weight: FontWeight.w700,
                      color: AppColors.mintDark,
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
}

class CheckMark extends StatelessWidget {
  const CheckMark(this.on, {super.key});

  final bool on;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? AppColors.mint : AppColors.card,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: on ? AppColors.mint : AppColors.dashed,
          width: 1.5,
        ),
      ),
      child: on
          ? const AppIcon(AppIcons.check, size: 15, color: Colors.white)
          : null,
    );
  }
}

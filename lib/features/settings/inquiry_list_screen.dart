import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../data/models.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';

/// 문의 내역(읽기 전용).
class InquiryListScreen extends ConsumerStatefulWidget {
  const InquiryListScreen({super.key});

  @override
  ConsumerState<InquiryListScreen> createState() => _InquiryListScreenState();
}

class _InquiryListScreenState extends ConsumerState<InquiryListScreen> {
  final _open = <int>{};

  @override
  Widget build(BuildContext context) {
    final inquiries = ref.watch(inquiriesProvider);
    return Scaffold(
      appBar: const SubBar(title: '문의 내역'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
        children: [
          for (final status in InquiryStatus.values)
            if (inquiries.any((q) => q.status == status)) ...[
              SectionHeader(status.section),
              ListCard(
                children: [
                  for (final q in inquiries.where((q) => q.status == status))
                    _row(q),
                ],
              ),
              const SizedBox(height: 18),
            ],
          if (inquiries.isEmpty)
            const EmptyNote('보낸 문의가 없어요', icon: AppIcons.chatCircleText),
        ],
      ),
    );
  }

  Widget _row(Inquiry q) {
    final open = _open.contains(q.id);
    final (background, color, border) = switch (q.status) {
      InquiryStatus.answered => (
        AppColors.mintBackground,
        AppColors.mintDark,
        null,
      ),
      InquiryStatus.received => (AppColors.soft, AppColors.secondary, null),
      InquiryStatus.resolved => (
        AppColors.card,
        AppColors.secondary,
        AppColors.line,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() {
            if (!_open.remove(q.id)) _open.add(q.id);
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Pill(
                  q.status.label,
                  size: 11,
                  background: background,
                  color: color,
                  borderColor: border,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(13.5, weight: FontWeight.w500),
                      ),
                      Text(q.kind, style: ts(11.5, color: AppColors.secondary)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                AppIcon(
                  open ? AppIcons.up : AppIcons.right,
                  size: 16,
                  color: AppColors.disabled,
                ),
              ],
            ),
          ),
        ),
        if (open)
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            decoration: const BoxDecoration(
              color: AppColors.soft,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Message('내 문의', q.text, AppColors.mintLine),
                const SizedBox(height: 8),
                if (q.reply != null)
                  _Message('관리자 답변', q.reply!, AppColors.line)
                else
                  Text(
                    '아직 답변 전이에요',
                    style: ts(11.5, color: AppColors.secondary),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => context.push(Routes.inquiry()),
                    child: Text(
                      '추가 문의하기',
                      style: ts(
                        12,
                        weight: FontWeight.w700,
                        color: AppColors.mintDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.from, this.text, this.border);

  final String from;
  final String text;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(from, style: ts(10.5, color: AppColors.secondary)),
          Text(text, style: ts(12.5, height: 1.6)),
        ],
      ),
    );
  }
}

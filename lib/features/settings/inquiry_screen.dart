import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/card_registry.dart';
import '../../shared/widgets.dart';
import '../../state/app_state.dart';

const _kinds = ['오류 신고', '제안', '기타'];
const _maxLength = 500;

/// 문의하기. 카드에서 신고하면 그 카드가 함께 붙습니다.
class InquiryScreen extends ConsumerStatefulWidget {
  const InquiryScreen({super.key, this.cardId});

  final String? cardId;

  @override
  ConsumerState<InquiryScreen> createState() => _InquiryScreenState();
}

class _InquiryScreenState extends ConsumerState<InquiryScreen> {
  final _text = TextEditingController();
  final _email = TextEditingController();
  var _kind = 0;

  @override
  void dispose() {
    _text.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (email.isNotEmpty && !RegExp(r'^\S+@\S+\.\S+$').hasMatch(email)) {
      showToast(context, '이메일 주소를 확인해 주세요');
      return;
    }
    final error = await ref
        .read(inquiriesProvider.notifier)
        .send(
          _kinds[_kind],
          _text.text.trim(),
          cardId: widget.cardId,
          email: email,
        );
    if (!mounted) return;
    if (error != null) {
      showToast(context, error);
      return;
    }
    showToast(context, '문의를 보냈어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final label = ts(12, weight: FontWeight.w700);
    final cardId = widget.cardId;
    return Scaffold(
      backgroundColor: AppColors.card,
      appBar: const SubBar(title: '문의하기'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
        children: [
          if (cardId != null) ...[
            CardBox(
              color: AppColors.soft,
              shadow: const [],
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('신고하는 카드', style: ts(10.5, color: AppColors.secondary)),
                  Text(
                    cardById(cardId).title,
                    style: ts(13, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          const SectionHeader('문의 종류'),
          Segmented(
            options: _kinds,
            selected: _kind,
            onChanged: (i) => setState(() => _kind = i),
          ),
          const SizedBox(height: 14),
          Text('내용', style: label),
          const SizedBox(height: 6),
          SizedBox(
            height: 130,
            child: TextField(
              controller: _text,
              expands: true,
              maxLines: null,
              maxLength: _maxLength,
              textAlignVertical: TextAlignVertical.top,
              onChanged: (_) => setState(() {}),
              style: ts(14, height: 1.6),
              decoration: const InputDecoration(
                hintText: '어떤 점이 궁금하거나 불편했는지 알려 주세요',
                counterText: '',
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_text.text.characters.length} / $_maxLength',
            textAlign: TextAlign.right,
            style: ts(11.5, color: AppColors.secondary),
          ),
          const SizedBox(height: 14),
          Text('답변 받을 이메일 (선택)', style: label),
          const SizedBox(height: 6),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            style: ts(14),
            decoration: const InputDecoration(
              hintText: '이메일이 없으면 앱 안 문의 내역에서 봐요',
            ),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        // 키보드가 올라와도 보내기 버튼이 보이게 합니다.
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: BottomBar(
          child: AppButton(
            '보내기',
            onPressed: _text.text.trim().isEmpty ? null : _send,
          ),
        ),
      ),
    );
  }
}

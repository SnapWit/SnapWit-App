/// 서버가 붙기 전까지 쓰는 임시 데이터(퀴즈, 출처, 문의). 카드는 서버에서 받습니다.
library;

import 'models.dart';

const dailyQuestions = [
  Question(
    title: '문어의 심장 개수',
    text: '문어의 심장은 세 개다.',
    answers: ['O'],
    explanation: '맞아요. 두 개는 아가미로, 하나는 온몸으로 피를 보내요. 헤엄칠 때는 온몸으로 보내는 심장이 멈춰서 문어는 걷는 걸 더 좋아해요.',
  ),
  Question(
    title: '꿀의 항균 물질',
    text: '꿀 속 효소가 포도당을 분해하며 만드는 항균 물질은 과산화○○',
    answers: ['수소', '과산화수소'],
    explanation:
        '꿀 속 효소가 포도당을 분해하면 과산화수소가 조금씩 만들어져요. 여기에 낮은 수분과 산성이 더해져 세균이 자라기 어려워요.',
    isOx: false,
  ),
  Question(
    title: '여름철 에펠탑 높이',
    text: '에펠탑은 여름에 조금 더 높아진다.',
    answers: ['O'],
    explanation: '맞아요. 철이 열을 받으면 늘어나서 더운 날에는 최대 십몇 센티미터까지 높아질 수 있어요.',
  ),
  Question(
    title: '번개가 치는 곳',
    text: '번개는 같은 곳에 두 번 치지 않는다.',
    answers: ['X'],
    explanation: '아니에요. 높고 뾰족한 건물에는 번개가 자주 쳐요. 미국 엠파이어 스테이트 빌딩에는 한 해 스무 번 안팎으로 친다고 알려져 있어요.',
  ),
  Question(
    title: '바나나의 정체',
    text: '바나나는 나무가 아니라 풀이다.',
    answers: ['O'],
    explanation: '맞아요. 나무처럼 보이는 줄기는 사실 잎자루가 겹친 거예요.',
  ),
];

const bonusQuestions = [
  Question(
    title: '상어의 뼈',
    text: '상어의 몸은 딱딱한 뼈로 지탱한다.',
    answers: ['X'],
    explanation: '아니에요. 상어는 말랑한 연골로 몸을 지탱하는 연골어류예요.',
  ),
  Question(
    title: '로마의 빨래',
    text: '로마인은 소변 속 이 성분으로 때를 뺐어요.',
    answers: ['암모니아'],
    explanation: '소변의 암모니아가 때를 빼는 데 쓰였어요.',
    isOx: false,
  ),
  Question(
    title: '문어의 피 색',
    text: '문어의 피는 푸른빛이다.',
    answers: ['O'],
    explanation: '맞아요. 산소를 나르는 단백질이 철 대신 구리를 쓰기 때문이에요.',
  ),
  Question(
    title: '문어의 피 속 금속',
    text: '문어의 피를 푸르게 만드는 금속은?',
    answers: ['구리'],
    explanation: '문어의 산소 운반 단백질은 구리를 써요.',
    isOx: false,
  ),
  Question(
    title: '꿀의 수분',
    text: '꿀은 물이 절반을 넘는다.',
    answers: ['X'],
    explanation: '아니에요. 꿀의 물은 약 17퍼센트 정도예요.',
  ),
  Question(
    title: '굳은 꿀',
    text: '하얗게 굳은 꿀은 상한 것이다.',
    answers: ['X'],
    explanation: '아니에요. 포도당이 작은 결정으로 변한 거예요.',
  ),
  Question(
    title: '에펠탑의 재료',
    text: '에펠탑은 주로 어떤 금속으로 만들어졌을까요?',
    answers: ['철'],
    explanation: '약 1만 800톤의 철로 만들어졌어요.',
    isOx: false,
  ),
  Question(
    title: '레일의 틈',
    text: '철도 레일의 틈은 더운 날 휘지 않게 하려는 것이다.',
    answers: ['O'],
    explanation: '맞아요. 금속이 늘어날 자리를 미리 만들어 두는 거예요.',
  ),
  Question(
    title: '피뢰침',
    text: '번개를 안전하게 땅으로 보내 주는 장치는?',
    answers: ['피뢰침'],
    explanation: '피뢰침이 번개를 안전하게 땅으로 보내 줘요.',
    isOx: false,
  ),
  Question(
    title: '아기와 꿀',
    text: '돌 전의 아기에게는 꿀을 먹이지 않는 게 안전하다.',
    answers: ['O'],
    explanation: '맞아요. 아주 적은 양의 세균 포자가 있을 수 있어요.',
  ),
];

/// 관심 분야 28개. 12개씩 한 쪽입니다.
const allFields = [
  '철학', '종교', '사회', '정치', '법', '경제', '교육', '민속', '언어', '수학', '물리', '화학', //
  '천문·우주',
  '지구·환경',
  '생물',
  '동물',
  '식물',
  '의학·인체',
  '기술',
  '공학',
  '건축',
  '음식',
  '예술',
  '음악',
  '스포츠', '역사', '지리', '문학',
];

const portalSites = [
  SourceSite('위키백과', 'wikipedia.org'),
  SourceSite('한국민족문화대백과', 'encykorea.aks.ac.kr'),
  SourceSite('국립중앙박물관', 'museum.go.kr'),
  SourceSite('NASA', 'nasa.gov'),
  SourceSite('네이버 지식백과', 'terms.naver.com'),
  SourceSite('나무위키', 'namu.wiki'),
];

const sampleInquiries = [
  Inquiry(
    id: 1,
    kind: '오류 신고',
    text: '문어 카드에서 심장 위치 설명이 헷갈려요.',
    status: InquiryStatus.answered,
    reply: '알려 주셔서 고마워요. 두 개는 아가미 옆, 하나는 몸 가운데에 있다는 설명으로 다듬을게요.',
  ),
  Inquiry(
    id: 2,
    kind: '제안',
    text: '카드를 노래 가사처럼 크게 볼 수 있으면 좋겠어요.',
    status: InquiryStatus.received,
  ),
  Inquiry(
    id: 3,
    kind: '기타',
    text: '북마크 그룹 이름을 바꾸고 싶어요.',
    status: InquiryStatus.resolved,
    reply: '그룹 화면 오른쪽 위 메뉴에서 이름을 바꿀 수 있어요.',
  ),
];

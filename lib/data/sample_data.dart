/// 서버가 붙기 전까지 쓰는 임시 데이터. 내용은 디자인 캔버스의 예시입니다.
library;

import 'models.dart';

const _wiki = CardSource('W', '위키백과', 'ko.wikipedia.org', '필수');
const _encyk = CardSource('K', '한국민족문화대백과', 'encykorea.aks.ac.kr', '권유');

TriviaCard _brief(
  int id,
  String title,
  String category,
  List<String> lines,
  int views,
  int likes, {
  String? newLabel,
}) => TriviaCard(
  id: id,
  title: title,
  categories: [category],
  oneLine: lines.first,
  summary: lines,
  shortBody: [lines.join(' ')],
  point: lines.last,
  body: [lines.join(' ')],
  sources: const [_wiki, _encyk],
  views: views,
  likes: likes,
  newLabel: newLabel,
);

final cards = <TriviaCard>[
  const TriviaCard(
    id: 0,
    title: '문어는 심장이 세 개예요',
    categories: ['과학', '동물'],
    keyword: '문어',
    oneLine: '두 개는 아가미로 피를 보내요.',
    summary: [
      '두 개는 아가미로 피를 보내요.',
      '나머지 하나는 온몸으로 피를 보내요.',
      '헤엄칠 때는 몸통 심장이 멈춰서 걷는 걸 더 좋아해요.',
    ],
    shortBody: [
      '문어의 피는 산소를 나르는 힘이 약해서 더 많은 힘이 필요해요. 그래서 아가미 쪽으로 보내는 심장 두 개와 온몸으로 보내는 심장 한 개가 나눠서 일해요.',
      '온몸으로 피를 보내는 심장은 헤엄칠 때 잠시 멈춰요. 그래서 문어는 오래 헤엄치면 지치고, 바닥을 걸어 다니는 쪽을 더 좋아해요.',
      '문어의 피가 푸른 이유는 산소를 나르는 단백질이 철 대신 구리를 쓰기 때문이에요. 구리를 쓰는 단백질은 차갑고 산소가 적은 깊은 바다에서 사람의 피보다 산소를 더 잘 나르는 편이에요.',
      '오징어와 낙지 같은 두족류도 비슷한 몸의 구조를 가지고 있어요. 이들은 모두 아가미 심장 두 개와 온몸 심장 한 개로 이루어진 순환계를 가지고 있어서, 사람처럼 심장 하나로 모든 일을 해내지 않아요.',
      '그래서 문어는 순간적으로 빠르게 움직일 수는 있지만 오래 달리는 건 어려워요. 위험할 때는 먹물을 뿜거나 몸의 색을 바꾸고, 좁은 틈으로 몸을 밀어 넣어 숨는 방법을 더 자주 써요.',
    ],
    point: '문어의 피는 사람과 달리 구리가 들어 있어서 푸른색이에요.',
    body: [
      '문어에게는 심장이 세 개 있어요. 두 개는 아가미 쪽에 하나씩 붙어 있고, 몸 안쪽을 지나온 피를 아가미로 보내 산소를 받게 해요. 나머지 하나는 산소를 가득 실은 피를 머리와 팔, 내장으로 보내요.',
      '문어의 피는 사람과 달리 푸른빛이에요. 산소를 나르는 단백질이 철 대신 구리를 쓰기 때문이에요. 구리를 쓰는 단백질은 차갑고 산소가 적은 깊은 바다에서 더 잘 일해요.',
      '헤엄칠 때는 온몸으로 피를 보내는 심장이 멈춰요. 그래서 문어는 금방 지치고, 바닥을 걸어 다니는 쪽을 더 좋아한다고 해요.',
    ],
    sources: [_wiki, CardSource('N', '국립해양생물자원관', 'mabik.re.kr', '권유'), _encyk],
    views: 12000,
    likes: 2400,
  ),
  const TriviaCard(
    id: 1,
    title: '꿀은 몇 천 년이 지나도 상하지 않아요',
    categories: ['과학', '음식'],
    keyword: '꿀',
    oneLine: '수분이 적고 산성이라 세균이 자라기 어려워요.',
    summary: [
      '수분이 아주 적어서 세균이 살기 어려워요.',
      '벌이 꿀에 넣는 효소가 약한 소독 효과를 만들어요.',
      '이집트 무덤에서 먹을 수 있는 꿀이 나왔다고 알려져 있어요.',
    ],
    shortBody: [
      '꿀은 대부분 당으로 이루어져 있고 물은 약 17퍼센트 정도예요. 이런 환경에서는 곰팡이와 세균이 번식하기 어려워요.',
      '뚜껑을 잘 닫아 습기가 들어가지 않게 하면 오래 두어도 먹을 수 있어요. 굳은 꿀은 따뜻한 물에 담가 녹이면 돼요.',
      '꿀이 굳는 건 포도당이 작은 결정으로 변하기 때문이에요. 상한 것이 아니라 온도가 낮아지거나 오래 두면 자연스럽게 생기는 현상이라, 중탕하듯 따뜻한 물에 천천히 담가 두면 다시 부드러워져요.',
      '다만 아기에게는 꿀을 먹이지 않는 게 안전해요. 꿀에는 아주 적은 양의 세균 포자가 있을 수 있는데, 면역이 약한 어린 아기에게는 문제가 될 수 있어서 보통 돌 이후에 먹도록 권해요.',
    ],
    point: '굳은 꿀은 상한 게 아니라 당이 결정으로 변한 거예요.',
    body: [
      '꿀은 대부분 당으로 이루어져 있고 물은 약 17퍼센트 정도예요. 이런 환경에서는 곰팡이와 세균이 번식하기 어려워요.',
      '꿀 속 효소가 포도당을 분해하면 과산화수소가 조금씩 만들어져요. 여기에 낮은 수분과 산성이 더해져 세균이 자라기 어려워요.',
    ],
    sources: [_wiki, CardSource('S', '바다 생물 이야기', 'science.example.kr')],
    views: 9800,
    likes: 1900,
  ),
  const TriviaCard(
    id: 2,
    title: '에펠탑은 여름에 조금 더 높아져요',
    categories: ['역사', '건축'],
    keyword: '열팽창',
    oneLine: '철이 열을 받으면 늘어나요.',
    summary: [
      '철은 더워지면 길이가 조금 늘어나요.',
      '여름에는 겨울보다 최대 약 15센티미터 더 높아져요.',
      '햇빛이 닿는 쪽이 더 늘어서 꼭대기가 살짝 기울기도 해요.',
    ],
    shortBody: [
      '물질은 온도가 올라가면 분자가 더 활발히 움직여서 부피가 커져요. 금속은 이 변화가 눈에 띄는 편이에요.',
      '다리와 철도 레일에는 일부러 틈이 있어서, 더운 날에도 휘어지지 않아요.',
      '에펠탑은 약 1만 800톤의 철로 만들어졌고, 높이는 약 330미터예요. 이렇게 큰 구조물은 온도가 1도만 변해도 길이가 눈에 보이지 않을 만큼 조금씩 달라지는데, 여름 한낮에는 그 차이가 모여 약 15센티미터가 돼요.',
      '이 때문에 건물과 다리를 설계할 때는 팽창 이음매라는 틈을 미리 만들어요. 틈이 없으면 더운 날 구조물이 서로 밀어서 휘거나 갈라질 수 있어서, 공학에서는 꼭 챙기는 기본 규칙이에요.',
    ],
    point: '에펠탑의 높이는 하루 중에도 햇빛 방향에 따라 조금씩 달라져요.',
    body: ['철이 열을 받으면 늘어나요. 더운 날에는 최대 십몇 센티미터 높아져요.'],
    sources: [_wiki, CardSource('E', 'Eiffel Tower', 'toureiffel.paris')],
    views: 8100,
    likes: 1600,
  ),
  _brief(
    3,
    '모나리자에는 눈썹이 없다고요?',
    '예술',
    ['눈썹이 처음부터 없었다는 이야기와 복원 중 사라졌다는 이야기가 있어요.'],
    320,
    12,
    newLabel: '방금',
  ),
  _brief(
    4,
    '로마 사람들은 소변으로 빨래를 했어요',
    '역사',
    ['로마인은 소변의 암모니아로 때를 뺐어요.', '빨래집에는 소변 항아리가 놓여 있었어요.'],
    150,
    8,
    newLabel: '10분 전',
  ),
  _brief(
    5,
    '번개는 같은 곳에 여러 번 쳐요',
    '과학',
    ['높고 뾰족한 곳에 자주 쳐요.', '피뢰침이 안전하게 땅으로 보내 줘요.'],
    2100,
    540,
  ),
  _brief(
    6,
    '바나나는 나무가 아니라 풀이에요',
    '음식',
    ['나무처럼 보이는 줄기는 사실 잎자루가 겹친 거예요.'],
    1500,
    310,
  ),
  _brief(
    7,
    '상어에게는 딱딱한 뼈가 없어요',
    '동물',
    ['뼈 대신 말랑한 연골로 몸을 지탱하는 연골어류예요.'],
    980,
    205,
  ),
];

TriviaCard cardById(int id) => cards[id];

const dailyQuestions = [
  Question(
    title: '문어의 심장 개수',
    text: '문어의 심장은 세 개다.',
    answers: ['O'],
    explanation: '맞아요. 두 개는 아가미로, 하나는 온몸으로 피를 보내요. 헤엄칠 때는 온몸으로 보내는 심장이 멈춰서 문어는 걷는 걸 더 좋아해요.',
    cardId: 0,
  ),
  Question(
    title: '꿀의 항균 물질',
    text: '꿀 속 효소가 포도당을 분해하며 만드는 항균 물질은 과산화○○',
    answers: ['수소', '과산화수소'],
    explanation:
        '꿀 속 효소가 포도당을 분해하면 과산화수소가 조금씩 만들어져요. 여기에 낮은 수분과 산성이 더해져 세균이 자라기 어려워요.',
    cardId: 1,
    isOx: false,
  ),
  Question(
    title: '여름철 에펠탑 높이',
    text: '에펠탑은 여름에 조금 더 높아진다.',
    answers: ['O'],
    explanation: '맞아요. 철이 열을 받으면 늘어나서 더운 날에는 최대 십몇 센티미터까지 높아질 수 있어요.',
    cardId: 2,
  ),
  Question(
    title: '번개가 치는 곳',
    text: '번개는 같은 곳에 두 번 치지 않는다.',
    answers: ['X'],
    explanation: '아니에요. 높고 뾰족한 건물에는 번개가 자주 쳐요. 미국 엠파이어 스테이트 빌딩에는 한 해 스무 번 안팎으로 친다고 알려져 있어요.',
    cardId: 5,
  ),
  Question(
    title: '바나나의 정체',
    text: '바나나는 나무가 아니라 풀이다.',
    answers: ['O'],
    explanation: '맞아요. 나무처럼 보이는 줄기는 사실 잎자루가 겹친 거예요.',
    cardId: 6,
  ),
];

const bonusQuestions = [
  Question(
    title: '상어의 뼈',
    text: '상어의 몸은 딱딱한 뼈로 지탱한다.',
    answers: ['X'],
    explanation: '아니에요. 상어는 말랑한 연골로 몸을 지탱하는 연골어류예요.',
    cardId: 7,
  ),
  Question(
    title: '로마의 빨래',
    text: '로마인은 소변 속 이 성분으로 때를 뺐어요.',
    answers: ['암모니아'],
    explanation: '소변의 암모니아가 때를 빼는 데 쓰였어요.',
    cardId: 4,
    isOx: false,
  ),
  Question(
    title: '문어의 피 색',
    text: '문어의 피는 푸른빛이다.',
    answers: ['O'],
    explanation: '맞아요. 산소를 나르는 단백질이 철 대신 구리를 쓰기 때문이에요.',
    cardId: 0,
  ),
  Question(
    title: '문어의 피 속 금속',
    text: '문어의 피를 푸르게 만드는 금속은?',
    answers: ['구리'],
    explanation: '문어의 산소 운반 단백질은 구리를 써요.',
    cardId: 0,
    isOx: false,
  ),
  Question(
    title: '꿀의 수분',
    text: '꿀은 물이 절반을 넘는다.',
    answers: ['X'],
    explanation: '아니에요. 꿀의 물은 약 17퍼센트 정도예요.',
    cardId: 1,
  ),
  Question(
    title: '굳은 꿀',
    text: '하얗게 굳은 꿀은 상한 것이다.',
    answers: ['X'],
    explanation: '아니에요. 포도당이 작은 결정으로 변한 거예요.',
    cardId: 1,
  ),
  Question(
    title: '에펠탑의 재료',
    text: '에펠탑은 주로 어떤 금속으로 만들어졌을까요?',
    answers: ['철'],
    explanation: '약 1만 800톤의 철로 만들어졌어요.',
    cardId: 2,
    isOx: false,
  ),
  Question(
    title: '레일의 틈',
    text: '철도 레일의 틈은 더운 날 휘지 않게 하려는 것이다.',
    answers: ['O'],
    explanation: '맞아요. 금속이 늘어날 자리를 미리 만들어 두는 거예요.',
    cardId: 2,
  ),
  Question(
    title: '피뢰침',
    text: '번개를 안전하게 땅으로 보내 주는 장치는?',
    answers: ['피뢰침'],
    explanation: '피뢰침이 번개를 안전하게 땅으로 보내 줘요.',
    cardId: 5,
    isOx: false,
  ),
  Question(
    title: '아기와 꿀',
    text: '돌 전의 아기에게는 꿀을 먹이지 않는 게 안전하다.',
    answers: ['O'],
    explanation: '맞아요. 아주 적은 양의 세균 포자가 있을 수 있어요.',
    cardId: 1,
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
    cardId: 0,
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

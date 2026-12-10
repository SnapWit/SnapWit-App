/// 서버에서 받기 전, 또는 받지 못했을 때 쓰는 기본 목록(분야, 출처).
library;

import 'models.dart';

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

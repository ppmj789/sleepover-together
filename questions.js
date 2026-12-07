// 퀴즈 문항. id는 한 번 정하면 바꾸지 마세요 (응답이 id로 저장됩니다).
// 문구는 언제든 고쳐도 됩니다.
//   kind 'ab' : 밸런스 게임 (A 를 고르면 true, B 면 false)
//   kind 'ox' : 해 본 적 있다 (O 면 true, X 면 false)
// 당일에는 "우리 팀에서 A(또는 O)는 몇 명?" 을 맞혀요.

export const OX = [
  { id: 'q1', kind: 'ab', group: '밸런스 게임', a: '연봉 2배 + 주 6일 출근', b: '지금 연봉 + 주 4일 출근' },
  { id: 'q2', kind: 'ab', group: '밸런스 게임', a: '10년 전으로 돌아가 다시 살기', b: '지금 그대로 10억 받기' },
  { id: 'q3', kind: 'ab', group: '밸런스 게임', a: '나는 아침형 인간', b: '나는 저녁형 인간' },
  { id: 'q4', kind: 'ab', group: '밸런스 게임', a: '1년 해외 출장', b: '1년 풀 재택' },
  { id: 'q5', kind: 'ox', group: '해 본 적 있다', text: '혼자 고깃집에 가 본 적 있다' },
  { id: 'q6', kind: 'ox', group: '해 본 적 있다', text: '연예인을 1m 안에서 본 적 있다' },
  { id: 'q7', kind: 'ox', group: '해 본 적 있다', text: '서울역에서 길 잃은 외국인에게 길을 알려 준 적 있다' },
  { id: 'q8', kind: 'ox', group: '해 본 적 있다', text: '교통카드 찍었는데 개찰구가 안 열려서 몸으로 부딪혀 본 적 있다' },
  { id: 'q9', kind: 'ox', group: '해 본 적 있다', text: '팀 단톡방에 개인 메시지를 잘못 보내 본 적 있다' },
];

// 문항 한 줄 표시용 (A vs B 또는 문장)
export const qText = (q) => (q.kind === 'ab' ? `${q.a} vs ${q.b}` : q.text);
export const marks = (q) => (q.kind === 'ab' ? ['A', 'B'] : ['O', 'X']);

// "우리 팀에서 ○○할 것 같은 사람" 지목 투표
export const VOTES = [
  { id: 'v1', text: '좀비 사태 때 제일 오래 살아남을 사람' },
  { id: 'v2', text: '내일 아침 제일 먼저 일어나 있을 사람' },
  { id: 'v3', text: '카톡 답장이 제일 빠른 사람' },
  { id: 'v4', text: '카드 게임에서 제일 많이 잃을 사람' },
];

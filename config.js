// ============== 설정 (여기만 고치면 됩니다) ==============
export const CONFIG = {
  // Supabase → Project Settings → API
  SUPABASE_URL: 'https://kkkmsnyiwliovitsmsmw.supabase.co',
  // anon public 키 또는 sb_publishable_… 키 (service_role / secret 키는 절대 넣지 마세요)
  SUPABASE_KEY: 'sb_publishable_XivLnC4gw_Zn31IuzL0n_Q_pC236XIT',

  GIFT_LIMIT: 20000,                       // 선물 상한 (원, 미만)
  DEADLINE: '2026-12-09T23:59:59+09:00',   // 이 시각 이후 제출 버튼이 '마감'

  // 참가 멤버 (지목 투표 보기 · 이름 자동완성 · 슬라이드 출석부)
  MEMBERS: ['박미지', '김성우', '응웬탄항', '이용희', '곽미화', '박진형', '이대건', '정서영', '박상민'],

  // 숙소 (가정통신문 · 슬라이드에 같이 쓰임)
  PLACE_NAME: '프란시스',
  PLACE_ADDRESS: '인천광역시 영종구 운서동 3060-22 203호',   // 지번
  PLACE_ROAD: '인천광역시 영종구 운서로7번길 19',                    // 도로명
  PLACE_MAP: 'https://map.naver.com/p/search/%EC%9D%B8%EC%B2%9C%EA%B4%91%EC%97%AD%EC%8B%9C%20%EC%98%81%EC%A2%85%EA%B5%AC%20%EC%9A%B4%EC%84%9C%EB%A1%9C7%EB%B2%88%EA%B8%B8%2019',
};

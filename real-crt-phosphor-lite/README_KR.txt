Real CRT Phosphor Lite v1.5.0 - 휴대용 기기·약한 GPU를 위한 가벼운 판
제작: 건군. AI로 만든 작업물: 코드 대부분은 AI(Claude, ChatGPT)가 작성. LICENSE_KR.txt 참고.

Real CRT Phosphor(에퍼처 그릴)와 같은 모습, GPU의 셰이더 작업은 약 45% 적음.
  ROG Ally(1080p) GPU 사용률: 1배 화면 21.9% -> 13.5%, PS1 3배 27.3% -> 18.5%.
  스크린샷을 나란히 놓고 봐도 같아 보임(밝기 차이 3% 이내).

설치: 이 real-crt-phosphor-lite 폴더를 RetroArch/shaders/shaders_slang/ 에 복사 (real-crt-phosphor 옆).
불러오기: 퀵 메뉴 > 셰이더 > 불러오기 > real-crt-phosphor-lite/presets/
  기존 프리셋 이름 끝에 -lite 가 붙은 것이 같은 값의 라이트판입니다.
  presets/4K/    4k-base-lite, 4k-sfc-lite, 4k-ps1-lite, 4k-psp-lite, 4k-ps2-lite, 4k-ps2-2d-lite (+ -slot-lite)
  presets/Ally/  ally-base-lite, ally-sfc-lite, ally-ps1-lite, ally-psp-lite, ally-ps2-lite, ally-ps2-2d-lite (+ -slot-lite)
  presets/GBA/   gba-light/medium/strong-lite = 색만, gba-crt-light/medium/strong-lite = 색 + 라이트 CRT

라이트판에 없는 것:
  - 화면 곡률, 잔상
  - up2x / up3x / up4x 프리셋 (내부 해상도 2~4배는 자동으로 처리됨)
  - v1.5의 새 슬롯 마스크(RF·컴포지트 느낌 포함). -slot-lite 프리셋은 예전의 단순한 슬롯 마스크입니다.

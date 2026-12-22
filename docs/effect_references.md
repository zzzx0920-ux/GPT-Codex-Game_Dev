# 이펙트 레퍼런스와 전체 교체 기록 (2026-12-22)

`vfx/`의 이펙트를 직접 만든 것에서 **완성된 MIT 이펙트**로 바꾸면서, 이펙트마다 무엇을 보고 골랐고 어떻게 맞췄는지 적은 문서입니다. 아래 글과 작품은 링크로만 참고했고 그림이나 파일은 가져오지 않았습니다. 실제로 들어 있는 파일은 맨 아래 표의 MIT 에셋뿐입니다.

## 이펙트별 레퍼런스

### 폭발 · `vfx/extras/explosion.tscn`
- **레퍼런스:** [Overwatch풍 유탄 폭발 분해 (realtimevfx)](https://realtimevfx.com/t/stylized-frag-launcher-explosion-overwatch-inspiration-breakdown-posted/1894?page=2). 섬광은 2~3프레임만 보이고, 레이어 시작 시점도 서로 2~3프레임씩만 어긋난다. 연기는 거의 처음부터 끝까지 뒤를 채운다.
- **함께 볼 것:** [League of Legends풍 폭발 (80.lv)](https://80.lv/articles/creating-league-of-legends-inspired-explosion-vfx-with-ue5), [Godot 4 폭발 만들기 (gennai)](https://kai777123.github.io/gennai-vfx/explosion-effect-godot-4.html)
- **적용:** PYROLUX `explosion_grenade`. 짧은 섬광, 화염 덩어리, 불티, 바닥 고리, 오래 남는 연기 순서가 위 구조와 같다. 크기만 0.45배.

### 투사체: 시전 → 비행 → 명중 · `ElementVfx`
- **레퍼런스:** [Stylized Projectile VFX (ArtStation, zoinn)](https://zoinn.artstation.com/projects/qJ5xVP). 충전·비행·충돌 세 단계로 나누고, 충돌과 충격파는 Smooth Step으로 침식시킨다. [젤다풍 전투 VFX (80.lv)](https://80.lv/articles/creating-stylized-combat-vfx-in-the-zelda-style/)는 동작 앞의 충전과 뒤의 여운이 있어야 화면을 읽을 시간이 생긴다고 정리한다.
- **적용:** 원소마다 시전(작게) → 비행 → 명중(크게)을 유지했다. 시전은 같은 완성 이펙트를 작은 크기로 쓴다.

### 물 · `vfx/elements/water/`
- **레퍼런스:** [아바타풍 레이어드 물 VFX (80.lv)](https://80.lv/articles/making-layered-water-vfx-inspired-by-avatar-the-last-airbender). 여러 단계의 파랑을 겹치고, 거품은 물과 공기가 가장 많이 섞이는 곳에 둔다. 마지막 물보라부터 만들고 앞 단계를 맞췄다. [게임 물 이펙트의 성질 (VFX Apprentice)](https://www.vfxapprentice.com/blog/everything-know-about-water-fx)
- **적용:** UNDALUX 물탄. 원본이 작아서 `launch()`에서 2배로 키운다. 무료판이라 물보라가 가늘다.

### 얼음 · `vfx/elements/ice/`
- **레퍼런스:** [얼음 가시 VFX 제작 (80.lv)](https://80.lv/articles/ice-spikes-vfx-production-tips-and-tricks). 큰 움직임을 먼저 잡고 가시 묶음마다 시차를 준다. 작은 파편과 눈이 폭발을 받쳐 주고, 냉기 안개가 남아 차가움을 전한다.
- **적용:** GLACILUX 얼음창 → 파편·서리·안개. 창이 비행 지점보다 앞에 그려지므로 **창끝이 닿을 때** 명중하도록 비행 거리를 창 길이만큼 줄였다.

### 번개 · `vfx/elements/lightning/` (새 원소)
- **레퍼런스:** [Orson Favrel의 번개 분해 (realtimevfx)](https://realtimevfx.com/t/orson-favrel-vfx-sketchbook/22082/22). 한 번 칠 때 3~6줄기를 쓰되 주 줄기는 하나다. 명중점의 잔가지, 섬광, 파편, 전기 먼지를 더하고 밝기에 점멸 노이즈를 넣는다.
- **적용:** ARCFLUX 번개. 주 줄기 + 가지 + 재점멸이 원본에 들어 있다. 명중에는 EMP 고리와 타격 섬광을 겹친다.

### 불 · `vfx/fire/fire.tscn`, `vfx/elements/fire/`
- **레퍼런스:** [Godot 4 불 만들기 (gennai)](https://kai777123.github.io/gennai-vfx/fire-effect-godot-4.html), [GDQuest Stylized fire](https://github.com/gdquest-demos/godot-shaders)
- **적용:** 모닥불은 PYROLUX `fire_campfire`로 바꿨다. 흰 심 → 노랑 → 주황으로 색이 나뉘고 불꽃 혀가 보여 노란 덩어리로 뭉치지 않는다. GDQuest 불은 `fire_gdquest.tscn`으로 남겼다. 투사체는 PYROLUX 화염구.

### 공허 · `vfx/elements/void/`
- **적용:** GLYPHLUX 어둠탄. 어두운 연기 꼬리에 보라색 심과 고리.

### 검기 · `vfx/slash/`
- **레퍼런스:** [검기 분해 문서](slash_breakdown.md)의 Chop Chop, Godot TPS Demo, REEBOO, 그리고 [Godot 4 검 궤적 만들기 (gennai)](https://kai777123.github.io/gennai-vfx/sword-trail-godot-4.html)
- **적용:** EDGEFLUX `slash_crescent_azure`. 앞쪽(+X)을 향하게 돌리고 22도 기울였다. 반대로 베기는 원본의 `flip` 값을 쓴다.

### 내려찍기 · `vfx/slam/`
- **레퍼런스:** 얼음 가시 글의 "바닥이 먼저, 가시는 그다음" 순서와 폭발 분해의 "충격파가 가장 먼저"
- **적용:** 타격 섬광과 BLASTLUX 고리가 먼저 퍼지고, TERRALUX 균열 세 갈래가 뒤이어 갈라진다. BLASTLUX 먼지는 Compatibility에서 바닥에 닿는 부분이 잘려 보여 끄고 균열의 먼지를 쓴다.

### 범위 공격 · `vfx/ground_blast/`
- **레퍼런스:** [MOBA VFX 원칙](moba_vfx_principles.md)
- **적용:** 예고는 `GroundWarning`(Dezimos), 폭발은 ARCFLUX EMP. 둘 다 정확히 `radius`에서 끝나고 팀 색을 따른다.

## 바꾸지 않은 것

- **찌르기 (`vfx/thrust/`):** 재배포할 수 있는 완성 찌르기 이펙트를 찾지 못해 직접 만든 것을 유지했다.
- **`vfx/thrust`:** 장면을 이미 쓰는 곳이 있어 남겼다. 완성 에셋으로 만든 찌르기는 `StylizedVfx.play("thrust")`다.
- **`ElementVfx.attach_flight()`:** 완성 투사체는 스스로 날아가서, 게임 코드가 직접 움직이는 투사체에는 붙일 수 없다. 이 함수만 `vfx/handmade/`의 비행 이펙트를 쓴다.

직접 만든 옛 버전은 `vfx/handmade/`에 있고, 제작 과정은 [handmade_elements.md](handmade_elements.md), [slash_breakdown.md](slash_breakdown.md), [attack_breakdown.md](attack_breakdown.md)에 있습니다.

## 완성작·유튜브 레퍼런스

출시된 게임의 이펙트와 제작 영상입니다. 영상은 제목과 설명으로 골라 연결해 둔 것이고, 화면이나 파일을 가져오지는 않았습니다. 고도 튜토리얼에 딸린 텍스처는 대부분 재배포가 안 되거나 조건이 적혀 있지 않아 링크만 둡니다.

| 볼 것 | 영상 | 어디에 참고할지 |
| --- | --- | --- |
| 출시작 | [Official League of Legends VFX (재생목록)](https://www.youtube.com/playlist?list=PLXily77ZuhLFtfm7SWpS6g7sOAnCFpuod) | 전직 라이엇 작업자가 만든 실제 게임 이펙트. 스킬의 시전·비행·명중 |
| 출시작 해설 | [League of Legends: Real-Time 3D VFX (재생목록)](https://www.youtube.com/playlist?list=PLQD_sA-R5qVL-yPbKLyFCJBU-r2Nxlcbe) | 같은 게임 이펙트를 어떻게 만들었는지 |
| 출시작 해설 | [Spirit Fire Brand VFX - Behind the Scenes](https://www.youtube.com/watch?v=OczfR1UhMPg) | 손불꽃과 머리 장식의 불. `fire_ring`, `dark_orb` 색 단계 |
| 출시작 분석 | [Genshin Impact VFX: Mona Magic Breakdown](https://www.youtube.com/watch?v=IL4BCzW3bPs) | 원신 마법을 언리얼로 다시 만든 분해 |
| 포트폴리오 | [League of Effects Breakdown](https://www.youtube.com/watch?v=YAEK3LWeONQ) | 케빈 르로이의 팬아트 연작 분해 |
| 고도 완성작 | [Godot Can Look This Good?!](https://www.youtube.com/watch?v=qlw41KZ0SPQ) | 고도 4.7의 빔·폭발 등 스타일라이즈 모음 |
| 고도 제작 | [Fiery Slash 튜토리얼 (Priyansh Singh)](https://youtu.be/xV3y3iBSbvI) | **실제로 사용:** `fire_slash`. 소스가 MIT로 공개돼 있다 |
| 고도 제작 | [Muzzle Flash 미리보기 (Binbun)](https://www.youtube.com/watch?v=SUNMfRTa4Zc) | **실제로 사용:** `muzzle_flash`. CC0 |
| 고도 제작 | [Slash Effect](https://www.youtube.com/watch?v=Q3V5HIrO11Y), [Hits and Impacts](https://www.youtube.com/watch?v=uDjR7F-aOsc), [Fireball Projectile](https://www.youtube.com/watch?v=ECw8kK7xBIg) | GPU 파티클과 비주얼 셰이더로 검기·타격·화염구를 만드는 과정 |

## 들어 있는 완성 에셋

아래 표는 `vfx/` 기본 이펙트에 쓴 것입니다. `StylizedVfx`와 `GroundWarning`에 쓴 에셋과 출처는 [stylized_effects.md](stylized_effects.md)에 있습니다. 모두 MIT이며 각 폴더에 라이선스 파일이 있습니다. 이펙트 파일은 고치지 않았고, 씬에서 위치·크기와 Inspector 값만 바꿨습니다.

| 폴더 | 내용 | 출처 (커밋) |
| --- | --- | --- |
| `addons/edgeflux_fx` | 검기, 타격, 궤적 | [godot-4-free-vfx](https://github.com/kai777123/godot-4-free-vfx) (7549d83) |
| `addons/blastlux_fx` | 충격파 | 같은 저장소 |
| `addons/pyrolux_fx` | 폭발, 모닥불, 횃불 | 같은 저장소 |
| 〃 화염구 | `pyrolux_fireball_3d.gd`, `fireball*.tscn` 등 | [godot-4-free-fireball-vfx](https://github.com/kai777123/godot-4-free-fireball-vfx) (abf9ba4) |
| 〃 연기 | `pyrolux_smoke_3d.gd`, `smoke_*.tscn` 등 | [godot-4-free-smoke-vfx](https://github.com/kai777123/godot-4-free-smoke-vfx) (44903e8) |
| `addons/cinelux_fx` | 불씨탄 | godot-4-free-vfx |
| `addons/undalux_fx` | 물탄 | 같은 저장소 |
| `addons/glacilux_fx` | 얼음창, 얼음 파편 | 같은 저장소 |
| `addons/glyphlux_fx` | 어둠탄, 충돌 | 같은 저장소 |
| `addons/terralux_fx` | 땅 균열 | 같은 저장소 |
| `addons/arcflux_fx` | 번개, 레이저 | 같은 저장소 |
| 〃 EMP 고리 | `arcflux_emp_3d.gd`, `emp_pulse_*.tscn` 등 | [godot-4-free-shockwave-vfx](https://github.com/kai777123/godot-4-free-shockwave-vfx) (2eca2f4) |
| `addons/reeboo_vfx` | 타격, 검기, 획득 반짝임 | [reeboo-stylized-vfx-free](https://github.com/REEBO0/reeboo-stylized-vfx-free) |

화염구·연기·EMP는 같은 묶음의 별도 저장소에서 **없는 파일만** 더했습니다. 겹치는 파일은 godot-4-free-vfx 쪽을 씁니다.

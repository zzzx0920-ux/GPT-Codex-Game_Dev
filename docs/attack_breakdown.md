# 공격 이펙트 분해 — 올려베기 · 찌르기 · 내려찍기

> 이 문서는 직접 만든 버전(`vfx/handmade/`)의 분해입니다. 지금 `vfx/slash/`, `vfx/slam/`은 완성 에셋을 씁니다: [effect_references.md](effect_references.md)

![공격 단계별](images/attacks_overview.png)

[검기](slash_breakdown.md)와 같은 방식(메시 + 마스크 + 카드 + 조명 + AnimationPlayer 타임라인)으로 만들었습니다. 데모: `demo/combo_showcase.tscn` — 한 캐릭터가 5타 콤보를 씁니다.

## 올려베기 — 에셋 재사용

`vfx/handmade/slash/slash_rising.tscn`은 검기 씬을 **상속**하고 `Pivot`의 회전만 바꿉니다(아래에서 위로, 15° 비틀기). 메시·마스크·타임라인·조명이 전부 같고, 실제 게임에서 콤보 동작마다 같은 이펙트를 각도만 바꿔 쓰는 방식입니다.

## 찌르기 — `vfx/thrust/`

| 레이어 | 방식 | 시작 |
|---|---|---|
| Drill | **비틀린 원뿔 메시** (`thrust_cone_mesh.gd`, UV.x = 길이, UV.y = 둘레, 160° 비틀림) + 검기와 **같은 마스크·셰이더** → 머리가 앞으로 튀어나가고 꼬리 가시가 나선으로 감김 | 0.00s |
| Lines | 속도선: 진행 방향으로 늘린 카드 14개, 빠르게 앞으로 | 0.02s |
| TipFlash | 끝 섬광 카드 | 0.07s |
| Sparks | 끝에서 앞쪽으로 퍼지는 스파크 카드 12개 | 0.07s |
| Light | 금색 점광원, 0.07s 정점 → 0.35s 꺼짐 | – |

휘두름 곡선은 검기보다 더 급하게(`sweep_power 0.35`) 해서 "찌르는" 속도감을 냅니다.

## 내려찍기 — `vfx/handmade/slam/`

| 레이어 | 방식 | 시작 |
|---|---|---|
| Flash | 큰 섬광 카드 | 0.00s |
| Wave | **바닥 고리 메시**(호 메시 340°) + `vfx_ring_wave` 셰이더: 단단한 띠, 안쪽부터 노이즈로 찢어짐, 크기 곡선으로 0.3 → 2.1 | 0.00s |
| Debris | 파편 **큐브 메시** 14개, 툰 셰이딩, 회전하며 낙하 | 0.02s |
| Dust | 먼지 **카드** 14개, 알파 블렌드(`vfx_card_mix`), 2톤 툰 음영, 수명에 따라 모양이 깎이며 사라짐 | 0.05s |
| Wave2 | 두 번째 작은 충격파 | 0.08s |
| Crack | 바닥 균열 (`vfx_ground_mark`, 바닥에 깐 판): 처음엔 균열 안쪽이 빛나다 식고, 1.8초에 걸쳐 중심 쪽으로 사라짐 | 타임라인 |
| Light | 주황 점광원, 0.04s 정점 4.0 → 0.5s 꺼짐 | – |

카메라 흔들림은 이펙트가 아니라 **게임 코드**가 합니다(`combo_showcase.gd`: 내려찍기 순간 `_shake = 1.0`, 빠르게 감소). 실제 게임도 같은 방식으로 이펙트와 카메라를 분리합니다.

Decal 노드는 Compatibility 렌더러에서 지원되지 않아서, 균열은 바닥에 깐 판 + 셰이더로 만들었습니다(모든 렌더러에서 동작).

## 새로 추가된 공용 부품

| 파일 | 역할 |
|---|---|
| `vfx_card.gdshaderinc` | 카드 셰이더 본체: 카메라/속도 방향, 단단한 컷, 중심 색, 2톤 음영(`shade`), 수명에 따른 침식(`erode`) |
| `vfx_card.gdshader` / `vfx_card_mix.gdshader` | 같은 본체의 가산(빛) / 알파(먼지·연기) 버전 |
| `vfx_ring_wave.gdshader` | 바닥 충격파 |
| `vfx_ground_mark.gdshader` | 바닥 자국 (균열, 그을림) |
| `tools/gen_attack_textures.py` | 균열 마스크, 먼지 마스크 생성 |

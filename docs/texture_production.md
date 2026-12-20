# VFX 텍스처 제작 방식 — 조사 결과와 이 저장소의 방법

![텍스처 랩](images/texture_lab.png)

![이전과 이후](images/texture_before_after.png)

## 결론

예전 텍스처는 **흑백으로 딱 잘린 모양**이라 조잡해 보였습니다. 실무 텍스처는 한 장에 **그라디언트 정보**를 담고, 셰이더가 그 값을 **임계값**으로 잘라 모양·외곽선·사라지는 순서를 꺼내고, **램프(그라디언트 맵)**로 색을 입힙니다. 텍스처 하나로 크기·외곽선·애니메이션·색 변형이 모두 됩니다.

## 레퍼런스에서 찾은 기법

| 기법 | 내용 | 출처 |
|---|---|---|
| 알파 침식(Alpha Erosion) 텍스처 | 흑백 값 = 사라지는 순서. 임계값을 올리면 어두운 곳부터 깎여 나감. 손그림 + 모션 블러로 많이 만듦 | VFX Apprentice "Hand-Painted Textures for Stylized FX", realtimevfx Shannon McSheehan 글 |
| SDF(거리장) 텍스처 | 작은 흑백 그라디언트 하나로 매끈한 모양 + 임계값 하나 더로 외곽선, 임계값 애니메이션으로 플립북 없이 움직임 | HAWKED 코믹 스타일 VFX (Game Developer) |
| 노멀맵 툰 연기 | 구 묶음으로 퍼프를 미리 렌더링해 노멀·깊이를 저장, 4종을 한 장에. 게임에서는 카드에 노멀로 2톤 셰이딩 + 외곽선 | McGuire 외, "Real-Time Cartoon Rendering of Smoke" (SIGGRAPH 2004) |
| 램프 텍스처로 재사용 | 비싼 플립북은 그대로 두고 작은 색 램프 텍스처만 바꿔 연기·불 색을 변형 | Skull & Bones 연기 조명 글 (realtimevfx) |
| 흐르는 텍스처 + 마스크 | 메시 위로 텍스처를 흘리고 마스크로 모양을 잡음, 속도·방향을 레이어마다 다르게 | realtimevfx "VFX Basics" 시리즈, Shannon McSheehan 글 |
| 텍스처 종류 | 디퓨즈, LUT(램프), 침식, 플로우 / 만드는 법: 손그림, 사진 합성, 절차적 생성, 시뮬레이션 | GDC "How to (Not) Create Textures for VFX" |

## 이 저장소의 방법 — `tools/texture_lab.py`

손으로 그리는 대신 같은 원리를 코드로 만듭니다(모두 MIT, 외부 아트 없음).

| 텍스처 | 채널 | 만드는 법 | 셰이더 |
|---|---|---|---|
| `toon_smoke_atlas.png` (2×2) | RG 노멀, B 침식 순서, A SDF | 큰 구 1개 + 혹 7~10개를 겹쳐 앞면 깊이·노멀 렌더링 (McGuire 방식) | `vfx_toon_smoke`: 카드 회전에 맞춰 노멀 회전 → 3톤 + 외곽선, 침식 맵으로 덩어리째 사라짐 |
| `slash_sdf_mask.png` | R 모양 SDF(경계 0.5 → 심 1.0), G 붓 자국, B 노이즈 | 모양 마스크 → 거리 변환 + 칼날·머리 쪽 심 그라디언트, 줄무늬는 가로 모션 블러 | `vfx_slash_mask`: 임계값으로 모양·외곽선, 남은 값을 램프로 색칠, 후반에 붓 자국 따라 찢어짐 |
| `flare_sdf.png`, `spark_sdf.png` | SDF | 모양 → 거리 변환 | `vfx_card`: 임계값 0.5 = 모양, 0.7 = 흰 심 |
| `cell_noise.png` | 셀 노이즈 | 타일되는 보로노이, 둥근 셀 | 툰 스타일 깨짐 |
| `slash_ramp`, `gold_ramp`, `dust_ramp` | 램프 | 색 정지점 보간 | 램프만 바꾸면 같은 이펙트가 다른 색 |

다시 만들기: `python3 tools/texture_lab.py vfx/shared/textures vfx/slash`

## 2026-12-21: 불을 텍스처로 다시 만든 방법 (이후 스타일라이즈 기준으로 한 번 더 수정: 불혀 여러 개 + 3톤 램프, 위 표 참고)

![flame_shape_mask 채널: R 모양, G 왜곡 가중치, B 침식](images/flame_shape_mask_channels.png)

구 덩어리 불을 버리고 RiME 방식으로 바꿨습니다. `flame_shape_mask.png`(256×512, RGB) 한 장과 `vfx_flame.gdshader` 하나로 불 전체를 그립니다.

1. **R 모양**: 둥근 바닥 + 가늘어지는 혀 + 양옆 작은 혀 두 개. 내부 그라디언트는 아래·가운데가 뜨겁다(값이 높다).
2. **G 왜곡 가중치**: 바닥 0 → 끝 1. 노이즈가 바닥은 건드리지 않고 끝만 흔든다.
3. **B 침식**: 타일 노이즈. 끝부분부터 구멍이 난다.
4. 셰이더: 노이즈 두 장을 다른 속도로 위로 흘려 UV를 밀고 → R을 임계값으로 자르고 → 남은 값을 `bands` 단계로 끊어 `fire_ramp`로 칠한다. 카드는 Y축으로만 카메라를 향한다.
5. 같은 텍스처로 카드 3장(뒤: 크고 차갑게, 가운데, 앞: 임계값을 높여 뜨거운 심만).

다시 만들기: `python3 tools/element_textures.py vfx/shared/textures` 후 `python3 tools/build_element_presets.py`.

## 2026-12-21: 출발점은 완성 텍스처

모든 작업은 **이미 완성된 텍스처를 찾아서 수정하는 것**으로 시작합니다. 처음부터 코드로 그리지 않고, 잘 그려진 실루엣·붓질을 가져와 우리 셰이더에 맞게 값을 다시 만듭니다.

1. **찾기**: 재배포·수정이 허용된 라이선스(CC0 우선)만. 지금 쓰는 곳은 Kenney Particle Pack(CC0), Raffaele Picca의 Godot 파티클 텍스처(CC0). 상업 팩이나 출처가 불분명한 파일은 쓰지 않습니다.
2. **원본 보관**: `source_art/cc0_*/`에 원본과 라이선스 파일을 그대로 둡니다(`source_art/README.md`에 출처 표).
3. **수정**: `tools/cc0_textures.py`가 원본의 실루엣을 임계값으로 따고 → 거리 변환으로 내부 그라디언트(0.5 경계 → 1.0 심)를 만들고 → 필요한 채널(왜곡 가중치, 침식)을 묶습니다. 원본 붓질은 일부 섞어 남깁니다.
4. **기록**: 어떤 원본이 어떤 텍스처가 되었는지 이 문서와 `source_art/README.md`에 적습니다.

| 결과 텍스처 | 원본 (CC0) | 수정 내용 |
|---|---|---|
| `flame_shape_mask.png` | Kenney `flame_05` | 넓힌 혀 실루엣, 잘린 바닥을 둥글게 → 내부 그라디언트·아래가 뜨겁게 + G 왜곡 가중치 + B 침식 |
| `flame_tongue_atlas.png` | Kenney `flame_05`, `flame_06` | 2×2(좌우 반전 포함) 불혀 아틀라스, 바닥 둥글게 + 내부 그라디언트 |
| `fire_toon_ramp.png` | (직접) | 빨강 → 주황 → 노랑 3단 경계 + 끝 흰빛 |
| `bolt_atlas.png` | Kenney `spark_05`, `spark_06`, `spark_01`, `spark_02` | 2×2 아틀라스, 번개선을 거리장으로 |
| `impact_rays_mask.png` | Picca `effect_2` | 방사형 줄기, 대비만 올려 그라디언트 유지 |
| `orb_disc_sdf.png`, `orb_ring_sdf.png` | Kenney `circle_05`, `circle_02` | 투사체 중심을 구 메시 대신 원판 + 고리 카드로 |
| `cc0_kenney/*_mask.png` (7장) | Kenney | 부드러운 글로 층용, 흑백 변환·축소만 |

## 텍스처를 만들 때 지킬 것

1. **흑백 모양 대신 그라디언트.** 값이 "언제 사라지는지 / 얼마나 뜨거운지"를 뜻하게 만든다.
2. **색은 텍스처에 굽지 않는다.** 흰색·흑백으로 만들고 램프나 파티클 색으로 칠한다.
3. **채널 패킹.** 모양·노이즈·침식을 RGBA 한 장에.
4. **외곽선은 두 번째 임계값.** 별도 텍스처를 만들지 않는다.
5. **연기는 노멀을 갖는다.** 평평한 흰 덩어리 대신 빛을 받는 입체 퍼프.
6. **한 장에 변형 여러 개(아틀라스).** 파티클마다 다른 칸을 써서 반복이 안 보이게.
7. **기본 도형 덩어리 금지.** 구·원뿔이 그대로 보이면 텍스처가 일을 안 한 것. 메시는 캔버스, 모양은 마스크.
8. **움직임 정보도 텍스처에.** 왜곡 가중치(어디가 흔들리는지)와 침식 순서(어디가 먼저 사라지는지)를 채널에 넣는다.
9. **완성 텍스처에서 시작.** 라이선스가 허용하는 완성 텍스처를 찾아 원본을 `source_art/`에 두고, 수정본은 스크립트로 만든다.

## Sources

- [Simon Trümpler — Stylized VFX in RiME](https://simonschreibt.de/gat/stylized-vfx-in-rime/)
- [Raff Ribeiro — Burning Room (RiME-style fire: RGB-packed shape + distortion, LUT)](https://raffribeiro.artstation.com/projects/eRWLmJ)

- [realtimevfx.com Top topics](https://realtimevfx.com/top)
- [Smoke Lighting and texture re-usability in Skull & Bones](https://realtimevfx.com/t/smoke-lighting-and-texture-re-usability-in-skull-bones/5339)
- [Shannon McSheehan - LoL FX + Knowledge Share](https://realtimevfx.com/t/shannon-mcsheehan-lol-fx-knowledge-share/1133)
- [How to create comic-book style VFX for games like in HAWKED](https://gamedeveloper.com/art/how-to-create-comic-book-style-vfx-for-games-like-in-hawked)
- [Real-Time Cartoon Rendering of Smoke (SIGGRAPH 2004 poster)](https://history.siggraph.org/wp-content/uploads/2023/01/2004-Poster-026-Mcguire_Real-Time-Cartoon-Rendering-of-Smoke.pdf)
- [Hand-Painted Textures for Stylized FX — VFX Apprentice](https://www.vfxapprentice.com/courses/hand-painted-textures-stylized-fx)
- [GDC: How to (Not) Create Textures for VFX](https://www.gdcvault.com/play/1027741/contactUs)

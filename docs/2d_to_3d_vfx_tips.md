# 2D 이펙트에서 3D 이펙트로 넘어갈 때 (Godot 4)

2D에서는 "그림을 화면에 그린다"였다면, 3D에서는 **"공간에 물체를 놓고 카메라가 본다"**입니다. 이 차이에서 생기는 문제와 해결법을 정리했습니다.

---

## 1. 생각을 바꿔야 하는 것

| 2D | 3D |
|---|---|
| 픽셀 단위 | **미터 단위** (Godot 1 unit = 1m). 캐릭터 키 약 1.8 |
| 그린 순서 = 보이는 순서 | **카메라와의 거리**로 정렬. 반투명끼리는 순서가 꼬일 수 있음 |
| 항상 정면 | 카메라가 돌면 **납작한 면이 보임** |
| 조명 없음 | 조명·그림자·환경 영향을 받음 (이펙트는 대부분 끄는 게 낫다) |
| 프레임 애니메이션 위주 | **셰이더 + 메시 + 파티클** 조합 위주 |

## 2. 노드 대응표

| 2D | 3D |
|---|---|
| `GPUParticles2D` + `ParticleProcessMaterial` | `GPUParticles3D` + 같은 `ParticleProcessMaterial` + **Draw Pass 메시** |
| `CanvasItemMaterial` (blend, particles anim) | `StandardMaterial3D` (Transparency, Blend Mode, Billboard, Particles Anim) |
| `shader_type canvas_item` | `shader_type spatial` (+ `render_mode unshaded`) |
| `Sprite2D` 프레임 애니 | `Sprite3D` 또는 플립북 머티리얼을 쓴 `MeshInstance3D` |
| `Line2D` 궤적 | 파티클 **Trails** (`RibbonTrailMesh` / `TubeTrailMesh`) |
| `Light2D` | `OmniLight3D` (짧게 깜빡이는 임팩트 빛) |
| 화면 흔들림 (Camera2D offset) | `Camera3D` h/v offset 또는 transform 흔들기 |

> 2D에서 쓰던 `ParticleProcessMaterial`은 3D에서도 그대로 쓸 수 있습니다. 바뀌는 건 **무엇을 그리느냐(Draw Pass)**입니다.

## 3. 빌보드: 납작한 면 문제

3D에서 사각형(Quad) 텍스처는 옆에서 보면 선이 됩니다.

- **Particle Billboard** (StandardMaterial3D → Billboard Mode): 항상 카메라를 봄. 불꽃, 연기, 스파크 기본값.
- **Y-Billboard**: 세로축만 고정. 불기둥, 나무 같은 세로로 긴 것.
- 셰이더로 할 때: `MODELVIEW_MATRIX`를 `INV_VIEW_MATRIX`로 카메라 정면에 맞추는 코드가 Godot 기본 빌보드 셰이더와 같습니다.
- **빌보드를 쓰면 안 되는 것**: 바닥 장판, 충격파 링, 검기(슬래시) → 아래 메시 이펙트로.

## 4. 메시 이펙트 — 3D에서 가장 큰 무기

이 저장소의 이펙트는 모두 이 방식입니다: [불](../vfx/fire/fire.tscn)(구 메시 파티클), [타격](../vfx/handmade/hit_impact/hit_impact.tscn)(구·토러스·원뿔·큐브), [검기](../vfx/handmade/slash/slash.tscn)(UV를 펼친 호 메시 + 마스크, [분해 문서](slash_breakdown.md)). 셰이더는 [`vfx_toon_mesh`](../vfx/shared/shaders/vfx_toon_mesh.gdshader), [`vfx_slash_mask`](../vfx/shared/shaders/vfx_slash_mask.gdshader), [`vfx_card`](../vfx/shared/shaders/vfx_card.gdshader).

2D에서 프레임으로 그리던 것을 **간단한 메시 + 흐르는 텍스처**로 만듭니다.

| 이펙트 | 메시 | 방법 |
|---|---|---|
| 검기·슬래시 | 반쪽 원통/부채꼴 띠 | UV를 따라 마스크가 지나가게 (`UV.x - progress`) |
| 충격파 | 납작한 링(평면) | 스케일 0→크게 + 알파 감소 |
| 기둥·빔 | 원통(`CylinderMesh`, 위아래 캡 끔) | 세로로 노이즈 흐르기 |
| 보호막 | 구(`SphereMesh`) | **프레넬**(가장자리만 밝게) |
| 소용돌이 | 원뿔·나선 메시 | UV 회전 |

- 메시는 Blender에서 만들어 `.glb`로 가져오거나, Godot 기본 메시(`CylinderMesh`, `TorusMesh`, `SphereMesh`)로 시작합니다.
- 메시 이펙트의 **움직임은 `AnimationPlayer`**로: 스케일, 셰이더 파라미터(`progress`, `dissolve`), 알파를 키프레임.

프레넬 예시:
```glsl
float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
ALBEDO = shield_color.rgb * fresnel * 2.0;
ALPHA = fresnel;
```

## 5. 바닥과 겹칠 때: 딱딱한 경계선

반투명 면이 바닥이나 벽을 뚫으면 **직선으로 잘린 자국**이 보입니다 (2D엔 없던 문제).

- StandardMaterial3D: **Proximity Fade** 켜기 (소프트 파티클). 거리 0.3~1.0.
- 셰이더: `hint_depth_texture`로 깊이를 읽어 가까울수록 알파를 줄입니다.
- 바닥 장판·그을림은 반투명 면 대신 **`Decal` 노드**를 쓰면 지형을 따라 깔끔하게 붙습니다.

## 6. 정렬(Sorting) 문제

반투명끼리 앞뒤가 바뀌어 깜빡이면:

- `GPUParticles3D` → **Draw Order**: `View Depth`(먼 것부터 그림)로.
- 노드끼리 순서: `sorting_offset`, 머티리얼끼리는 `render_priority`로 강제.
- 가산(Add) 블렌드는 순서와 상관없이 결과가 같아서, **빛·스파크는 Add**로 하면 정렬 문제가 거의 사라집니다.
- 연기처럼 알파 블렌드가 필요한 것만 정렬에 신경 씁니다.

## 7. 좌표계: 따라가는가, 남는가

- `GPUParticles3D` → **Local Coords**
  - 켬: 캐릭터가 움직이면 파티클도 같이 움직임 (오라, 무기 빛)
  - 끔(기본): 파티클이 월드에 남음 (발자국 먼지, 연기 꼬리)
- 칼 궤적 같은 건 끄고, **Trails**를 켜면 휘두른 길이 남습니다.

## 8. 크기와 화면 비율

- 2D 픽셀 감각으로 만들면 3D에서 너무 크거나 작습니다. **캐릭터 옆에 놓고** 크기를 맞추세요.
- 카메라가 멀어지면 작은 파티클은 1픽셀 이하로 사라집니다 → 게임 카메라 거리에서 확인.
- 원근 때문에 가까운 이펙트는 화면을 덮습니다 → 1인칭/근접 카메라는 크기 제한 또는 카메라 근처에서 페이드.

## 9. 조명과 색

- 이펙트 머티리얼은 대부분 **Unshaded**. 조명을 받게 하면 어두운 곳에서 이펙트가 안 보입니다.
- 대신 임팩트 순간 **`OmniLight3D`를 0.1초 깜빡이면** 주변 캐릭터·바닥이 비쳐 3D다운 느낌이 큽니다.
- `WorldEnvironment`의 **Glow**를 켜고, 이펙트 색 값을 1보다 크게(HDR) 주면 빛 번짐이 자연스럽습니다. 이 저장소 셰이더의 `intensity`가 그 역할.
- 톤매핑(Filmic/ACES)을 쓰면 아주 밝은 색이 흰색 쪽으로 눌립니다. 프로젝트 톤매핑을 정한 뒤 색을 맞추세요.

## 10. 3D 파티클에서 새로 쓸 수 있는 것

| 기능 | 쓰임 |
|---|---|
| **Collision** (`GPUParticlesCollisionBox3D`, `HeightField3D`) | 스파크가 바닥에 튕김, 비가 지면에 닿음 |
| **Attractor** (`GPUParticlesAttractorSphere3D`) | 기를 모으는 연출, 흡수 |
| **Sub Emitter** | 파티클이 죽을 때/부딪힐 때 다른 파티클 생성 (불꽃 → 연기) |
| **Trails** | 칼 궤적, 미사일 꼬리 |
| **Turbulence** (ParticleProcessMaterial) | 연기의 자연스러운 흔들림 |

## 11. 성능에서 달라지는 점

- 3D는 **화면 크기 × 겹침 수**가 비용입니다. 카메라에 가까운 큰 연기 몇 장이 파티클 수천 개보다 무겁습니다.
- **Visibility AABB**: 너무 작으면 화면 가장자리에서 이펙트가 툭 사라지고, 너무 크면 안 보여도 그립니다. 에디터의 GPUParticles3D 메뉴 → **Generate AABB**.
- 일정한 루프 이펙트는 **Fixed FPS**(예: 30)로 비용 절약.
- 화면 밖 이펙트는 `VisibleOnScreenEnabler3D`로 멈춥니다.
- 모바일/웹은 **Compatibility 렌더러**: GPU 파티클 기능 일부가 제한되니 `CPUParticles3D`로 변환해서 확인.

## 12. 2D 에셋 재활용

- 2D 프레임 시퀀스 → **한 장의 플립북**(예: 8×8)으로 합쳐서 Particles Anim으로 재생.
- 2D 이펙트 텍스처는 대부분 그대로 쓸 수 있지만, 3D에서는 **가장자리가 완전히 투명**해야 합니다 (빌보드 사각형 테두리가 보이면 실패).
- 2D 셰이더(`canvas_item`)의 `TEXTURE`, `SCREEN_UV` 로직은 `spatial`로 옮길 때 `uniform sampler2D`와 `hint_screen_texture`로 바꿉니다.

## 13. 전환 체크리스트

- [ ] 크기를 캐릭터(약 1.8m) 기준으로 맞췄다
- [ ] 360도 돌려 봐도 납작한 면이 안 보인다 (빌보드 또는 메시)
- [ ] 바닥에 닿는 부분이 직선으로 잘리지 않는다 (Proximity Fade / Decal)
- [ ] 반투명끼리 깜빡이지 않는다 (Draw Order, Add 블렌드)
- [ ] Local Coords 설정이 의도와 맞다
- [ ] 머티리얼은 Unshaded, 필요하면 임팩트 라이트를 따로 추가했다
- [ ] Visibility AABB를 생성했다
- [ ] 게임 카메라 거리와 각도에서 확인했다

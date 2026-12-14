# Godot 4 — 3D 이펙트 & 텍스처 관리 가이드

3D 이펙트(파티클)와 캐릭터에 쓰는 텍스처를 Godot 4에서 **가볍고, 찾기 쉽고, 다시 쓰기 좋게** 관리하는 방법입니다.
Godot 공식 문서의 *Project organization*, *Importing images* 권장 사항을 기준으로 했습니다.
함께 보기: [이펙트 제작 지침](vfx_guidelines.md) · [2D → 3D 전환 팁](2d_to_3d_vfx_tips.md)

이 저장소 자체가 이 규칙대로 만들어져 있고, `tools/check_assets.py`가 규칙을 자동으로 검사합니다(GitHub Actions에서 push마다 실행).

---

## 1. 이름 규칙 (Godot 공식 기준)

- **파일·폴더 이름은 모두 `snake_case` 소문자.** 공식 문서 권장 사항입니다. 내보낸 게임(PCK)은 대소문자를 구분하기 때문에, Windows에서 잘 되던 경로가 빌드 후 깨지는 문제를 막아 줍니다.
- 예외: C# 스크립트는 `PascalCase.cs`.
- 노드 이름은 `PascalCase` (`HeroHead`, `HitSparks`), 변수·함수는 `snake_case`.

텍스처 접미어(용도)를 붙여서 한눈에 구분합니다.

| 접미어 | 뜻 | 예시 |
|---|---|---|
| `_albedo` | 색(Base Color) | `hero_face_albedo.png` |
| `_normal` | 노멀 맵 | `hero_face_normal.png` |
| `_orm` | AO·Roughness·Metallic 패킹 | `hero_face_orm.png` |
| `_mask` | 흑백/채널 패킹 마스크 | `fire_mask.png` |
| `_emission` | 발광 | `rune_emission.png` |
| `_flipbook_8x8` | 플립북(가로×세로 칸 수) | `smoke_flipbook_8x8.png` |
| `_noise` | 타일링 노이즈 | `perlin_noise.png` |
| `_ramp` | 색 그라디언트 | `fire_ramp.png` |
| `_sdf` | 거리장 (0.5 = 경계, 임계값으로 모양·외곽선) | `flare_sdf.png` |
| `_atlas` | 한 장에 변형 여러 개 (채널 패킹 포함) | `toon_smoke_atlas.png` |

리소스 파일: 머티리얼 `*.tres`(텍스트라서 Git diff가 보임), 씬 `*.tscn`.

## 2. 폴더 구조 — "씬 가까이에 에셋을"

Godot 공식 권장은 **에셋을 그것을 쓰는 씬 옆에 두는 것**입니다. 공용 것만 따로 모읍니다.

```
res://
├─ project.godot
├─ characters/
│  └─ hero/
│     ├─ hero.tscn
│     ├─ hero.glb
│     ├─ hero_face_albedo.png
│     ├─ hero_face_normal.png
│     └─ hero_face_orm.png
├─ vfx/
│  ├─ shared/                 여러 이펙트가 같이 쓰는 것
│  │  ├─ textures/            noise, ramp, 원·링·스파크 모양
│  │  └─ shaders/             vfx_toon_mesh, vfx_slash_mask, vfx_card
│  ├─ hit_impact/
│  │  └─ hit_impact.tscn      (GPUParticles3D 4개: 구, 토러스, 원뿔, 큐브)
│  └─ fire/
│     ├─ fire.tscn
│     └─ fire_mask.png        (예시) 이 이펙트만 쓰는 채널 패킹 마스크
├─ addons/                    외부 플러그인은 여기만
└─ source_art/                .psd .kra .blend 원본
   └─ .gdignore               ← 빈 파일. Godot가 이 폴더를 임포트하지 않음
```

- `source_art/`에 **빈 `.gdignore` 파일**을 두면 원본 작업 파일이 임포트되지 않아 프로젝트가 빨라집니다.
- 노이즈·원·링·램프는 `vfx/shared/textures/`에 **한 벌만** 두고, 색·속도·크기는 셰이더 파라미터로 바꿉니다.

## 3. 임포트 설정 (가장 중요)

텍스처를 선택하고 **Import** 탭에서 설정 후 **Reimport**를 누릅니다.

### Compress > Mode

| 모드 | 언제 |
|---|---|
| **VRAM Compressed** | 3D 텍스처 기본값. 디스크와 비디오 메모리를 모두 크게 줄임 (보통 1/4~1/6) |
| **Lossless** | 2D·UI·픽셀아트. 3D에서 압축 깨짐이 거슬리는 작은 텍스처 |
| **Lossy** | 큰 2D 이미지. 디스크는 줄지만 **비디오 메모리는 줄지 않음** |
| **VRAM Uncompressed** | 압축할 수 없는 데이터(float 등)만 |
| **Basis Universal** | 여러 플랫폼용으로 한 번에 내보낼 때 |

> Godot는 텍스처가 3D 머티리얼에 쓰이는 걸 감지하면 밉맵을 켜고 VRAM Compressed로 바꿔 자동 재임포트합니다(**Detect 3D**). 픽셀아트처럼 깨지면 Detect 3D를 끄지 말고 **Detect 3D > Compress To**를 바꾸거나 Mode를 Lossless로 바꾸세요. 밉맵은 유지하는 게 좋습니다.

### 용도별 추천 값

| 텍스처 | Mode | Mipmaps | Normal Map | 기타 |
|---|---|---|---|---|
| albedo / emission | VRAM Compressed | 켬 | Disabled | |
| normal | VRAM Compressed | 켬 | **Enable** | 초록 채널 방향: Godot는 OpenGL(Y+) 방식. DirectX식이면 셰이더에서 G 반전 |
| orm / mask | VRAM Compressed | 켬 | Disabled | 데이터이므로 셰이더에서 `source_color` 힌트 **안 붙임** |
| noise | VRAM Compressed 또는 Lossless | 켬 | Disabled | 반복용 — 셰이더에서 `repeat_enable` |
| ramp (예: 256×1) | **Lossless** | 끔 | Disabled | 압축하면 색 띠(밴딩)가 생김 |
| flipbook | VRAM Compressed | 켬 | Disabled | 칸 경계 번짐 → 칸 사이 2~4px 여백 |
| UI 아이콘 | Lossless | 끔 | Disabled | |

- **Process > Size Limit**: 원본은 크게 두고 여기서 최대 크기를 줄일 수 있습니다.
- **Process > Fix Alpha Border**: 투명 가장자리 검은 테두리 방지(기본 켬, 유지).
- **Roughness**: 노멀 맵을 지정해 밉맵에서 반짝임(specular aliasing)을 줄일 수 있습니다.
- 같은 설정을 여러 장에: 하나 설정 후 Import 탭 **Preset → Set as Default for 'Texture2D'** 또는 여러 장 선택 후 한꺼번에 Reimport.

> Godot 4부터 **필터·반복(repeat) 설정은 임포트 옵션이 아닙니다.** 머티리얼(StandardMaterial3D의 Sampling) 또는 셰이더 uniform 힌트에서 정합니다.

## 4. 셰이더 uniform 힌트 — 색과 데이터 구분

```glsl
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_tex : hint_normal;
uniform sampler2D orm_tex : hint_default_white;          // 데이터: source_color 없음
uniform sampler2D noise_tex : hint_default_black, repeat_enable;
uniform sampler2D ramp_tex : source_color, repeat_disable, filter_linear;
```

- **색으로 보이는 텍스처만 `source_color`** (sRGB). 마스크·ORM·노이즈에 붙이면 값이 틀어집니다.
- 픽셀아트 느낌은 `filter_nearest_mipmap`.

## 5. 해상도

- **2의 거듭제곱**(128, 256, 512, 1024…) 권장 — 밉맵과 VRAM 압축 효율이 좋습니다.

| 용도 | 권장 크기 |
|---|---|
| 스파크·점 | 64~128 |
| 플립북 전체 | 1024~2048 (칸당 128~256) |
| 노이즈 | 256~512 |
| 램프 | 256×1 ~ 256×8 |
| 얼굴 albedo / normal | 2048 (클로즈업 많으면 4096) |

## 6. 채널 패킹

흑백 마스크 여러 장을 RGBA 한 장에 넣으면 샘플 수와 메모리가 같이 줄어듭니다.

`fire_mask.png` (예시)
| 채널 | 내용 |
|---|---|
| R | 기본 모양 |
| G | 디졸브용 그라디언트 |
| B | 왜곡 노이즈 |
| A | 필요할 때만 (알파가 있으면 압축 포맷이 커짐) |

캐릭터는 **`ORMMaterial3D`**를 쓰면 `_orm` 한 장(R: AO, G: Roughness, B: Metallic)을 그대로 연결할 수 있습니다.

## 7. 3D 파티클 설정 (GPUParticles3D)

기본 구성:

```
HitSparks (GPUParticles3D)
├─ Process Material: ParticleProcessMaterial   ← 움직임(속도, 중력, 색 변화)
└─ Draw Pass 1: QuadMesh
     └─ Material: StandardMaterial3D 또는 ShaderMaterial  ← 모양(텍스처)
```

StandardMaterial3D로 할 때:
- **Transparency**: Alpha, 불·빛은 **Blend Mode = Add**
- **Shading Mode**: Unshaded (이펙트는 대부분 조명 불필요)
- **Billboard Mode**: **Particle Billboard**
- **Vertex Color > Use as Albedo** 켬 → ParticleProcessMaterial의 Color Ramp가 적용됨

### 플립북
1. 파일명에 칸 수: `smoke_flipbook_8x8.png`
2. 머티리얼 **Particles Anim**: `H Frames = 8`, `V Frames = 8`, 반복이면 Loop 켬
3. ParticleProcessMaterial **Animation**: `Speed Min/Max`(재생 속도) 또는 `Offset`(랜덤 시작 프레임)
4. 반복 연기·불은 32~64 프레임이면 대부분 충분

### 많이 쓰이면
- 같은 이펙트는 **씬(.tscn)으로 저장해 인스턴스**로 재사용 — 머티리얼·텍스처가 공유됩니다.
- 모바일·저사양은 `CPUParticles3D`로 바꿀 수 있습니다 (노드 메뉴 Convert to CPUParticles3D).
- 반투명 겹침(overdraw)이 텍스처 용량보다 더 무거운 경우가 많습니다. 파티클 수와 크기를 먼저 줄이세요.

## 8. 텍스처를 새로 안 그리는 셰이더 기법

아래는 빌보드(평면) 이펙트용 예입니다. 이 저장소의 스타일라이즈드 3D 메시 버전은 [`vfx_toon_mesh.gdshader`](../vfx/shared/shaders/vfx_toon_mesh.gdshader)에서 같은 노이즈 디졸브를 메시 표면에 씁니다.

```glsl
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled;

uniform sampler2D shape_mask : hint_default_black;
uniform sampler2D noise_tex : hint_default_black, repeat_enable;
uniform sampler2D ramp_tex : source_color, repeat_disable;
uniform vec2 noise_speed = vec2(0.0, -0.6);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    float shape = texture(shape_mask, UV).r;
    float n1 = texture(noise_tex, UV * 1.0 + TIME * noise_speed).r;
    float n2 = texture(noise_tex, UV * 2.3 - TIME * noise_speed * 0.7).r;
    float n = n1 * n2;                                   // 두 노이즈 곱 → 반복 티 제거
    float alpha = smoothstep(dissolve, dissolve + 0.1, shape * n * 2.0);
    ALBEDO = texture(ramp_tex, vec2(alpha, 0.5)).rgb * COLOR.rgb;  // 색은 램프로
    ALPHA = alpha * COLOR.a;
}
```

- **UV 패닝**: 노이즈 1장을 `TIME`으로 흘려 불·물·에너지
- **디졸브**: `dissolve` 값 하나로 사라지기 — 프레임 애니메이션 대신
- **램프로 색 입히기**: 흑백 텍스처 + `ramp_tex`만 바꾸면 빨강·파랑 버전
- 파티클마다 다른 값은 `COLOR`(Color Ramp)나 `INSTANCE_CUSTOM`(ParticleProcessMaterial의 Custom 데이터)으로 넘깁니다.

## 9. 캐릭터 표정용 주름 맵

블렌드셰이프(셰이프 키) 값에 맞춰 주름 노멀을 섞으면, 표정을 지을 때만 주름이 보입니다.

- `hero_wrinkle_normal.png` + `hero_wrinkle_mask.png` (R: 눈가, G: 미간, B: 입가)
- 스크립트에서 블렌드셰이프 값을 읽어 `material.set_shader_parameter("wrinkle_weights", Vector3(...))`로 넘깁니다.

```glsl
uniform sampler2D base_normal : hint_normal;
uniform sampler2D wrinkle_normal : hint_normal;
uniform sampler2D wrinkle_mask : hint_default_black;
uniform vec3 wrinkle_weights = vec3(0.0);  // 눈가, 미간, 입가

void fragment() {
    vec3 m = texture(wrinkle_mask, UV).rgb;
    float w = clamp(dot(m, wrinkle_weights), 0.0, 1.0);
    NORMAL_MAP = mix(texture(base_normal, UV).rgb, texture(wrinkle_normal, UV).rgb, w);
}
```

## 10. 점검 도구

| 도구 | 위치 / 쓰는 법 |
|---|---|
| **Video RAM 목록** | 실행 중 Debugger → **Video RAM** 탭. 텍스처별 VRAM 사용량, 큰 순 정렬 |
| **Monitors** | Debugger → Monitors → Video Mem, Draw Calls |
| **Overdraw 뷰** | 3D 뷰포트 좌상단 Perspective 메뉴 → Display Overdraw. 이펙트 겹침 확인 |
| **Profiler / Visual Profiler** | GPU 프레임 시간 확인 |
| **Orphan Resource Explorer** | Project → Tools. 아무도 안 쓰는 텍스처 찾아 지우기 |

## 11. 버전 관리

- Godot 4가 새 프로젝트에 만들어 주는 `.gitignore`는 **`.godot/` 폴더(임포트 캐시)를 제외**합니다. 이 폴더는 커밋하지 마세요.
- `*.import` 파일(임포트 설정)은 **커밋합니다.** 팀원이 같은 압축 설정을 쓰게 됩니다.
- Godot 4.4부터 스크립트·셰이더 옆에 생기는 `*.uid` 파일도 **커밋합니다.** 파일을 옮겨도 참조가 유지됩니다.
- 큰 바이너리는 Git LFS:
  ```bash
  git lfs install
  git lfs track "*.png" "*.glb" "*.psd" "*.kra" "*.blend" "*.exr"
  ```
- 텍스처를 다시 내보낼 때는 같은 이름으로 덮어쓰면 자동 재임포트되고 참조도 유지됩니다. 이동·이름 변경은 **반드시 Godot FileSystem 독 안에서** 해야 참조가 갱신됩니다.

## 체크리스트 (새 텍스처를 넣을 때)

- [ ] 파일명이 `snake_case`이고 용도 접미어가 있는가
- [ ] 씬 옆 또는 `vfx/shared/`의 알맞은 위치인가
- [ ] 2의 거듭제곱이고 용도에 비해 너무 크지 않은가 (Size Limit 활용)
- [ ] Compress Mode가 용도에 맞는가 (3D: VRAM Compressed / 램프·UI: Lossless)
- [ ] 노멀 맵이면 Normal Map = Enable
- [ ] 셰이더에서 색 텍스처에만 `source_color`를 붙였는가
- [ ] 공용 텍스처로 대신하거나 다른 마스크와 채널 패킹할 수 없는가
- [ ] 실행해서 Debugger → Video RAM으로 용량을 확인했는가
- [ ] `python3 tools/check_assets.py`가 PASS인가

---

참고: Godot 공식 문서 — *Project organization*, *Importing images*, *Particle systems (3D)*, *Shading language*.

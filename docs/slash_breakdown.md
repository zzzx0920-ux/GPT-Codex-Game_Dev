# 검기(슬래시) 이펙트 분해 — 실제 게임 방식으로 만들기

> 이 문서는 직접 만든 버전(`vfx/handmade/`)의 분해입니다. 지금 `vfx/slash/`, `vfx/slam/`은 완성 에셋을 씁니다: [effect_references.md](effect_references.md)

![검기 단계별](images/slash_stages.png)

공개된 게임 프로젝트(Unity **Chop Chop**, Godot **TPS Demo**, **REEBOO Stylized VFX**)의 이펙트 파일을 직접 열어 본 구조를 그대로 따라 만든 검기입니다. 다른 게임의 텍스처·메시는 쓰지 않았고, 모두 이 저장소에서 코드로 만들었습니다.

## 구조

```
Slash (VfxEffect)                  ← 루트: 타임라인 재생, 끝나면 삭제 또는 대기
├─ Pivot (기울기 -28°)
│  ├─ Arc     메시 파티클 1개      ← UV를 펼친 호 메시 + 손그림 풍 마스크
│  ├─ Echo    메시 파티클 1개      ← 잔상: 약간 회전·위로, 더 어둡게
│  ├─ Sparks  카드 12개            ← 속도 방향으로 늘린 스파크
│  ├─ Embers  카드 8개             ← 천천히 떨어지는 불씨
│  ├─ Flash   카드 1개             ← 끝부분 십자 섬광
│  └─ Light   점광원               ← 캐릭터와 바닥을 비춤 (입체감의 핵심)
└─ AnimationPlayer "play" (0.8초)  ← 모든 레이어의 시작 시간과 조명 곡선
```

## 타임라인

| 시간 | 일 |
|---|---|
| 0.000s | Arc 시작, 조명 0 → |
| 0.035s | Echo 시작 (잔상) |
| 0.060s | 조명 정점 2.5, Sparks 시작 |
| 0.080s | Embers 시작 |
| 0.100s | Flash 시작 |
| 0.300s | Arc·Echo 끝 |
| 0.400s | 조명 0 |
| 0.800s | 타임라인 끝 → `finished` |

## 부품별 방식

| 부품 | 파일 | 방식 |
|---|---|---|
| 호 메시 | `vfx/handmade/slash/slash_arc_mesh.gd` | 코드로 만든 띠. **UV.x = 호를 따라(0 꼬리 → 1 머리), UV.y = 안쪽 → 칼날**. 바깥으로 갈수록 살짝 올라가고 호를 따라 상승해서 입체로 보임 |
| 마스크 | `vfx/handmade/slash/slash_mask.png` (512×128), `tools/gen_slash_textures.py` | R: 꽉 찬 둥근 머리 + 가시로 갈라지는 꼬리 (단단한 경계), G: 칼날 쪽 밝은 심, B: 침식 노이즈 |
| 검기 셰이더 | `vfx_slash_mask.gdshader` | 마스크를 파티클 나이에 따라 호를 따라 **밀어서** 머리가 지나가게 함. `나이^0.45`로 빠르게 시작·천천히 끝. 후반부에 노이즈로 꼬리부터 침식. 색은 심/본체/꼬리 3단 |
| 카드 셰이더 | `vfx_card.gdshader` | 카메라를 보는 카드 또는 **속도 방향으로 늘린 카드**. 마스크를 단단하게 자르고 중심만 흰색 |
| 루트 | `vfx/vfx_effect.gd` | AnimationPlayer 재생, `finished` 신호, `auto_free`, `time_scale` |

## 게임에서 쓰는 법

캐릭터에 붙여 두고 공격할 때마다 다시 재생합니다(Chop Chop 방식, 생성·삭제 없음).

```gdscript
@onready var slash: VfxEffect = $Slash   # auto_free = false, autoplay = false

func on_attack(reverse: bool) -> void:
    slash.scale = Vector3(1, 1, -1) if reverse else Vector3.ONE   # 역방향 콤보
    slash.play()
```

한 번 쓰고 버릴 때는 `VfxSpawner.spawn(preload("res://vfx/handmade/slash/slash.tscn"), self, position)`.
데모: `demo/slash_showcase.tscn` (F6).

## 참고한 실제 파일

- Chop Chop `SlashEffect.prefab`: 메시 렌더 모드, 로컬 정렬, 수명 0.3초, 회전·색 곡선 / `SlashToon.png`: 머리는 꽉 차고 꼬리는 가시로 갈라지는 흰 마스크
- Godot TPS Demo `bullet.tscn`: AnimationPlayer 하나로 파티클·조명(0.25초 정점)·소리·삭제를 관리
- REEBOO `vfx_slash.gdshader`: UV.x 호, `pow(age, 0.45)` 휘두름 곡선, 레이어별 지연(`vfx_delay`)

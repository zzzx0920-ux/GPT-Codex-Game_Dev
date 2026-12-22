# MOBA 이펙트 원칙 — 공개 자료로 배운 것

리그 오브 레전드(LoL) 같은 MOBA 게임의 이펙트 제작 방식을, Riot Games가 **공개한 자료**로 정리했습니다.
게임 파일이나 에셋은 쓰지 않았습니다. 이 저장소의 이펙트는 모두 아래 원칙을 따라 **직접 만든 것**입니다. (조사일: 2026-12-14)

> 다른 게임의 텍스처·모델·이펙트·데이터 파일을 복사하거나 추출해서 쓰지 마세요. 저작권과 이용약관 위반입니다. 배울 것은 **원칙과 기법**입니다.

---

## 1. 이펙트의 네 가지 목표

Riot의 VFX 스타일 가이드(2017년 공개)는 LoL 이펙트의 목표를 넷으로 잡습니다.

1. 게임플레이를 **명확하게** 보여준다
2. 화면의 **시각적 잡음을 줄인다**
3. 캐릭터의 **테마**를 살린다
4. 플레이어를 **놀라게 하고 즐겁게** 한다

순서가 곧 우선순위입니다. 멋있어도 무슨 일이 일어나는지 안 보이면 실패입니다.

## 2. 1차 요소와 2차 요소

| 구분 | 역할 | 표현 |
|---|---|---|
| 1차 요소 | 게임플레이 신호 (범위, 방향, 타이밍) | 높은 명도, 선명한 실루엣, 높은 불투명도, 뚜렷한 초점 |
| 2차 요소 | 분위기와 테마 | 낮은 명도, 낮은 불투명도, 잔잔한 움직임 — 1차 요소와 경쟁하지 않게 |

## 3. 시각적 크기 = 게임플레이 영향

- 약한 기본 공격이 궁극기처럼 보이면 안 되고, 그 반대도 안 됩니다.
- 판단 기준: 피해량, 군중 제어(기절 등), 피할 수 있는지, 판에 미치는 영향.
- 바닥 표시가 실제보다 크면 "피할 수 있다"는 잘못된 신호가 됩니다. **보이는 범위 = 판정 범위**.

## 4. 명도와 색

- 순수한 흰색·검은색은 피하고, 몸통은 중간 명도로. **가장 밝은 값은 임팩트 순간 플래시**에만 씁니다.
- 채도 위계: 배경은 차분하게, UI는 절제, **이펙트가 가장 높은 채도**를 가집니다.
- 보색은 한 색이 지배하고, 보조색은 채도를 낮춰 작은 하이라이트로만.

## 5. 형태와 질감

- 사진 같은 질감이나 지저분한 절차적 노이즈 대신 **손으로 그린 듯한 단순한 형태**.
- 반투명 레이어를 너무 많이 겹치지 않기 — 한타에서 읽을 수 없게 됩니다.

## 6. 움직임과 타이밍

- 투사체는 멈춰 있어도 **방향이 보여야** 합니다: 꼬리를 흐리게 하거나, **앞쪽 끝에 가장 밝은 값과 강한 대비**를 둡니다.
- 수명은 비선형으로: 짧은 예비 동작 → **수명의 첫 1/4 안에 임팩트 정점** → 부드럽게 소멸.
- **짧게 끝내기**: 오래 남는 이펙트는 화면을 어지럽히고, 대상을 가리고, 겹침(overdraw)으로 성능도 떨어뜨립니다.

## 7. 이 저장소에 적용한 방식

| 원칙 | 적용 |
|---|---|
| 보이는 범위 = 판정 범위 | [`ground_blast`](../vfx/ground_blast/ground_blast.tscn): 예고 원의 테두리와 충격파가 모두 정확히 `radius`에서 끝남 |
| 1차/2차 요소 | 예고 원: 테두리(밝음, 불투명) = 1차 / 바닥 영역(어둡고 반투명) = 2차 |
| 타이밍을 보여주기 | 예고 원 안쪽이 중심에서 테두리까지 차오름 = 폭발까지 남은 시간, 앞 가장자리를 밝게 |
| 임팩트 정점은 첫 1/4 | 기둥·충격파의 크기 곡선이 수명 0.2~0.25 지점에서 최대 |
| 팀 색 | `team_color` 하나로 적(빨강)/아군(파랑) 전환 |
| 방향은 앞쪽을 밝게 | [`slash`](../vfx/handmade/slash/slash.tscn): 머리 부분이 가장 밝고 꼬리로 갈수록 어둡고 가늘어짐 |
| 짧게 | 모든 이펙트 1초 이내, 예고 포함 ground_blast 약 1.5초 |
| 단순한 형태 | 툰 셰이딩 3단 명도 + 단단한 외곽 (반투명 겹침 최소화) |

사용 예:
```gdscript
const GROUND_BLAST := preload("res://vfx/ground_blast/ground_blast.tscn")

func cast_area(at: Vector3, is_enemy: bool) -> void:
    var blast := GROUND_BLAST.instantiate()
    blast.radius = 1.5            # same as the gameplay hit radius
    blast.windup = 0.8            # same as the gameplay delay
    blast.team_color = Color(1.0, 0.28, 0.2) if is_enemy else Color(0.25, 0.6, 1.0)
    add_child(blast)
    blast.global_position = at
```

## Sources

- [/dev: League's VFX Style Guide](https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/) — Riot Games, 2017 (공개 PDF 포함)
- [Clarity in League](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/) — Riot Games 개발 블로그
- [/Dev: Behind the Scenes of VFX Updates](https://www.leagueoflegends.com/en-us/news/dev/dev-behind-the-scenes-of-vfx-updates/) — Riot Games 개발 블로그
- [Riot Games Art Education: Visual Effects](https://www.riotgames.com/en/artedu/visual-effects)
- [10 Design Tips from the League of Legends VFX Style Guide](https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips) — VFX Apprentice

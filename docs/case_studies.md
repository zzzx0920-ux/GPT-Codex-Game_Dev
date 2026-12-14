# 다른 사례 정리 — 무엇을 배웠고 무엇을 반영했나

비슷한 공개 Godot 이펙트 저장소를 살펴보고, 이 저장소에 가져온 점을 정리했습니다. (조사일: 2026-12-14)

---

## 1. 참고한 사례

| 프로젝트 | 특징 | 배울 점 |
|---|---|---|
| [GDQuest — godot-4-vfx-assets](https://github.com/gdquest-demos/godot-4-vfx-assets) | 파티클 예제·셰이더 모음. `effects/`, `materials/`, `shared/`, `viewer/` 폴더 | **공용(shared)과 이펙트별 폴더 분리**, 이펙트를 둘러보는 **뷰어 씬**, 코드(MIT)와 아트 라이선스를 **따로 명시** |
| [REEBOO Stylized VFX Free](https://github.com/REEBO0/reeboo-stylized-vfx-free) (Godot Asset Library) | 히트 스파크·검기·획득 반짝임 3종, Godot 4.4+, Forward+/Mobile | **한 줄 생성 API**, 일회성 이펙트는 **끝나면 스스로 삭제**, 이펙트당 **파티클 100개 미만**, Glow 권장을 README에 명시, 데모 씬 포함 |
| [alfredbaudisch — GodotShaderCollection](https://github.com/alfredbaudisch/GodotShaderCollection) | Godot 4 3D 셰이더 모음 | **토픽 태그**(godot, shaders, gamedev)로 검색 노출 |
| [GDQuest — godot-shaders](https://github.com/gdquest-demos/godot-shaders) | 셰이더 강의와 연결된 저장소 | **배너 이미지**, 이슈로 **포팅 진행 상황 추적** |

## 2. 공통 패턴

1. **README 첫 화면에 그림이 있다** — 셰이더·이펙트는 보이는 게 전부라서, 이미지나 GIF가 없으면 사람들이 바로 나갑니다.
2. **설치 → 사용이 3줄 이내** — 폴더 복사 또는 Asset Library 설치, 그리고 씬 하나 끌어다 놓기.
3. **요구 사항을 명확히** — Godot 버전, 렌더러(Forward+/Mobile/Compatibility), Glow 필요 여부.
4. **성능 수치를 적는다** — "이펙트당 파티클 100개 미만"처럼 숫자로.
5. **라이선스가 분명하다** — 특히 텍스처·모델 같은 아트 에셋의 라이선스.
6. **Godot Asset Library에 올린다** — 실제 사용자가 생기는 가장 큰 통로.

## 3. 이 저장소에 반영한 것

| 배운 점 | 반영 |
|---|---|
| 한 줄 생성 + 자동 삭제 | [`vfx/vfx_spawner.gd`](../vfx/vfx_spawner.gd) — `VfxSpawner.spawn(scene, parent, position)` |
| 데모 씬에서 API 사용 예 | [`demo/demo.gd`](../demo/demo.gd) — 1초마다 스파크를 생성 |
| 공용/전용 폴더 분리 | `vfx/shared/` + `vfx/<effect>/` (이미 적용) |
| 첫 화면 그림 | README에 공용 텍스처 미리보기 이미지 |
| 프로젝트 아이콘 | `icon.svg` |
| 아트 라이선스 명시 | 모든 텍스처는 이 저장소에서 코드로 생성 → MIT로 명시 |
| 성능 수치 | [이펙트 지침](vfx_guidelines.md) 6장 성능 예산 |
| 토픽 태그 | godot, godot4, vfx, shaders, gamedev |
| 로드맵을 이슈로 | #4 플립북 연기, #5 충격파·보호막, #6 모바일/웹 |

## 4. 아직 남은 것 (사용자를 만들려면)

- [ ] **이펙트가 실제로 움직이는 GIF**를 README 맨 위에 (Godot에서 데모 실행 → 화면 녹화)
- [ ] **v0.1.0 릴리스** 만들기
- [ ] **Godot Asset Library 등록** — godotengine.org/asset-library → Submit Asset
  - Category: Shaders 또는 Demos, Godot version: 4.4, License: MIT
  - Repository URL과 릴리스 커밋 해시 입력, 아이콘은 `icon.svg`를 PNG로
- [ ] 이펙트를 3개 이상으로 늘리기 (사례들은 보통 3종 이상으로 시작)
- [ ] Godot 커뮤니티(Reddit r/godot, Godot 포럼, Discord)에 GIF와 함께 소개

## 5. Codex for Open Source 관련 사례

공개적으로 확인되는 선정 사례는 Discourse 같은 대형 프로젝트의 핵심 관리자, Cherry Studio처럼 커밋 수백 개를 쌓은 핵심 기여자 등입니다. 공식 기준도 **저장소 사용량, 생태계 중요도, 활발한 유지보수**(PR 리뷰·이슈 정리·릴리스)입니다.
즉 이 저장소가 경쟁력을 가지려면 위 4장의 "사용자 만들기"가 먼저입니다.

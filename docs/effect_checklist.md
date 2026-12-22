# 이펙트 완성 목록 (2026-12-22)

게임에 자주 필요한 이펙트를 종류별로 나눠, 들어 있는 것과 아직 부족한 것을 적었습니다. 이름만 있는 것은 `StylizedVfx.play("이름", 부모, 위치, 방향, 크기)`로 부릅니다. 출처와 라이선스는 [stylized_effects.md](stylized_effects.md)와 [effect_references.md](effect_references.md)에 있습니다.

| 종류 | 상태 | 쓰는 것 |
| --- | --- | --- |
| 검기 | 완성 | `slash_steel`, `slash_blood`, `slash_feather`, `fire_slash`, `vfx/slash/`, `vfx/extras/electric_slash.tscn` |
| 날아가는 검기 | 완성 | `sword_wave`, `shoot(..., "wave")` |
| 찌르기 | 완성 | `thrust` |
| 할퀴기 | 완성 | `claw` (`tint()`로 색 변경) |
| 패링 | 완성 | `parry`, `parry_light` |
| 타격 | 완성 | `hit_spark`, `vfx/hit_impact/` |
| 폭발 | 완성 | `explosion`, `shell_impact`, `vfx/extras/explosion.tscn` |
| 내려찍기, 땅 균열 | 완성 | `vfx/slam/` |
| 투사체 | 완성 | `shoot()` 레이저·불·어둠·검기, `ElementVfx.launch()` 물·불·어둠·얼음·번개 |
| 얼음 가시 | 완성 | `ice_spikes` |
| 번개 | 완성 | `lightning_strike`, `zap`, `ball_lightning` |
| 불 | 완성 | `campfire`, `fire_ring`, `vfx/fire/` |
| 어둠 | 완성 | `dark_orb`, `dark_ring` |
| 빔 | 완성 | `beam()` |
| 적 공격과 피격 반응 | 완성 | `AttackVfx.strike()` 공격 12종, `HitReaction.play()` 번쩍임·밀림·피해 숫자·순간 멈춤·화면 흔들림. [combat_effects.md](combat_effects.md) |
| 바닥 경고 | 완성 | `GroundWarning.warn()` 원·고리·부채꼴·직선·십자, `vfx/ground_blast/` |
| 총구 화염, 탄착 | 완성 | `muzzle_flash`, `muzzle_flash_long`, `bullet_concrete`, `bullet_metal`, `bullet_wood` |
| 보호막 | 완성 | `shield`, `hit_shield()` |
| 레벨 업 | 완성 | `level_up` |
| 아이템, 등급 표시 | 완성 | `loot_common`부터 `loot_mythic`까지, `loot_beam`, `vfx/extras/item_pickup.tscn` |
| 소멸 | 완성 | `dissolve()` |
| 마법진, 차원문 | 완성 | `rune_circle`, `portal` |
| 이동·공격 지점 표시 | 완성 | `ping_move`, `ping_attack` |
| 발 먼지 | 완성 | `step_dust` |
| 비, 반딧불이, 불꽃놀이 | 완성 | `rain`, `fireflies`, `fireworks`. 안개는 `addons/nimblux_fx/presets/3d/fog_*.tscn` |
| 회복 | 보완 필요 | `repair_aura`(기계 수리용 그림)로 대신할 수 있다. 회복 전용은 아직 없다 |
| 물보라 | 보완 필요 | `ElementVfx` 물탄의 물보라가 가늘다 |
| 독, 기절 같은 상태 이상 | 없음 | 저장소에 넣을 수 있는 완성본을 찾지 못했다 |
| 돌진 잔상, 순간이동 | 없음 | 위와 같다 |
| 회오리 | 없음 | CC0 후보가 있었지만 텍스처 출처가 확인되지 않아 넣지 않았다 |

부족한 항목은 itch.io의 무료 팩(CC0로 소개된 "Free Godot 4 Earth, Water & Wind Spells", "Poison, Holy & Shadow Spells" 샘플 등)에 있을 수 있습니다. itch.io는 직접 내려받아야 해서 아직 확인하지 못했습니다.

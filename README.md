# FILAMENT · MECHFIGHT v0.4

[**Mechfight-v0.4.rbxl 바로 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.4.rbxl) · [Blender 원본](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/models/Mechfight-v0.4.blend) · [무기 및 테스트 노트](docs/v0.4.md)

IRON PIT 제철소의 PC용 싱글 플레이 테스트판. 기체 4종, 근접 4종, 원거리 4종을 조합해 AI BREAKER 12와 대전한다.

![Blender에서 렌더링한 네 기체와 여덟 무장](docs/Mechfight-v0.4.jpg)

왼쪽부터 L03 SWIFT, D07 FOUNDRY, H09 ANVIL, S14 KILN. Blender에서 실제 메시를 렌더링한 이미지로, Studio 조명과 팔 자세에는 차이가 있다.

## 실행

1. RBXL을 Roblox Studio에서 열고 **Play (F5)** 를 누른다. 편집 모드에서는 기존의 간소화된 기체가 보인다.
2. 오른쪽 패널에서 화살표로 기체와 양팔 장비를 고른다. MESH + PBR + N은 노멀 맵 포함 재질을 로드한 상태다. 메모리나 API 제한 시 재질 또는 메시가 간소화될 수 있다.
3. **Space** 또는 전투 시작 버튼으로 출격한다. 처음에는 원거리 사격과 자동 추적이 켜져 있다.
4. **P**로 일시 정지하거나 경기가 끝나면 **기체 및 무장 변경**을 클릭해 다시 선택한다. 변경 시 현재 라운드가 초기화된다.

| 입력 | 동작 |
|---|---|
| 좌클릭 | 선택한 무기로 공격. 원거리 무기와 회전 절단기는 누른 채 반복 가능 |
| 우클릭 | 정면 방어, 강타 직전에 누르면 패링 |
| F | 근접과 원거리 전환. 전환한 뒤 새로 클릭해 공격 |
| WASD / Shift | 이동 / 돌진 |
| V / Q | 1·3인칭 전환 / 자동 추적 전환 |
| P / R | 일시 정지·재개 / 정지 또는 종료 후 같은 조합으로 재시작 |

## 빌드

Blender 4.3.2, Python 3과 Pillow, liblz4, Luau CLI 0.751, Rojo 7.7.1을 PATH에 넣고 저장소 루트에서 실행한다. 이전 바이너리와 D07 원본 에셋은 회귀 테스트에 쓰이므로 유지한다.

```sh
bash tools/build.sh
```

[이전 v0.3.3](dist/Mechfight-v0.3.3.rbxl) · [v0.3.2](dist/Mechfight-v0.3.2.rbxl) · [v0.3.1](dist/Mechfight-v0.3.1.rbxl) · [v0.3](dist/Mechfight-v0.3.rbxl) · [v0.2](dist/IronPit-v0.2.rbxl) · [v0.1](dist/IronPit-v0.1.rbxl) · [초기 기획](docs/concept.md)

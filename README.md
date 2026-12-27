# FILAMENT · MECHFIGHT v0.3.1

[**Mechfight-v0.3.1.rbxl 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.3.1.rbxl) · [변경점과 검증](docs/v0.3.1.md) · [Blender 원본](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/models/D07.blend) · [GLB](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/models/D07.glb)

PC용 1인 AI 대전. IRON PIT 제철소에서 D형 FOUNDRY 07을 조종해 BREAKER 12와 대결한다. Roblox Studio에서 RBXL을 열고 **Play (F5)** 를 누른 뒤 **Space**로 시작한다. Run에서는 조종 스크립트가 실행되지 않는다. 기본 실행에는 RBXL 한 개만 필요하다.

| 앞면 | 뒷면 |
|---|---|
| ![D07 front](docs/D07.jpg) | ![D07 rear](docs/D07-back.jpg) |

Blender에서 실제 모델을 렌더링한 모습. Studio 조명과 자세에는 차이가 있다. 편집 화면에는 기본 부품으로 조립한 D형이 보인다. Play 후 시작 카드 하단에서 MESH + PBR, MESH, BASIC 중 적용된 표시를 확인한다.

**v0.3.1**은 편집 가능한 메시를 한 번에 한 부위만 유지한다. 시작 화면에서 **D07 / MESH + PBR**이 표시되면 14개 부위에 재질 맵이 연결된 상태다. MESH 또는 BASIC이 계속 표시되면 [정적 모델 가져오기와 진단 안내](docs/v0.3.1.md)를 참고한다.

| 입력 | 동작 |
|---|---|
| 좌클릭 | 기관포는 누르고 있으면 연사, 유압 펀치는 클릭당 한 번 |
| 우클릭 | 누르는 동안 정면 방어. 적 강타 직전에 누르면 패링 |
| F | 기관포와 유압 펀치 전환. 전환한 뒤 새로 클릭해 공격 |
| WASD / Shift | 이동 / 돌진 |
| V / Q | 1·3인칭 전환 / 자동 추적 전환 |
| P / R | 일시 정지·재개 / 정지 또는 경기 종료 후 재시작 |

기본은 기관포와 자동 추적이다. 거리를 좁히며 F로 바꾸고 16스터드 안에서 펀치를 시도해 보자. 두 공격이 열을 공유하므로 과열에 주의한다.

## 빌드

Blender 4.3.2, Python 3, liblz4, Luau CLI 0.751, Rojo 7.7.1로 검증했다. 저장소 루트에서 도구들을 PATH에 넣은 뒤 실행한다.

```sh
bash tools/build.sh
```

[이전 v0.3](dist/Mechfight-v0.3.rbxl) · [v0.2](dist/IronPit-v0.2.rbxl) · [v0.1](dist/IronPit-v0.1.rbxl) · [초기 기획](docs/concept.md) · [초기 컨셉](docs/concept-art/)

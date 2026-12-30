# FILAMENT · MECHFIGHT v0.9

[**Mechfight-v0.9.rbxl 바로 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.9.rbxl) · [전장 미리보기와 테스트 안내](docs/v0.9.md) · [Blender 원본](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/art/v09/Mechfight-Arenas.blend) · [기존 버전](dist)

Roblox Studio에서 파일을 열고 **F5**로 시작한다. 격납고 하단에서 **IRON PIT · CARGO 07 · DUSTWORKS · FROST BASTION** 중 하나를 선택하고 AI 훈련, AI 출격 또는 1대1 결투를 누른다. 경기장은 출격할 때 불러온다.

- **CARGO 07**에서 노란 띠가 있는 컨테이너 4개를 사격, 근접 공격, E 투척으로 부술 수 있다. 부서진 자리는 이동과 사격이 가능하다.
- **싱글 / 00 조난 신호**에서 개편된 직선 동선과 BREAKER 격파 후 증원 2대, 04번 포드의 강하와 해치 분리 연출을 확인할 수 있다.
- 아래의 과거 빌드 안내와 실행 파일은 그대로 보관했다. v0.9를 소스에서 만들 때는 `bash tools/build09.sh`를 사용한다.

## 이전 버전 · MECHFIGHT v0.8.8

[**Mechfight-v0.8.8.rbxl 바로 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.8.8.rbxl) · [조작과 테스트 안내](docs/v0.8.8.md) · [이전 버전](dist)

Roblox Studio에서 F5로 실행한다. 챕터를 클리어했다면 **격납고 → 싱글 → 00 조난 신호**를 선택한다.

- 손상된 D07로 잔해를 부수고 보급품으로 수리한다. 정비실에서 유압 펀치와 기관포를 장착하고 보병 3명과 BREAKER를 상대한다.
- **E로 철재 들기 → 마우스로 포물선 조준 → E로 던지기.** 챕터 보병 구간과 제철소 AI전, 1대1 대전에서 사용할 수 있다.
- 3인칭 카메라를 가리는 구조물을 처리하고, 부스터 없이 지면에 박히는 04번 포드와 해치 분리 연출을 추가했다.

## v0.8.7 · 전투 HUD와 승자 세리머니

[**Mechfight-v0.8.7.rbxl 바로 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.8.7.rbxl) · [변경 내역과 테스트 안내](docs/v0.8.7.md) · [지난 버전](dist)

Roblox Studio에서 파일을 열고 **F5**로 시작한다. 격납고에서는 **싱글 → 00 조난 신호**로 챕터를 다시 플레이할 수 있다.

- 무기 이름과 남은 탄약을 크게 표시한다. 발사할 때마다 탄피 아이콘과 숫자가 반짝인다.
- 1대1 경기가 끝나면 카메라가 승자를 비춘다. 승자의 이름과 기체, 승부가 갈린 이유, 양쪽의 남은 장갑을 확인할 수 있다.
- 04번 포드가 역추진으로 착륙하고 D07이 지상으로 걸어 나온다. 작전 종료 보고서에서 **격납고로 복귀**를 누르면 된다.
- 화물선의 조명과 배선, 포드 표지판, 인양 장치 등의 고정 위치를 조정했다. 전투 판정과 이동, 무기 성능, 입력, 타격 효과는 v0.8.6을 유지한다.

## v0.8.6 · 피격된 화물선

[**Mechfight-v0.8.6.rbxl 바로 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.8.6.rbxl) · [전후 비교와 최적화 결과](docs/v0.8.6.md) · [Blender 장면과 부품](models/v0.8.6) · [지난 버전](dist)

**챕터 0 · 조난 신호**에서 피격된 화물선을 탈출한다. 무너진 인양 장치 아래에 포지 기체가 쓰러져 있고, 찢어진 격벽과 탄흔이 화물칸까지 이어진다. Roblox Studio에서 **F5**로 시작한다. 로비에서는 **싱글 / 00 조난 신호**를 선택한다.

[![게임 배치와 모델을 재구성한 Blender 격납고 렌더](docs/Hangar086.jpg)](docs/v0.8.6.md)

배경 파트 3,637개를 2,460개로 줄이고 가까운 구역에 조명과 연기 효과를 집중했다. 전투 수치와 조작, 무장, 탑승 및 강하 시네마틱은 유지했다. [비교 조건과 측정 범위](docs/v0.8.6.md)는 릴리스 노트에서 확인할 수 있다.

## v0.8.5 · 1인칭 무장 8종

[**Mechfight-v0.8.5.rbxl 바로 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.8.5.rbxl) · [8종 무기와 1인칭 비교](docs/v0.8.5.md) · [Blender 원본과 PBR 맵](models/v0.8.5) · [지난 버전](dist)

**조종석에서 보이는 무기**에 초점을 맞춰 근접 4종과 원거리 4종을 다시 모델링했다. 무기 윗면에 모델 번호를 새기고 가드할 때 보이는 안쪽에는 배관과 정비 덮개를 달았다. 1인칭 전투 중에는 계기판이 하단 중앙에 모인다.

![포지 연방 4종에 새 무장을 장착한 Blender 렌더](docs/Forge085.jpg)

Roblox Studio에서 RBXL을 열고 **F5**로 시작한다. 챕터에서 **P → Backspace**로 격납고에 들어가 **정비소 → 근접 / 원거리 → 저장 · 장착 → AI 훈련** 순서로 시험해 볼 수 있다. **V**로 시점을 전환하고 **우클릭**으로 가드한다.

기체 한 대에 무기 두 개를 장착한 64개 조합의 평균 삼각형 수를 23,643개에서 17,909개로 줄였다. [조합별 실측표](docs/Armory085.csv)는 RBXL에 들어 있는 메시를 비교한 결과다. 실제 프레임 속도는 기기와 장면에 따라 달라진다.

## v0.8.4 · 포지 연방 기체 4종

[**Mechfight-v0.8.4.rbxl 바로 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.8.4.rbxl) · [포지 4종 앞뒷면과 테스트 안내](docs/v0.8.4.md) · [Blender 원본과 PBR 맵](models/v0.8.4)

포지 연방의 네 기체에서 튀어나온 대각선 장식을 제거했다. 새 가슴판에는 모루 문양을, 어깨에는 기체 번호를 도색했다. **정비소 → 도색 → 식별 마킹**에서 색을 바꿀 수 있다. 바르켄과 전투, 조작, 탑승 및 강하 연출은 그대로다.

![D07 파운드리의 같은 각도 비교. 왼쪽은 v0.8.3, 오른쪽은 v0.8.4](docs/Compare084.jpg)

왼쪽은 v0.8.3, 오른쪽은 v0.8.4다. 두 모델을 Blender에서 같은 조건으로 렌더했다. Studio에서 직접 확인하려면 RBXL을 열고 **F5**로 시작한다. 챕터 도중 **P → Backspace**로 격납고에 들어가 정비소에서 기체를 돌려 볼 수 있다.

## v0.8.3 · 함선과 바르켄

[**Mechfight-v0.8.3.rbxl 바로 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.8.3.rbxl) · [모델 상세와 테스트 안내](docs/v0.8.3.md) · [Blender 원본과 PBR 맵](models/v0.8.3)

Roblox Studio에서 RBXL을 열고 **F5**를 누른다. 메카에 탑승한 뒤 **V**로 뒤쪽을 보면 새 냉각 팬과 유압 배관이 보인다. 챕터 00에선 바르켄 침투 부대, 함선의 손상된 격벽과 정비 설비, 강하 포드를 새로 제작했다. 전투 중에는 조준점 근처를 비우고 가드와 보급 정보를 HUD 가장자리에 표시한다.

![Blender에서 렌더한 바르켄 정찰기, 돌격기, 브레이커](docs/Varken083.jpg)

위 이미지는 이번 RBXL의 모델을 Blender에서 렌더한 것이다. 실제 플레이 화면에는 함선 조명과 발광 센서가 적용된다.

## 이전 테스트판

[**Mechfight-v0.8.2.rbxl 바로 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.8.2.rbxl) · [챕터 00 연출과 테스트 순서](docs/v0.8.2.md)

**v0.8.2**에서는 쓰러진 조종사가 눈을 뜨고 직접 07번 기체에 오른다. **F5**로 시작해 **WASD**로 접근하면 탑승한다. 조종석에 전원이 들어오면 **V**로 시점을 바꿀 수 있다. 챕터 00, AI 출격과 1대1 결투가 같은 탑승 연출을 쓴다. **Space**로 현재 컷씬을 넘길 수 있다.

[**Mechfight-v0.8.1.rbxl 바로 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.8.1.rbxl) · [변경 사항과 테스트 순서](docs/v0.8.1.md)

**v0.8.1**에서 마우스로 위아래를 조준할 수 있다. 챕터 00, 훈련, AI 대전과 1대1 PvP에서 기체 자세와 공격 높이가 함께 바뀐다. V로 1인칭에서 가드와 피격 반응을 확인할 수 있다. 챕터 가이드는 현재 구도를 유지한다.

[이전 v0.8 다운로드](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.8.rbxl) · [챕터 00 조난 신호 · 조작 및 테스트](docs/v0.8.md)

**첫 실행** — Roblox Studio에서 내려받은 파일을 열고 F5를 누른다. 포지 연방 화물선에서 1세대 작업용 메카에 탑승해 바르켄 제국의 침입을 저지하고 행성으로 강하한다. 화물선은 플레이 중에 생성된다. 기존 모드를 먼저 확인하려면 챕터에서 P를 누른 뒤 Backspace로 격납고에 들어간다.

[이전 v0.7 다운로드](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.7.rbxl) · [글로벌 매칭과 핑 테스트](docs/v0.7.md)

[이전 v0.6 다운로드](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.6.rbxl) · [1대1 결투 테스트 안내](docs/v0.6.md)

[이전 v0.5.1 다운로드](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.5.1.rbxl) · [밸런스 조정 안내](docs/v0.5.1.md) · [v0.5 다운로드](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.5.rbxl) · [격납고 사용법](docs/v0.5.md) · [이전 v0.4 다운로드](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/Mechfight-v0.4.rbxl)

**FOUNDRY DOCK** 격납고에서 기체를 조립하고 IRON PIT 제철소로 출격하는 PC용 PvP·AI 테스트판이다. 4종의 기체와 근접 4종, 원거리 4종을 조합해 다른 격납고를 포함한 전체 매칭 대기자 또는 네 종류의 AI와 맞붙는다.

**v0.7**은 게시된 게임에서 같은 권역의 플레이어부터 찾는다. 15초 후 인접 권역, 30초 후 양쪽이 선택하면 전 세계까지 검색한다. 결투 전용 서버에서 두 사람의 핑을 확인한다. 대기 및 핑 기준은 [MatchQueue](src/MatchQueue.luau)에서 조정한다.

**v0.6**에서 격납고에 1대1 결투를 추가했다. Q를 켜면 근접은 자동 추적, 원거리는 조준점 근처에서 마우스 감도만 낮아진다. 승패와 피해 판정은 PvP 서버가 처리한다.

**v0.5.1**에서 기체별 이동 속도, 가감속, 선회, 돌진, 가드와 넉백 저항을 구분했다. Studio의 `ReplicatedStorage → BalanceConfig`에서 [설정값](src/BalanceConfig.luau)을 조정하고 F5로 다시 시작하면 정비소와 전투에 함께 적용된다.

![Blender에서 본 격납고](docs/Dock-v0.5.jpg)

격납고 배치 데이터와 기체를 사용한 Blender 미리보기다. Studio의 조명, 도장, 자세와는 차이가 있으며 아바타와 UI는 생략했다.

## 실행

**서버 간 매칭**은 테스트용 경험에 이 파일을 게시하고 Roblox 앱에서 실행한다. 하나의 Place로 격납고와 전용 전투 서버를 운영한다.

**로컬 PvP**는 Studio의 Server & Clients에서 클라이언트 2개로 시작한다. 두 창에서 각각 챕터를 마치거나 **P → Backspace**로 나간 뒤 **1대1 결투**를 누른다. 전투 중 P는 메뉴를 열고 경기는 계속된다. 종료 후 두 명 모두 R을 누르면 재경기한다.

**AI전**

1. 다운로드한 RBXL을 Roblox Studio에서 열고 **Play (F5)** 를 누른다. 챕터를 마치거나 **P → Backspace**로 격납고에 들어간다.
2. 왼쪽 기체 앞에서 **E**를 누르거나 하단 **정비소**를 클릭한다. 기체, 근접, 원거리, 도색을 선택한다. 프리셋 네 칸은 이번 플레이 동안 유지된다.
3. 우측 상단 **상대 AI**의 화살표로 상대를 고른다. **저장 · 장착**으로 격납고에 돌아가거나 정비소에서 **Space**로 바로 출격한다. **AI 훈련**은 같은 전투에 피해량과 초당 피해량을 표시한다.
4. **P**로 일시 정지하거나 경기가 끝나면 정비소 또는 격납고로 돌아갈 수 있다. 복귀 시 현재 라운드가 종료된다.

| 입력 | 동작 |
|---|---|
| 마우스 이동 | 좌우 회전과 상하 조준. Q 근접 추적 시에도 높이는 직접 조절 |
| 좌클릭 | 선택한 무기로 공격. 원거리 무기와 회전 절단기는 누른 채 반복 가능 |
| 우클릭 | 정면 방어, 강타 직전에 누르면 패링 |
| F | 근접과 원거리 전환. 전환한 뒤 새로 클릭해 공격 |
| WASD / Shift | 이동 / 돌진 |
| V / Q | 1·3인칭 전환 / 근접 추적·원거리 보조 켜기 또는 끄기 |
| P / R | AI 일시 정지 또는 PvP 메뉴 / AI 재시작 또는 PvP 재경기 신청 |

## 빌드

Blender 4.3.2, Python 3과 Pillow, NumPy, liblz4, Luau CLI 0.751, Rojo 7.7.1을 PATH에 넣고 저장소 루트에서 실행한다. 이전 바이너리와 D07 원본 에셋은 회귀 테스트에 쓰이므로 유지한다.

```sh
bash tools/build.sh
```

[이전 v0.3.3](dist/Mechfight-v0.3.3.rbxl) · [v0.3.2](dist/Mechfight-v0.3.2.rbxl) · [v0.3.1](dist/Mechfight-v0.3.1.rbxl) · [v0.3](dist/Mechfight-v0.3.rbxl) · [v0.2](dist/IronPit-v0.2.rbxl) · [v0.1](dist/IronPit-v0.1.rbxl) · [초기 기획](docs/concept.md)

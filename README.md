# FILAMENT · IRON PIT v0.1

[**IronPit-v0.1.rbxl 다운로드**](https://github.com/darkkyoung/Roblox_ArmoredCore/raw/refs/heads/main/dist/IronPit-v0.1.rbxl) · [조작과 테스트 안내](docs/v0.1.md) · [초기 기획](docs/concept.md) · [콘셉트 아트](docs/concept-art/)

PC용 1인 플레이 테스트판. 폐제철소 한 곳에서 주황색 FOUNDRY 07을 조종해 BREAKER 12와 대결한다. Roblox Studio에서 다운로드한 파일을 열고 **Play (F5)** 를 누른 뒤 **Space**로 교전을 시작한다. Run 모드에서는 플레이어용 스크립트가 시작되지 않는다.

| 입력 | 동작 |
|---|---|
| V | 조종석과 3인칭 전환. 대기 중에도 사용 가능 |
| WASD / Shift | 이동 / 입력 방향으로 짧은 돌진 |
| 마우스 왼쪽 / 오른쪽 | 기관포 연사 / 유압 펀치 |
| F | 정면 방어. 강타 직전 누르면 반격 |
| Q | 자동 추적 켜기·끄기. 수동 조준은 마우스 좌우 또는 방향키 좌우 |
| P / R | 일시 정지·재개 / 정지 또는 경기 종료 후 재시작 |

처음에는 자동 추적이 켜진다. 거리를 좁힌 뒤 기관포를 쉬어 열을 내리고, 16스터드 안에서 펀치를 시도해 보자. 노란 경고가 뜨면 상대 팔이 뻗는 타이밍에 맞춰 F를 누른다.

모든 기체와 경기장 파츠는 파일에 포함되어 있다. 효과음은 Roblox 기본 사운드 경로를 이용하며, 설치 환경에 따라 일부 소리가 달라질 수 있다. 이 버전은 클라이언트에서 각자 별도로 실행하는 AI 대전이다. 저장, 멀티플레이, 모바일 조작은 포함하지 않는다.

## 빌드

저장소 루트에서 Python 3, liblz4, Luau CLI와 luau-compile, Rojo 7.7.1을 준비한 후 다음을 실행한다.

```sh
bash tools/build.sh
```

생성 도구는 표준 파츠 기반의 모델을 build/Foundry.rbxmx에 만들고 Rojo가 스크립트와 합쳐 dist/IronPit-v0.1.rbxl을 빌드한다. 빌드 스크립트는 로직과 파일 검증 및 모의 실행을 포함한다. 스튜디오 전용 수동 확인 항목은 [검증 안내](docs/v0.1.md)에 있다.

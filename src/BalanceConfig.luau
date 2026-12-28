-- MECHFIGHT 0.6 | Studio 편집 모드에서 수정하고 F5로 다시 실행하세요.
-- 순서는 메시 ID와 연결됩니다. 기체와 무기의 순서, code, tip은 유지하세요.
-- hp 장갑 / speed 보행 ST/s / accel 가감속 % / turn 선회 % / dash 돌진 속도 %
-- regen 초당 추력 회복 / cool 초당 냉각 / guard 가드 피해 감소 % / resist 넉백 저항 %
-- 모든 비율은 100이 100%입니다. guard와 resist는 0~100 사이를 권장합니다.
local B={}
B.frames={
    {code='L03',name='SWIFT',label='경량형',
        hp=820, speed=26, accel=130, turn=130, dash=125,
        regen=23, cool=21, guard=65, resist=10},
    {code='D07',name='FOUNDRY',label='균형형',
        hp=1000, speed=21, accel=100, turn=100, dash=100,
        regen=16, cool=21, guard=80, resist=25},
    {code='H09',name='ANVIL',label='중량형',
        hp=1260, speed=16, accel=70, turn=75, dash=80,
        regen=12, cool=18, guard=90, resist=50},
    {code='S14',name='KILN',label='화력지원형',
        hp=920, speed=19, accel=90, turn=95, dash=95,
        regen=14, cool=31, guard=70, resist=20},
}

-- 근접 M01~04, 원거리 R01~04. dmg 1타 피해, cd 대기(초), wind 준비(초),
-- heat 발열, reach 거리, force 넉백, drain 가드 시 추력 피해. 다단 공격은 1타 기준.
B.tools={
 {label='유압 펀치',info='기본 강타   ·   균형 잡힌 반동',wind=.27,cd=1.04,heat=13,dmg=236,force=76,drain=19,reach=16.4},
 {label='중공업 해머',info='내려치기   ·   가드 압박',wind=.49,cd=1.61,heat=24,dmg=345,force=92,drain=52,reach=16.7},
 {label='회전 절단기',info='누르는 동안 연속 절단   ·   고발열',wind=.14,cd=.58,heat=11,dmg=54,force=9,drain=6,reach=16},
 {label='유압 충격기',info='전진 타격   ·   강한 넉백',wind=.36,cd=1.46,heat=22,dmg=260,force=132,drain=27,reach=18.5},
}
B.guns={
 {label='회전 기관포',info='지속 연사   ·   발열 주의',cd=.098,heat=7.7,dmg=19,reach=220,tip=7.42},
 {label='중형 캐논',info='3점사   ·   중거리 집중 사격',cd=.69,heat=8,dmg=41,reach=180,tip=7.76},
 {label='산탄포',info='7갈래 확산   ·   근거리 특화',cd=.85,heat=27,dmg=29,reach=68,tip=6.72},
 {label='일제 발사기',info='4발 일제 사격   ·   지연 폭발',cd=1.56,heat=39,dmg=62,reach=156,tip=6.4},
}

-- 적도 같은 기체와 무기를 사용합니다. 적 전용 설정은 이 구역에서 조정하세요.
-- 기본 상대 1~4. hp=0은 기체 장갑 자동 적용, 양수는 적 장갑 직접 지정.
-- melee, ranged는 장착 번호(1~4), meleePct와 rangedPct는 피해 배율(%).
-- meleeDelay와 rangedDelay는 적의 추가 근접·사격 대기(초)입니다.
-- telegraph는 적의 추가 공격 예고 시간(초)입니다. 생략하면 0입니다.
-- range는 선호 거리(ST), strafe는 횡이동량, guardDuty는 방어 반응 비율(0~1),
-- fireDuty는 사격 구간 비율(0~1), period는 전술 전환 주기(초).
B.defaultBot=2
B.bots={
    {melee=3,ranged=2,hp=0,meleePct=100,rangedPct=100,
        style='측면 기습',range=13,strafe=.86,guardDuty=.16,fireDuty=.45,period=4.2},
    {melee=1,ranged=1,hp=0,meleePct=73,rangedPct=74,
        meleeDelay=.68,rangedDelay=.092,telegraph=.27,style='균형 교전',range=14,strafe=.48,guardDuty=.4,fireDuty=.39,period=9},
    {melee=2,ranged=3,hp=0,meleePct=100,rangedPct=100,
        style='가드 압박',range=13,strafe=.18,guardDuty=.82,fireDuty=.42,period=6},
    {melee=4,ranged=4,hp=0,meleePct=100,rangedPct=100,
        style='거리 유지',range=55,strafe=.38,guardDuty=.28,fireDuty=.84,period=7},
}

-- 공통 물리와 전투 규칙. D07의 가속과 넉백 기준은 v0.5와 같습니다.
B.drive={accel=103,brake=125,burstBrake=240,turn=3.85,keyTurn=2.32,mouse=.0036,
    dashSpeed=59,dashTime=.19,dashCD=1.12,dashCost=34,guardSpeed=.47,swingSpeed=.46}
B.rules={guardDrain=8,guardArc=1.16,parryTime=.18,guardBreak=.61,parryStun=.67,
    rangedDrain=2,hotReset=32,shotCooling=1,burstGap=.083,hitStop=.078,guardStop=.048,
    sawStop=.017,hitStun=.39,sawStun=.065,guardPush=18,parryPush=58,shotPush=1.55}
-- Q 원거리 보조. 시야각은 조준축 기준 좌우 각도, 감도는 기본값의 비율.
B.aim={degrees=7,sensitivity=.75}
return B

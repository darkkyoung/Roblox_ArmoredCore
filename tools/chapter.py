"""Expose the very same v0.7 motor in an isolated module with ship collision."""
from pathlib import Path
s=Path('src/Combat.luau').read_text()
def replace(start,end,code):
    global s
    a=s.index(start); b=s.index(end,a)
    s=s[:a]+code+'\n'+s[b:]
replace('function C.trace','function C.assist','-- The chapter supplies a ray test against the current deck.')
replace('local function confine','local function separate','local function confine(a) C.clip(a) end')
s=s.replace("require('./BalanceConfig')","require('../src/BalanceConfig')")
s=s.replace('return C\n','C.motor,C.split,C.attack,C.flight,C.brain=update,separate,strike,fly,ai\nreturn C\n')
assert 'C.motor' in s
Path('build/ShipMotor.luau').write_text(s)

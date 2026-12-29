from pathlib import Path
src=Path('tests/global07.luau').read_text()
for marker,file in [('INJECT_QUEUE','MatchQueue'),('INJECT_SERVICE','MatchService')]:
    src=src.replace(marker,'(function()\n'+Path('src',file+'.luau').read_text()+'\nend)()')
Path('build/global07.luau').write_text(src)

"""Render actual working meshes from the saved v0.8.4 library. -- --proof
runs a lower sample sheet for checking the moulded covers and stencils."""
from pathlib import Path
import bpy
assert Path(bpy.data.filepath).stem=='Mechfight-v0.8.4'
# Reuse the same studio lights, camera and stage as the preceding revision.
exec(Path('tools/preview083.py').read_text())
proof='--proof' in sys.argv
s.cycles.samples=12 if proof else 86
s.render.resolution_percentage=67 if proof else 100
s.render.image_settings.quality=96
def shot(name,*args):
    if '--only' in sys.argv and name not in sys.argv: return
    snap(('/tmp/'+name if proof else name),*args)
def spin(turn):
    for col,x in zip(list(s.collection.children),[25.5,8.5,-8.5,-25.5]):
        pivot=V((x,0,0))
        for obj in col.objects:
            obj.matrix_world=Matrix.Translation(pivot)@Matrix.Rotation(turn,4,'Z')@Matrix.Translation(-pivot)@obj.matrix_world
    bpy.context.view_layer.update()
for x in (25.5,8.5,-8.5,-25.5):key(x)
stage()
spin(.39)
shot('Forge084',(0,90,25),(0,.4,6.3),67,2120,606)
shot('Foundry084',(9.3,50,19.5),(8.5,.8,9.1),15.25,1460,820)
spin(-.12)
shot('Tail084',(8.5,-46,16),(8.5,-.45,8.63),15.63,1440,792)
shot('Aft084',(0,-85,28),(0,.26,6.26),67,2120,616)
# Identical camera, rotation, lighting and operator loadout for the two revisions.
if '--only' not in sys.argv or 'Compare084' in sys.argv:
    spin(.12)
    for col in list(s.collection.children):
        for ob in col.objects:
            if col.name.startswith('D07'):
                ob.location.x-=17
            else:ob.hide_render=True
    old=Path('models/v0.8.3/Mechfight-v0.8.3.blend')
    with bpy.data.libraries.load(str(old.resolve())) as (source,dest):
        dest.collections=[name for name in source.collections if name.startswith('D07')]
    previous,=dest.collections
    s.collection.children.link(previous)
    bpy.context.view_layer.update()
    assert len(previous.objects)==14
    pivot=V((8.5,0,0))
    for ob in previous.objects:
        ob.matrix_world=Matrix.Translation(pivot)@Matrix.Rotation(.39,4,'Z')@Matrix.Translation(-pivot)@ob.matrix_world
    bpy.context.view_layer.update()
    shot('Compare084',(0,52,21),(0,.65,8.52),32.2,2000,646)

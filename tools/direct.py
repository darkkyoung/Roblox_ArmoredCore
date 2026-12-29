"""Author the chapter's control rigs and bake Blender's Bezier curves into the place.
Clips can also be edited in models/Direction082.blend, then exported with
blender -b models/Direction082.blend -P tools/direct.py -- --export
"""
import bpy, sys, math, json
from pathlib import Path
from mathutils import Vector
root=Path.cwd()
fps=24
# Eye and hand positions in studs relative to the shot origin. Wrist positions
# are pinned during support. The biomechanical elbow pole is solved at playback.
wake=[
 (0, (0,.62,.92),(28,-18,-61),(-1.1,.17,-.22),(.83,.14,.2),(.2,.1,0)),
 (.6, (.05,.65,.84),(18,-14,-54),(-1.1,.17,-.22),(.78,.33,.07),(.2,.35,0)),
 (1.12,(.18,.86,.66),(-9,-7,-31),(-1,.19,-.43),(.8,.68,-.74),(.05,.6,0)),
 (1.46,(.27,1.04,.59),(-26,-3,-19),(-.85,.17,-.79),(.96,.17,-.75),(0,0,0)),
 (1.95,(.12,1.95,.45),(-38,3,-11),(-.85,.17,-.79),(.96,.17,-.75),(0,0,0)),
 (2.22,(-.23,2.15,.38),(-42,10,6),(-.85,.17,-.79),(.96,.17,-.75),(0,.34,0)),
 (2.54,(-.36,1.83,.24),(-37,11,10),(-.85,.17,-.79),(.7,.63,-.99),(0,.73,0)),
 (3.03,(-.19,2.94,.18),(-22,4,5),(-.84,.91,-.7),(.51,1.72,-1.16),(.31,.75,0)),
 (3.61,(.08,4.42,.08),(-9,-4,-4),(-1.18,2.93,-1.02),(.54,3.14,-1.33),(.42,.81,0)),
 (3.86,(.19,4.69,0),(4,-6,-5),(-1.02,3.21,-1.19),(.64,3.38,-1.43),(.31,.85,0)),
 (4.42,(0,4.5,0),(0,0,0),(-.95,3.24,-1.04),(.6,3.44,-1.29),(.35,.82,0))]
# The rail is tilted. Each hand releases, reaches, closes, and stays at its
# own rung while the other arm moves.
climb=[
 (0,(0,4.5,9.5),(6,0,0),(-.95,3.24,8.46),(.6,3.44,8.21),(.35,.82,0)),
 (.41,(.12,4.18,7.38),(29,-7,-6),(-.93,4.67,5.95),(.89,4.52,6.28),(.05,.37,0)),
 (.64,(.21,4.56,6.52),(33,-8,-8),(-.94,5.18,5.24),(.94,4.3,5.61),(.12,.96,0)),
 (.8,(.12,4.7,6.4),(22,1,-3),(-.94,5.18,5.24),(.94,4.3,5.61),(1,1,0)),
 (1.15,(-.16,5.46,6.15),(19,7,5),(-.94,5.18,5.24),(.86,5.84,5.12),(1,0,0)),
 (1.36,(-.16,5.62,5.94),(29,4,5),(-.94,5.18,5.24),(.94,6.06,4.87),(1,1,0)),
 (1.69,(.16,6.38,5.59),(21,-7,-6),(-.88,6.72,4.86),(.94,6.06,4.87),(0,1,0)),
 (1.89,(.13,6.59,5.41),(24,-4,-5),(-.94,6.94,4.5),(.94,6.06,4.87),(1,1,0)),
 (2.23,(-.18,7.25,5.1),(16,6,5),(-.94,6.94,4.5),(.94,7.82,4.13),(1,.14,0)),
 (2.42,(-.13,7.59,4.99),(11,4,3),(-.94,6.94,4.5),(.94,7.82,4.13),(1,1,0)),
 (2.71,(.03,8.17,4.52),(-5,-9,-6),(-.92,8.06,3.46),(.94,7.82,4.13),(.14,1,0)),
 (3.04,(.31,8.9,3.73),(-19,-18,-12),(-.94,8.08,3.17),(.94,7.82,4.13),(.66,.81,0)),
 (3.3,(.12,9.02,2.86),(-33,-43,-13),(-.94,8.08,3.17),(.76,8.14,2.77),(.7,.74,0))]
# Camera relative to head, looking out of the seat.
seat=[
 (0,(.14,.55,.47),(-32,15,8),(-1.3,-1,-.4),(1.37,-.5,-.58),(.14,.25,0)),
 (.38,(-.04,-.09,.13),(-23,-6,-4),(-1.22,-.95,-.78),(1.15,-.71,-1.45),(.16,.05,0)),
 (.57,(0,.05,.08),(-13,-9,-2),(-.91,-.88,-1.42),(1.06,-.91,-1.62),(.05,.64,0)),
 (.9,(0,.02,0),(-16,8,1),(-1.06,-.91,-1.62),(1.06,-.91,-1.62),(.68,1,0)),
 (1.13,(0,-.045,0),(-19,7,2),(-1.06,-.91,-1.62),(1.06,-.91,-1.62),(1,1,0)),
 (1.66,(0,0,0),(-6,0,0),(-1.06,-.91,-1.62),(1.06,-.91,-1.62),(1,1,0)),
 (2.43,(0,.035,.03),(3,0,0),(-1.06,-.91,-1.62),(1.06,-.91,-1.62),(1,1,0)),
 (3,(0,0,0),(0,0,0),(-1.06,-.91,-1.62),(1.06,-.91,-1.62),(1,1,0))]
# Mechanical rig channels: pelvis xyz, torso rotation, neck rotation,
# shoulder pitches and spread, forearm pitches and barrel rotation.
zero=((0,0,0),)*5
boss=[
 (0,(0,-1.02,.57),(-14,10,-4),(-12,15,0),(-10,-5,6),(-23,-25,0)),
 (.92,(0,-.98,.58),(-13,10,-4),(8,6,3),(-10,-5,6),(-23,-25,0)),
 (1.29,(.35,-.41,.17),(-6,3,4),(7,-16,-4),(-14,8,6),(-16,-8,4)),
 (1.64,(-.24,-.6,.1),(-9,-6,-4),(5,4,2),(3,-14,8),(-12,-19,12)),
 (2.17,(.26,-.26,.04),(-5,9,5),(3,-7,-4),(-16,6,5),(-21,-6,23)),
 (2.69,(-.22,-.49,0),(-9,-8,-3),(7,8,3),(9,-14,8),(-4,-17,41)),
 (3.19,(.22,-.17,0),(-4,5,3),(1,-7,-3),(-5,8,5),(-17,-6,47)),
 (3.51,(-.11,-.7,.28),(-13,-9,-5),(7,6,4),(11,-22,11),(-6,-17,57)),
 (3.84,(0,-.12,0),(-4,-16,0),(3,16,1),(-5,19,9),(4,23,126)),
 (4.16,(.12,-.43,.16),(-8,8,3),(5,-9,-2),(-17,-14,12),(12,6,296)),
 (4.66,*zero[:-1],(0,0,540)),
 (4.95,*zero[:-1],(0,0,720))]
refit=[(0,*zero),(.73,(0,-.44,.06),(-6,0,0),(-11,24,1),(-13,-13,5),(0,0,0)),
 (1.5,(0,-.19,0),(1,0,0),(-14,19,1),(-16,-16,7),(0,0,0)),
 (1.77,(0,-.32,.16),(3,0,2),(-10,6,-1),(-14,-12,7),(0,0,0)),
 (2.6,(0,-.19,0),(1,0,0),(-14,-23,1),(-16,-16,7),(0,0,0)),
 (3.44,(0,-.19,0),(1,0,0),(-14,-17,1),(-16,-16,7),(0,0,0)),
 (3.56,(0,-.45,.17),(6,0,0),(-19,-8,1),(-10,-10,8),(1,-3,0)),
 (4.2,(0,0,0),(0,-9,1),(-9,26,1),(-18,9,4),(19,6,77)),
 (4.72,(0,-.17,0),(-3,7,0),(1,-12,-1),(-9,-18,8),(4,16,368)),
 (5.37,*zero[:-1],(0,0,720))]
boot=[(0,(0,-1.18,.35),(-13,0,0),(-17,0,0),(5,5,1),(-15,-15,0)),
 (4.35,(0,-1.18,.35),(-13,0,0),(-17,0,0),(5,5,1),(-15,-15,0)),
 (4.62,(0,-1.32,.4),(-15,0,0),(8,0,0),(-4,-4,5),(-9,-9,0)),
 (5.45,(0,.12,0),(3,0,0),(-3,0,0),(-11,-13,9),(3,4,0)),
 (5.74,(0,-.19,.07),(-4,0,0),(4,0,0),(-6,-8,5),(-3,-4,0)),(6.25,*zero)]
land=[(0,*zero),(.25,(0,-.28,.12),(-6,0,0),(-4,0,0),(-9,-9,5),(-7,-7,0)),
 (.39,(0,-1.73,.53),(-21,3,-6),(-17,-1,6),(-16,-19,11),(-18,-14,0)),
 (.68,(0,-.92,.32),(-11,1,2),(5,0,-1),(-8,-9,9),(-8,-6,0)),
 (.95,(0,-1.08,.33),(-14,0,0),(1,0,0),(-10,-10,8),(-10,-7,0)),
 (1.49,(0,-.84,.31),(-9,0,0),(12,19,0),(-8,-9,8),(-6,-7,0)),(2.33,*zero)]
clips=dict(Wake=wake,Climb=climb,Seat=seat,Breaker=boss,Refit=refit,Boot=boot,Land=land)
pilot=['Eye','Gaze','Glove.L','Glove.R','Grip']
mech=['Spine','Hull','Head','Shoulders','Wrists']
def author():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.fps=fps
    scene.frame_end=1
    for i,(clip,frames) in enumerate(clips.items()):
        human=i<3
        bones=pilot if human else mech
        data=bpy.data.armatures.new(clip)
        rig=bpy.data.objects.new(clip,data)
        scene.collection.objects.link(rig)
        rig.location=(i*6,0,0)
        bpy.context.view_layer.objects.active=rig
        bpy.ops.object.mode_set(mode='EDIT')
        for n in bones:
            b=data.edit_bones.new(n)
            b.head=(0,0,0); b.tail=(0,.45,0)
        bpy.ops.object.mode_set(mode='OBJECT')
        for row in frames:
            frame=round(row[0]*fps)+1
            scene.frame_end=max(frame,scene.frame_end)
            for n,values in zip(bones,row[1:]):
                bone=rig.pose.bones[n]
                if n in ('Head','Hull','Gaze'):
                    bone.rotation_mode='XYZ'
                    bone.rotation_euler=tuple(math.radians(a) for a in values)
                    prop='rotation_euler'
                else:
                    x,y,z=values
                    bone.location=(x,-z,y) if n in ('Eye','Glove.L','Glove.R','Spine') else tuple(a/100 for a in values)
                    prop='location'
                bone.keyframe_insert(data_path=prop,frame=frame,group=n)
        for curve in rig.animation_data.action.fcurves:
            for key in curve.keyframe_points:
                key.interpolation='BEZIER'
                key.handle_left_type=key.handle_right_type='AUTO_CLAMPED'
    scene.frame_set(1)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'models/Direction082.blend'),compress=True)
if '--export' not in sys.argv: author()
def bake():
    streams=[]
    for i,clip in enumerate(clips):
        rig=bpy.data.objects[clip]
        frames=[]
        for frame in range(1,round(rig.animation_data.action.frame_range[1])+1):
            bpy.context.scene.frame_set(frame)
            row=[]
            for n in pilot if i<3 else mech:
                b=rig.pose.bones[n]
                if n in ('Head','Hull','Gaze'):row.extend(math.degrees(a) for a in b.rotation_euler)
                elif n in ('Eye','Glove.L','Glove.R','Spine'):
                    x,y,z=b.location
                    row.extend((x,z,-y))
                else:row.extend(a*100 for a in b.location)
            assert len(row)==15 and all(map(math.isfinite,row))
            frames.append('{'+','.join(f'{a:.4f}'.rstrip('0').rstrip('.') if abs(a)>.00005 else '0' for a in row)+'}')
        streams.append(clip+'={\n'+',\n'.join(frames)+'}')
        print(clip,len(frames),'frames')
    result='-- Generated by tools/direct.py\nreturn {fps=24,\n'+',\n'.join(streams)+'}\n'
    assert len(result)<180000
    (root/'build/Motion.luau').write_text(result)
bake()

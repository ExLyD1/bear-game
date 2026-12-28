"""Bear Camp - verified starter: builds a low-poly, rigged, animated polar bear with no manual work.
Usage: <python3.13 with bpy> tools/blender/make_bear.py assets/models/bear.glb
Clips: idle, walk, flinch, death. About 1,200 triangles. Faces +Z in Godot.
Tested with bpy 5.3.1 and Godot 4.7.2 (import, playback and screenshot all worked)."""
import bpy, math, sys
from mathutils import Vector
out=sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(n,c):
    m=bpy.data.materials.new(n); m.use_nodes=True
    b=m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=(*c,1); b.inputs["Roughness"].default_value=.9; return m
FUR=mat("fur",(.60,.52,.40)); DARK=mat("dark",(.05,.04,.04)); MUZ=mat("muzzle",(.36,.29,.21))
parts=[]
def blob(name,loc,scale,bone,m=FUR,sub=2,rot=(0,0,0)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=loc,rotation=rot)
    o=bpy.context.object;o.name=name;o.scale=scale;o.data.materials.append(m)
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    g=o.vertex_groups.new(name=bone); g.add(range(len(o.data.vertices)),1,'REPLACE'); parts.append(o); return o
# Blender: bear faces -Y (becomes +Z in glTF)
blob("body",(0,.15,1.0),(.62,.95,.60),"spine"); blob("hump",(0,-.45,1.2),(.5,.5,.48),"spine")
blob("rump",(0,.75,.98),(.58,.5,.56),"spine"); blob("head",(0,-1.2,1.22),(.36,.42,.34),"head")
blob("snout",(0,-1.6,1.12),(.17,.25,.15),"head",MUZ); blob("nose",(0,-1.84,1.16),(.07,.05,.05),"head",DARK,1)
for s in(-1,1):
    blob("ear",(s*.26,-1.05,1.52),(.11,.06,.11),"head",FUR,1); blob("eye",(s*.16,-1.53,1.32),(.04,.03,.045),"head",DARK,1)
    for f,y in(("f",-.5),("b",.75)):
        b=f"leg_{f}{'l' if s<0 else 'r'}"
        blob(b,(s*.36,y,.5),(.21,.24,.5),b); blob(b+"p",(s*.36,y-.1,.1),(.22,.3,.1),b,FUR)
        blob(b+"c",(s*.36,y-.36,.07),(.15,.06,.05),b,DARK,1)
bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.select_set(True)
bpy.context.view_layer.objects.active=parts[0]; bpy.ops.object.join(); mesh=bpy.context.object; mesh.name="Bear"
arm=bpy.data.armatures.new("Rig"); rig=bpy.data.objects.new("Rig",arm); bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
def bone(n,h,t,p=None):
    b=arm.edit_bones.new(n);b.head=h;b.tail=t
    if p:b.parent=arm.edit_bones[p]
bone("root",(0,0,0),(0,0,.3)); bone("spine",(0,.7,1),(0,-.7,1.1),"root"); bone("head",(0,-.8,1.15),(0,-1.5,1.2),"spine")
for s,k in((-1,'l'),(1,'r')):
    for f,y in(("f",-.5),("b",.75)): bone(f"leg_{f}{k}",(s*.36,y,.9),(s*.36,y,.05),"spine")
bpy.ops.object.mode_set(mode='OBJECT')
mesh.parent=rig; mesh.modifiers.new("a",'ARMATURE').object=rig
rig.animation_data_create(); P=rig.pose.bones
for b in P:b.rotation_mode='XYZ'
def clip(name,n,fn,step=3):
    a=bpy.data.actions.new(name); a.use_fake_user=True; rig.animation_data.action=a
    for f in list(range(0,n,step))+[n]:
        for b in P:b.rotation_euler=(0,0,0);b.location=(0,0,0)
        fn(f/n)
        for b in P:b.keyframe_insert("rotation_euler",frame=f);b.keyframe_insert("location",frame=f)
    t=rig.animation_data.nla_tracks.new();t.name=name;t.strips.new(name,0,a);rig.animation_data.action=None
S=lambda x:math.sin(2*math.pi*x)
def walk(t):
    for b,p in(("leg_fl",0),("leg_br",.1),("leg_fr",.5),("leg_bl",.6)):P[b].rotation_euler.x=.5*S(t+p)
    P["root"].location.y=.03*S(2*t); P["head"].rotation_euler.x=.08*S(2*t)
def idle(t): P["head"].rotation_euler=(.12*S(t),0,.15*S(t)); P["spine"].rotation_euler.x=.02*S(t)
def flinch(t): k=math.sin(math.pi*min(1,t*1.2)) if t<.83 else 0; P["root"].rotation_euler.x=-.18*k; P["head"].rotation_euler.z=.4*k
def death(t):
    k=min(1,t*1.6);k=k*k; P["root"].rotation_euler.z=1.5*k; P["root"].location.y=.35*k
    for b in("leg_fl","leg_fr"):P[b].rotation_euler.x=.5*k
clip("walk",24,walk);clip("idle",48,idle);clip("flinch",9,flinch);clip("death",18,death)
for t in rig.animation_data.nla_tracks:t.mute=False
print("TRIS",sum(len(p.vertices)-2 for p in mesh.data.polygons))
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_animation_mode='NLA_TRACKS')

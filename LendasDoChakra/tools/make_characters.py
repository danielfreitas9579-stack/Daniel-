# =====================================================================
# make_characters.py — gera os personagens 3D do jogo no Blender (bpy)
#
# Uso:  python3 tools/make_characters.py
# Saída: assets/characters/<nome>.glb (malha + esqueleto + animações)
#
# Cada personagem é low-poly estilo anime "chibi" (cabeça grande), com
# um esqueleto simples e animações feitas por código. Para trocar por
# artes finais, basta substituir o .glb mantendo os nomes das animações.
# =====================================================================
import bpy, bmesh, math, os, sys
from mathutils import Vector, Matrix, Quaternion

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'characters')
os.makedirs(OUT, exist_ok=True)
FPS = 24

def hexcol(h):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    # sRGB -> linear (glTF guarda cor linear)
    return [((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c] + [1.0]

# ----------------------------------------------------------------- esqueleto
BONES = [
    # nome, pai, cabeça, cauda
    ('hips', None, (0, 0, 0.74), (0, 0, 0.86)),
    ('spine', 'hips', (0, 0, 0.86), (0, 0, 1.02)),
    ('chest', 'spine', (0, 0, 1.02), (0, 0, 1.2)),
    ('head', 'chest', (0, 0, 1.2), (0, 0, 1.75)),
    ('arm_l', 'chest', (0.2, 0, 1.16), (0.26, 0, 0.9)),
    ('forearm_l', 'arm_l', (0.26, 0, 0.9), (0.29, 0, 0.64)),
    ('arm_r', 'chest', (-0.2, 0, 1.16), (-0.26, 0, 0.9)),
    ('forearm_r', 'arm_r', (-0.26, 0, 0.9), (-0.29, 0, 0.64)),
    ('thigh_l', 'hips', (0.1, 0, 0.74), (0.1, 0, 0.42)),
    ('shin_l', 'thigh_l', (0.1, 0, 0.42), (0.1, 0, 0.08)),
    ('thigh_r', 'hips', (-0.1, 0, 0.74), (-0.1, 0, 0.42)),
    ('shin_r', 'thigh_r', (-0.1, 0, 0.42), (-0.1, 0, 0.08)),
]
BONE_NAMES = [b[0] for b in BONES]
BONE_POS = {b[0]: (Vector(b[2]), Vector(b[3])) for b in BONES}

# ----------------------------------------------------------------- malha
class Builder:
    def __init__(self):
        self.bm = bmesh.new()
        self.dl = self.bm.verts.layers.deform.verify()
        self.mats = []

    def mat(self, name):
        if name not in self.mats:
            self.mats.append(name)
        return self.mats.index(name)

    def _finish(self, geom_verts, bone, mat, smooth, m):
        bm = self.bm
        bmesh.ops.transform(bm, matrix=m, verts=geom_verts)
        gi = BONE_NAMES.index(bone)
        mi = self.mat(mat)
        faces = set()
        for v in geom_verts:
            v[self.dl][gi] = 1.0
            faces.update(v.link_faces)
        for f in faces:
            f.material_index = mi
            f.smooth = smooth

    def sphere(self, loc, scale, bone, mat, seg=12, rings=8, smooth=True, rot=None):
        r = bmesh.ops.create_uvsphere(self.bm, u_segments=seg, v_segments=rings, radius=1.0)
        m = Matrix.Translation(Vector(loc)) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*scale, 1))
        self._finish(r['verts'], bone, mat, smooth, m)

    def box(self, loc, size, bone, mat, rot=None):
        r = bmesh.ops.create_cube(self.bm, size=1.0)
        m = Matrix.Translation(Vector(loc)) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*size, 1))
        self._finish(r['verts'], bone, mat, False, m)

    def _along(self, a, b):
        a, b = Vector(a), Vector(b)
        d = b - a
        q = Vector((0, 0, 1)).rotation_difference(d.normalized())
        return Matrix.Translation((a + b) / 2) @ q.to_matrix().to_4x4(), d.length

    def cyl(self, a, b, r1, r2, bone, mat, seg=10, smooth=True):
        m, length = self._along(a, b)
        res = bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=seg,
                                    radius1=r1, radius2=r2, depth=length)
        self._finish(res['verts'], bone, mat, smooth, m)

    def cone(self, a, b, r, bone, mat, seg=6):
        self.cyl(a, b, r, 0.0, bone, mat, seg=seg, smooth=False)


def build_character(spec):
    B = Builder()
    S = spec.get
    hs = S('head', 1.0)          # tamanho da cabeça
    bw = S('body', 1.0)          # largura do corpo
    hz = 1.47                    # centro da cabeça
    # cabeça e rosto
    B.sphere((0, 0, hz), (0.27 * hs, 0.26 * hs, 0.26 * hs), 'head', 'skin')
    if S('mask'):
        B.sphere((0, -0.02, hz - 0.1 * hs), (0.245 * hs, 0.235 * hs, 0.12 * hs), 'head', 'mask')
    ey = -0.235 * hs
    for sx in (1, -1):
        B.sphere((sx * 0.095 * hs, ey, hz - 0.01), (0.045 * hs, 0.03, 0.065 * hs), 'head', 'eye', seg=8, rings=6)
        B.sphere((sx * 0.08 * hs, ey - 0.022, hz + 0.02 * hs), (0.016 * hs, 0.01, 0.018 * hs), 'head', 'white', seg=6, rings=4)
        B.box((sx * 0.1 * hs, ey + 0.005, hz + 0.09 * hs), (0.09 * hs, 0.02, 0.018), 'head', 'hair',
              rot=Matrix.Rotation(sx * -0.18, 4, 'Y'))  # sobrancelhas
    # cabelo
    hair = S('hair', 'spiky')
    top = hz + 0.05 * hs
    if hair == 'spiky':
        B.sphere((0, 0.03, top + 0.02), (0.285 * hs, 0.28 * hs, 0.24 * hs), 'head', 'hair', smooth=False)
        spikes = [((0, 0.05, 0.22), (0, 0.15, 0.52)), ((0.13, 0.06, 0.18), (0.32, 0.18, 0.4)),
                  ((-0.13, 0.06, 0.18), (-0.32, 0.18, 0.4)), ((0.2, 0.1, 0.0), (0.42, 0.25, 0.08)),
                  ((-0.2, 0.1, 0.0), (-0.42, 0.25, 0.08)), ((0, 0.2, 0.1), (0, 0.48, 0.18)),
                  ((0.1, 0.22, -0.05), (0.22, 0.46, -0.12)), ((-0.1, 0.22, -0.05), (-0.22, 0.46, -0.12)),
                  ((0.08, -0.16, 0.14), (0.16, -0.32, 0.0)), ((-0.06, -0.17, 0.15), (-0.18, -0.33, 0.04)),
                  ((0.0, -0.18, 0.16), (0.02, -0.36, 0.02))]
        for a, b in spikes:
            B.cone(Vector(a) * hs + Vector((0, 0, top)), Vector(b) * hs + Vector((0, 0, top)), 0.085 * hs, 'head', 'hair')
    elif hair == 'long':
        B.sphere((0, 0.03, top + 0.02), (0.29 * hs, 0.29 * hs, 0.24 * hs), 'head', 'hair')
        B.box((0, 0.17 * hs, hz - 0.2), (0.5 * hs, 0.1, 0.55), 'head', 'hair')
        B.box((0, -0.2 * hs, top + 0.12 * hs), (0.42 * hs, 0.08, 0.1), 'head', 'hair')
    elif hair == 'bun':
        B.sphere((0, 0.03, top), (0.28 * hs, 0.28 * hs, 0.22 * hs), 'head', 'hair')
        B.sphere((0, 0.12, top + 0.25 * hs), (0.11, 0.11, 0.11), 'head', 'hair')
        B.cone((0, -0.18 * hs, hz - 0.15), (0, -0.22 * hs, hz - 0.5), 0.12, 'head', 'hair', seg=8)  # barba
    elif hair == 'hood':
        B.sphere((0, 0.02, hz + 0.02), (0.31 * hs, 0.3 * hs, 0.3 * hs), 'head', 'hood', smooth=False)
        B.cone((0, 0.15, hz + 0.1), (0, 0.42, hz - 0.08), 0.15, 'head', 'hood')
    elif hair == 'helmet':
        B.sphere((0, 0.0, top), (0.29 * hs, 0.29 * hs, 0.22 * hs), 'head', 'metal', smooth=False)
        for sx in (1, -1):
            B.cone((sx * 0.2 * hs, 0, top + 0.1), (sx * 0.48 * hs, -0.05, top + 0.42 * hs), 0.06 * hs, 'head', 'horn')
    if S('headband'):
        B.cyl((0, 0, hz + 0.06 * hs), (0, 0, hz + 0.12 * hs), 0.272 * hs, 0.272 * hs, 'head', 'band', seg=14)
        B.box((0, -0.262 * hs, hz + 0.09 * hs), (0.16 * hs, 0.025, 0.06 * hs), 'head', 'metal')
        B.box((0, 0.3 * hs, hz + 0.05), (0.04, 0.02, 0.22), 'head', 'band', rot=Matrix.Rotation(0.4, 4, 'X'))

    # tronco
    B.sphere((0, 0, 1.06), (0.21 * bw, 0.16 * bw, 0.2), 'chest', 'outfit')
    B.sphere((0, 0, 0.9), (0.19 * bw, 0.145 * bw, 0.14), 'spine', 'outfit')
    B.cyl((0, 0, 0.8), (0, 0, 0.87), 0.18 * bw, 0.18 * bw, 'hips', 'outfit2', seg=12)
    B.sphere((0, 0, 0.75), (0.17 * bw, 0.13 * bw, 0.1), 'hips', 'outfit')
    # gola em V / detalhe
    B.box((0, -0.15 * bw, 1.08), (0.06, 0.02, 0.2), 'chest', 'outfit2', rot=Matrix.Rotation(-0.2, 4, 'X'))
    if S('scarf'):
        B.cyl((0, 0, 1.17), (0, 0, 1.25), 0.13, 0.12, 'chest', 'scarf', seg=10)
        B.box((0.05, 0.14, 1.05), (0.08, 0.03, 0.26), 'chest', 'scarf', rot=Matrix.Rotation(0.25, 4, 'X'))
    if S('armor'):
        for sx in (1, -1):
            B.sphere((sx * 0.22 * bw, 0, 1.17), (0.1 * bw, 0.1 * bw, 0.07), 'chest', 'metal', seg=8, rings=6, smooth=False)
        B.box((0, -0.15 * bw, 1.0), (0.3 * bw, 0.04, 0.22), 'chest', 'metal')
    if S('robe'):
        B.cyl((0, 0, 0.82), (0, 0, 0.3), 0.19 * bw, 0.27 * bw, 'hips', 'outfit', seg=12)

    # braços
    for side, sx in (('l', 1), ('r', -1)):
        a0, a1 = BONE_POS['arm_' + side]
        f0, f1 = BONE_POS['forearm_' + side]
        a0 = Vector((a0.x * bw, a0.y, a0.z)); a1 = Vector((a1.x * bw, a1.y, a1.z))
        f1 = Vector((f1.x * bw, f1.y, f1.z))
        B.sphere(a0, (0.075 * bw, 0.075, 0.075), 'arm_' + side, 'outfit', seg=8, rings=6)
        B.cyl(a0, a1, 0.065 * bw, 0.058 * bw, 'arm_' + side, 'outfit', seg=8)
        B.cyl(a1, f1 + Vector((0, 0, 0.04)), 0.056 * bw, 0.05 * bw, 'forearm_' + side, S('sleeve', 'outfit2'), seg=8)
        B.sphere(f1, (0.065 * bw, 0.06, 0.07), 'forearm_' + side, 'skin', seg=8, rings=6)
    # pernas
    for side, sx in (('l', 1), ('r', -1)):
        t0, t1 = BONE_POS['thigh_' + side]
        s0, s1 = BONE_POS['shin_' + side]
        t0 = Vector((t0.x * bw, 0, t0.z)); t1 = Vector((t1.x * bw, 0, t1.z)); s1 = Vector((s1.x * bw, 0, s1.z))
        B.cyl(t0, t1, 0.085 * bw, 0.072 * bw, 'thigh_' + side, 'pants', seg=8)
        B.cyl(t1, s1 + Vector((0, 0, 0.03)), 0.07 * bw, 0.06 * bw, 'shin_' + side, 'wrap', seg=8)
        B.box((s1.x, -0.04, 0.045), (0.11 * bw, 0.2, 0.08), 'shin_' + side, 'dark')

    # arma (presa ao antebraço)
    w = S('weapon')
    hand_r = Vector((BONE_POS['forearm_r'][1].x * bw, 0, BONE_POS['forearm_r'][1].z))
    hand_l = Vector((BONE_POS['forearm_l'][1].x * bw, 0, BONE_POS['forearm_l'][1].z))
    if w == 'katana':
        B.box(hand_r + Vector((0, -0.05, 0)), (0.035, 0.14, 0.035), 'forearm_r', 'dark')
        B.box(hand_r + Vector((0, -0.13, 0)), (0.09, 0.02, 0.06), 'forearm_r', 'metal')
        B.box(hand_r + Vector((0, -0.46, 0)), (0.018, 0.62, 0.05), 'forearm_r', 'blade')
    elif w == 'daggers':
        for h, bn in ((hand_r, 'forearm_r'), (hand_l, 'forearm_l')):
            B.box(h + Vector((0, -0.16, 0)), (0.016, 0.28, 0.04), bn, 'blade')
    elif w == 'bow':
        B.cyl(hand_l + Vector((0, -0.04, 0.42)), hand_l + Vector((0, -0.12, 0)), 0.02, 0.02, 'forearm_l', 'wood', seg=6)
        B.cyl(hand_l + Vector((0, -0.12, 0)), hand_l + Vector((0, -0.04, -0.42)), 0.02, 0.02, 'forearm_l', 'wood', seg=6)
        B.cyl(hand_l + Vector((0, -0.04, 0.42)), hand_l + Vector((0, -0.04, -0.42)), 0.005, 0.005, 'forearm_l', 'white', seg=4)
    elif w == 'axe':
        B.cyl(hand_r + Vector((0, 0.1, 0)), hand_r + Vector((0, -0.85, 0)), 0.035, 0.035, 'forearm_r', 'wood', seg=6)
        B.box(hand_r + Vector((0, -0.75, 0.13)), (0.04, 0.3, 0.3), 'forearm_r', 'blade',
              rot=Matrix.Rotation(0.0, 4, 'X'))
        B.box(hand_r + Vector((0, -0.75, 0.0)), (0.07, 0.12, 0.08), 'forearm_r', 'horn')
    elif w == 'staff':
        B.cyl(hand_r + Vector((0, 0, 0.55)), hand_r + Vector((0, 0, -0.62)), 0.025, 0.025, 'forearm_r', 'wood', seg=6)
        B.sphere(hand_r + Vector((0, 0, 0.6)), (0.06, 0.06, 0.06), 'forearm_r', 'glow', seg=8, rings=6)
    elif w == 'spear':
        B.cyl(hand_r + Vector((0, 0.5, 0)), hand_r + Vector((0, -0.8, 0)), 0.025, 0.025, 'forearm_r', 'wood', seg=6)
        B.cone(hand_r + Vector((0, -0.8, 0)), hand_r + Vector((0, -1.05, 0)), 0.05, 'forearm_r', 'blade', seg=4)
    return B


def make_object(name, spec):
    # limpa a cena
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    # armadura
    arm_data = bpy.data.armatures.new(name + '_rig')
    arm = bpy.data.objects.new(name + '_rig', arm_data)
    scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    bw = spec.get('body', 1.0)
    for bn, parent, h, t in BONES:
        eb = arm_data.edit_bones.new(bn)
        hx = h[0] * bw if bn.startswith(('arm', 'forearm', 'thigh', 'shin')) else h[0]
        tx = t[0] * bw if bn.startswith(('arm', 'forearm', 'thigh', 'shin')) else t[0]
        eb.head = (hx, h[1], h[2]); eb.tail = (tx, t[1], t[2]); eb.roll = 0
        if parent:
            eb.parent = arm_data.edit_bones[parent]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode='OBJECT')
    # malha
    B = build_character(spec)
    me = bpy.data.meshes.new(name + '_mesh')
    B.bm.to_mesh(me); B.bm.free()
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    for bn in BONE_NAMES:
        ob.vertex_groups.new(name=bn)
    pal = spec['colors']
    for mname in B.mats:
        m = bpy.data.materials.new(mname)
        m.diffuse_color = hexcol(pal.get(mname, '#ff00ff'))
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get('Principled BSDF')
        bsdf.inputs['Base Color'].default_value = hexcol(pal.get(mname, '#ff00ff'))
        bsdf.inputs['Roughness'].default_value = 0.8
        if mname in ('glow', 'eye_glow'):
            bsdf.inputs['Emission Color'].default_value = hexcol(pal.get(mname))
            bsdf.inputs['Emission Strength'].default_value = 2.0
        me.materials.append(m)
    ob.parent = arm
    mod = ob.modifiers.new('rig', 'ARMATURE'); mod.object = arm
    s = spec.get('scale', 1.0)
    arm.scale = (s, s, s)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return arm, ob

# ----------------------------------------------------------------- animação
def axis_local(pb, axis_world):
    """Converte um eixo no espaço da armadura para o espaço local do osso (pose de repouso)."""
    return (pb.bone.matrix_local.to_3x3().inverted() @ Vector(axis_world)).normalized()

def rq(pb, rots):
    """rots: lista de (eixo_mundo, graus). Retorna quaternion local."""
    q = Quaternion()
    for ax, deg in rots:
        q = Quaternion(axis_local(pb, ax), math.radians(deg)) @ q
    return q

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
# convenções (frente do personagem = -Y):
#   perna/braço para FRENTE = rotação negativa em X
#   braço esquerdo para FORA = negativa em Y ; direito para fora = positiva em Y
#   cabeça olhando para baixo = positiva em X ; tronco girando = Z

def P(**kw):
    """Pose: dict osso -> lista de rotações; 'loc' = deslocamento do quadril (x,y,z)."""
    return kw

def key_action(arm, name, keys, loop=False):
    act = bpy.data.actions.new(name)
    arm.animation_data_create()
    arm.animation_data.action = act
    pbs = arm.pose.bones
    for pb in pbs:
        pb.rotation_mode = 'QUATERNION'
    for frame, pose in keys:
        for pb in pbs:
            rots = pose.get(pb.name, [])
            pb.rotation_quaternion = rq(pb, rots) if rots else Quaternion()
            pb.keyframe_insert('rotation_quaternion', frame=frame)
            if pb.name == 'hips':
                lw = Vector(pose.get('loc', (0, 0, 0)))
                pb.location = pb.bone.matrix_local.to_3x3().inverted() @ lw
                pb.keyframe_insert('location', frame=frame)
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, int(keys[0][0]), act)
    track.mute = True
    arm.animation_data.action = None
    return act

A_REST = dict(arm_l=[(Y, -12)], arm_r=[(Y, 12)])  # braços levemente abertos

def merge(*ps):
    out = {}
    for p in ps:
        for k, v in p.items():
            if k == 'loc':
                out['loc'] = v
            else:
                out[k] = out.get(k, []) + list(v)
    return out

def make_anims(arm, style):
    two_hand = style == 'heavy'
    # IDLE (respira)
    idle_a = merge(A_REST, P(forearm_l=[(X, -15)], forearm_r=[(X, -25)], loc=(0, 0, 0)))
    idle_b = merge(A_REST, P(forearm_l=[(X, -18)], forearm_r=[(X, -28)], chest=[(X, 3)], head=[(X, -2)], loc=(0, 0, -0.015)))
    key_action(arm, 'idle', [(0, idle_a), (24, idle_b), (48, idle_a)], loop=True)
    # WALK
    def walk_pose(s, amp, lift, lean=0):
        return merge(A_REST, P(
            thigh_l=[(X, -amp * s)], thigh_r=[(X, amp * s)],
            shin_l=[(X, 20 if s < 0 else 4)], shin_r=[(X, 20 if s > 0 else 4)],
            arm_l=[(X, amp * 0.8 * s)], arm_r=[(X, -amp * 0.8 * s)],
            forearm_l=[(X, -20)], forearm_r=[(X, -30)],
            chest=[(Z, 6 * s), (X, lean)], spine=[(X, lean * 0.5)], loc=(0, 0, lift)))
    key_action(arm, 'walk', [(0, walk_pose(1, 28, 0)), (6, walk_pose(0, 0, 0.03)), (12, walk_pose(-1, 28, 0)),
                             (18, walk_pose(0, 0, 0.03)), (24, walk_pose(1, 28, 0))], loop=True)
    # RUN (estilo ninja: tronco inclinado, braços para trás)
    def run_pose(s, lift):
        return P(thigh_l=[(X, -50 * s)], thigh_r=[(X, 50 * s)],
                 shin_l=[(X, 60 if s < 0 else 10)], shin_r=[(X, 60 if s > 0 else 10)],
                 arm_l=[(X, 70), (Y, -15)], arm_r=[(X, 70), (Y, 15)], forearm_l=[(X, -20)], forearm_r=[(X, -20)],
                 spine=[(X, -12)], chest=[(X, -10), (Z, 5 * s)], head=[(X, 12)], loc=(0, 0, lift))
    key_action(arm, 'run', [(0, run_pose(1, 0)), (4, run_pose(0.2, 0.06)), (8, run_pose(-1, 0)),
                            (12, run_pose(-0.2, 0.06)), (16, run_pose(1, 0))], loop=True)
    # ATAQUES (combo de 3)
    ready = merge(A_REST, P(arm_r=[(X, -40)], forearm_r=[(X, -40)], thigh_l=[(X, -15)], thigh_r=[(X, 15)], loc=(0, 0, -0.03)))
    a1_up = P(arm_r=[(X, -150), (Y, 10)], forearm_r=[(X, -20)], chest=[(Z, 25)], arm_l=[(Y, -20)],
              thigh_l=[(X, -20)], thigh_r=[(X, 15)], loc=(0, 0, -0.03))
    a1_down = P(arm_r=[(X, -40), (Z, -30)], forearm_r=[(X, -10)], chest=[(Z, -30), (X, -12)], spine=[(X, -8)],
                arm_l=[(X, 30), (Y, -30)], thigh_l=[(X, -35)], thigh_r=[(X, 25)], shin_r=[(X, 20)], loc=(0, -0.08, -0.08))
    key_action(arm, 'attack1', [(0, ready), (3, a1_up), (6, a1_down), (12, a1_down)])
    a2_a = P(arm_r=[(X, -85), (Y, 60)], forearm_r=[(X, -15)], chest=[(Z, -40)], thigh_l=[(X, -25)], thigh_r=[(X, 20)], loc=(0, 0, -0.05))
    a2_b = P(arm_r=[(X, -85), (Y, -50)], forearm_r=[(X, -5)], chest=[(Z, 45)], arm_l=[(Y, -40)],
             thigh_l=[(X, -30)], thigh_r=[(X, 25)], loc=(0, -0.1, -0.07))
    key_action(arm, 'attack2', [(0, a1_down), (3, a2_a), (7, a2_b), (12, a2_b)])
    a3_a = P(arm_r=[(X, -170)], arm_l=[(X, -170)], forearm_r=[(X, -10)], forearm_l=[(X, -10)], chest=[(X, 10)],
             thigh_l=[(X, -60)], shin_l=[(X, 70)], thigh_r=[(X, -20)], shin_r=[(X, 50)], loc=(0, 0, 0.35))
    a3_b = P(arm_r=[(X, -20)], arm_l=[(X, -20)], forearm_r=[(X, -5)], chest=[(X, -30)], spine=[(X, -15)], head=[(X, 15)],
             thigh_l=[(X, -50)], shin_l=[(X, 40)], thigh_r=[(X, 30)], shin_r=[(X, 50)], loc=(0, -0.15, -0.15))
    key_action(arm, 'attack3', [(0, a2_b), (5, a3_a), (9, a3_b), (18, a3_b)])
    # CAST (habilidade: mãos à frente)
    c_a = P(arm_l=[(X, -30), (Y, -10)], arm_r=[(X, -30), (Y, 10)], forearm_l=[(X, -90)], forearm_r=[(X, -90)],
            chest=[(X, 8)], loc=(0, 0, -0.06), thigh_l=[(X, -10)], thigh_r=[(X, 10)])
    c_b = P(arm_l=[(X, -95), (Y, 10)], arm_r=[(X, -95), (Y, -10)], forearm_l=[(X, -5)], forearm_r=[(X, -5)],
            chest=[(X, -10)], loc=(0, -0.05, -0.08), thigh_l=[(X, -30)], thigh_r=[(X, 25)], shin_r=[(X, 15)])
    key_action(arm, 'cast', [(0, c_a), (6, c_a), (10, c_b), (18, c_b)])
    # DODGE (rolamento curto)
    d_a = P(spine=[(X, 50)], chest=[(X, 40)], head=[(X, 30)], thigh_l=[(X, -90)], thigh_r=[(X, -80)],
            shin_l=[(X, 110)], shin_r=[(X, 110)], arm_l=[(X, -60)], arm_r=[(X, -60)], loc=(0, 0, -0.25))
    key_action(arm, 'dodge', [(0, P()), (3, d_a), (9, d_a), (12, P())])
    # HURT
    h_a = merge(A_REST, P(spine=[(X, 15)], chest=[(X, 15)], head=[(X, -20)], arm_l=[(Y, -40)], arm_r=[(Y, 40)], loc=(0, 0.06, -0.03)))
    key_action(arm, 'hurt', [(0, P()), (3, h_a), (10, P())])
    # BLOCK (defesa)
    b_a = P(arm_l=[(X, -70), (Y, 30)], arm_r=[(X, -80), (Y, -40)], forearm_l=[(X, -80)], forearm_r=[(X, -60)],
            chest=[(X, 10)], thigh_l=[(X, -20)], thigh_r=[(X, 20)], loc=(0, 0, -0.08))
    key_action(arm, 'block', [(0, P()), (4, b_a), (8, b_a)])
    # JUMP
    j_a = P(thigh_l=[(X, -70)], shin_l=[(X, 90)], thigh_r=[(X, -20)], shin_r=[(X, 60)],
            arm_l=[(X, 30), (Y, -40)], arm_r=[(X, 30), (Y, 40)], chest=[(X, -5)])
    key_action(arm, 'jump', [(0, j_a), (16, j_a)])
    # VICTORY
    v_a = P(arm_r=[(X, -170), (Y, 10)], forearm_r=[(X, -5)], arm_l=[(Y, -25)], forearm_l=[(X, -100), (Z, 60)],
            chest=[(X, -8)], head=[(X, -12)], thigh_l=[(X, -10)], thigh_r=[(Y, 8)], loc=(0, 0, 0))
    v_b = merge(v_a, P(loc=(0, 0, 0.12)))
    key_action(arm, 'victory', [(0, P()), (8, v_b), (14, v_a), (36, v_a)])
    # DEATH
    de_a = P(spine=[(X, 30)], chest=[(X, 20)], head=[(X, 20)], thigh_l=[(X, -40)], shin_l=[(X, 80)],
             thigh_r=[(X, -40)], shin_r=[(X, 80)], arm_l=[(Y, -50)], arm_r=[(Y, 50)], loc=(0, 0, -0.35))
    de_b = P(hips=[(X, 85)], spine=[(X, 5)], head=[(X, -10)], arm_l=[(Y, -70)], arm_r=[(Y, 70)],
             thigh_l=[(X, 5)], thigh_r=[(X, -5)], loc=(0, 0.3, -0.62))
    key_action(arm, 'death', [(0, P()), (8, de_a), (18, de_b), (30, de_b)])
    # TALK (NPC gesticulando)
    t_a = merge(A_REST, P(forearm_r=[(X, -70)], arm_r=[(X, -20)], head=[(Z, 8)]))
    t_b = merge(A_REST, P(forearm_r=[(X, -90), (Z, 20)], arm_r=[(X, -30)], head=[(Z, -6), (X, 4)]))
    key_action(arm, 'talk', [(0, t_a), (12, t_b), (24, t_a)], loop=True)
    # SPECIAL (chefe: golpe no chão)
    s_a = P(arm_r=[(X, -170)], arm_l=[(X, -170)], forearm_r=[(X, -20)], forearm_l=[(X, -20)], chest=[(X, 15)], head=[(X, -10)], loc=(0, 0, 0.1))
    s_b = P(arm_r=[(X, -10)], arm_l=[(X, -10)], chest=[(X, -40)], spine=[(X, -20)], head=[(X, 20)],
            thigh_l=[(X, -60)], shin_l=[(X, 60)], thigh_r=[(X, 40)], shin_r=[(X, 30)], loc=(0, -0.2, -0.25))
    key_action(arm, 'special', [(0, P()), (10, s_a), (16, s_b), (28, s_b)])


def export(name):
    path = os.path.abspath(os.path.join(OUT, name + '.glb'))
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_animations=True,
                              export_animation_mode='NLA_TRACKS', export_force_sampling=True,
                              export_def_bones=True, export_apply=False, export_yup=True,
                              export_materials='EXPORT', export_skins=True, export_morph=False)
    return path

# ----------------------------------------------------------------- elenco
BASE = dict(skin='#f3d3b8', white='#ffffff', eye='#1a1830', dark='#1c1a26', metal='#c8d2e4',
            blade='#e6f0ff', wood='#6b4a32', band='#2a2f55', glow='#7ef0ff', horn='#3a3030',
            pants='#1f2340', wrap='#d8d2c4', mask='#23202e', hood='#2b2238', scarf='#9b5cff')

def C(**kw):
    d = dict(BASE); d.update(kw); return d

CAST = {
    # protagonista: Kaito, cabelo prateado espetado, roupa índigo, cachecol violeta
    'kaito': dict(hair='spiky', headband=True, scarf=True, weapon='katana', style='light',
                  colors=C(hair='#e4ebf7', outfit='#26305c', outfit2='#3fa9ff', eye='#1b6fd6')),
    # mestre Hoshin: coque e barba grisalhos, manto verde-musgo, cajado
    'hoshin': dict(hair='bun', robe=True, weapon='staff', head=0.95, style='light',
                   colors=C(hair='#b9b9c4', outfit='#3b5a46', outfit2='#c9a55a', pants='#2a3a30', skin='#e8c6a6')),
    # comerciante Mirei
    'mirei': dict(hair='long', robe=True, weapon=None, style='light',
                  colors=C(hair='#6b3a2a', outfit='#a8553a', outfit2='#f1d48a', pants='#5a2c22')),
    # aldeões
    'aldeao': dict(hair='bun', weapon=None, style='light', colors=C(hair='#3a2a20', outfit='#5a6a8a', outfit2='#c9c0a8')),
    'aldea': dict(hair='long', robe=True, weapon=None, style='light', colors=C(hair='#1f1a2a', outfit='#7a4a78', outfit2='#e0c8a0')),
    # Ryo, o ninja desaparecido (aliado)
    'ryo': dict(hair='spiky', headband=True, weapon='daggers', style='light',
                colors=C(hair='#4a2f1f', outfit='#2f5a3e', outfit2='#d9b44a', eye='#2f6a2a')),
    # inimigos
    'ladrao': dict(hair='hood', mask=True, weapon='daggers', style='light', head=0.95,
                   colors=C(hood='#4a3a2a', outfit='#5a4632', outfit2='#2a2018', pants='#2e261c')),
    'guerreiro_cinza': dict(hair='helmet', mask=True, armor=True, weapon='katana', body=1.1, style='light',
                            colors=C(metal='#7c7f88', outfit='#3d3d44', outfit2='#b8401f', horn='#26262b', pants='#2b2b30')),
    'arqueiro': dict(hair='hood', mask=True, weapon='bow', style='light',
                     colors=C(hood='#2c1f3f', outfit='#3a2a50', outfit2='#8a5cff', pants='#1e1830')),
    'renegado': dict(hair='spiky', headband=True, mask=True, scarf=True, weapon='katana', style='light',
                     colors=C(hair='#14121c', outfit='#17151f', outfit2='#c2183a', scarf='#c2183a', eye='#d61b3a')),
    'guardiao': dict(hair='helmet', armor=True, weapon='spear', body=1.2, scale=1.15, style='heavy',
                     colors=C(metal='#b39b5a', outfit='#43404a', outfit2='#e0b04a', horn='#5a4a20', pants='#2f2c33')),
    # chefe: Varkun, o Carrasco Cinzento
    'varkun': dict(hair='helmet', mask=True, armor=True, weapon='axe', body=1.35, scale=1.9, head=0.85, style='heavy',
                   colors=C(metal='#5d6068', outfit='#2c2b30', outfit2='#ff6a2a', horn='#e8e2d4', pants='#1f1e22',
                            blade='#9aa3b5', skin='#9a8a80', eye='#ff6a2a')),
    # --- Capítulo 2: Terras de Brasa ---
    # Isuzu, arqueira sobrevivente do Clã Hayari (aliada)
    'isuzu': dict(hair='long', headband=True, scarf=True, weapon='bow', style='light',
                  colors=C(hair='#d8562e', outfit='#3a2a2a', outfit2='#f0a040', scarf='#f0a040', eye='#e0702a', band='#5a2a20')),
    # Xamã da Cinza: manto, cajado, conjura círculos de fogo e cura aliados
    'xama_cinza': dict(hair='hood', mask=True, robe=True, weapon='staff', style='light',
                       colors=C(hood='#3a1a14', outfit='#4a2018', outfit2='#ff7a2a', pants='#2a120e', eye='#ffb04a', wood='#3a2418')),
    # Sentinela de Brasa: armadura pesada vermelha e lança
    'sentinela_brasa': dict(hair='helmet', mask=True, armor=True, weapon='spear', body=1.2, scale=1.1, style='heavy',
                            colors=C(metal='#8a3a2a', outfit='#2a1a1a', outfit2='#ff5a1a', horn='#1a1212', pants='#1f1414')),
    # chefe do capítulo 2: Ignara, a Viúva das Brasas
    'ignara': dict(hair='long', mask=True, robe=True, weapon='staff', head=0.95, scale=1.65, style='light',
                   colors=C(hair='#f4f0e8', outfit='#1e1218', outfit2='#ff6a2a', pants='#140c10', eye='#ffcf4a',
                            wood='#2a1a1a', skin='#e8cbb8', mask='#2a1218')),
    # --- Capítulo 3: Picos de Shirayuki ---
    # Espectro de Gelo: ninja pálido, máscara e lâminas de gelo
    'espectro_gelo': dict(hair='spiky', mask=True, scarf=True, weapon='daggers', style='light',
                          colors=C(hair='#cfe6ff', outfit='#2a3a5a', outfit2='#8fd8ff', scarf='#8fd8ff', eye='#bff0ff', skin='#d8e6f4')),
    # Golem de Gelo: enorme, blindado, golpes lentos
    'golem_gelo': dict(hair='helmet', mask=True, armor=True, weapon='axe', body=1.4, scale=1.35, head=0.85, style='heavy',
                       colors=C(metal='#9cc8e8', outfit='#3a5a78', outfit2='#d8f4ff', horn='#e8f8ff', pants='#2a4058', blade='#e8f8ff', eye='#7ee8ff')),
    # Sombra de Cinza: soldado de elite de Sairen
    'sombra_cinza': dict(hair='hood', mask=True, weapon='katana', style='light',
                         colors=C(hood='#181420', outfit='#221c2e', outfit2='#9a7aff', pants='#14101c', eye='#b9a3ff')),
    # Monge Sen, guardião do mosteiro
    'monge': dict(hair='bun', robe=True, weapon='staff', head=0.95, style='light',
                  colors=C(hair='#2a2a30', outfit='#d8c8a8', outfit2='#8a3a2a', pants='#5a4a3a', skin='#e8c6a6')),
    # figura misteriosa do final do capítulo
    'sairen': dict(hair='hood', mask=True, robe=True, weapon=None, style='light',
                   colors=C(hood='#1a1526', outfit='#221b33', outfit2='#b9a3ff', pants='#15111f', eye='#b9a3ff')),
}

if __name__ == '__main__':
    only = sys.argv[1:]
    for name, spec in CAST.items():
        if only and name not in only:
            continue
        arm, ob = make_object(name, spec)
        make_anims(arm, spec.get('style'))
        p = export(name)
        print('OK', name, os.path.getsize(p), 'bytes')

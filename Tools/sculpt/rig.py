"""Esqueleto comum às cinco classes. Alturas em pixels a partir do chão."""


def rig(neck, torso, cloth, cloth_at, weapon, offhand=None, waist=238, chin=112, head_z=-6, shoulder=(86, 108), upper=84, fore=82,
        hip=(50, 205), thigh=98, head=(), hand_l=(), hand_r=(), weapon_side='r'):
    sx, sy = shoulder; hx, hy = hip
    n = {
        'root': (None, (0, 0, 0), []),
        'body': ('root', (0, waist, 0), torso),
        'head': ('body', (0, chin, head_z), [('head',), ('eyes',), *head]),
        'neck': ('body', (0, chin, 0), neck),
        'cloth': ('body', cloth_at, cloth),
        'arm_l': ('body', (-sx, sy, 0), [('uparm', None, None, True)]),
        'elbow_l': ('arm_l', (0, -upper, 0), [('forearm', None, None, True), *hand_l]),
        'arm_r': ('body', (sx, sy, 0), [('uparm',)]),
        'elbow_r': ('arm_r', (0, -upper, 0), [('forearm',), *hand_r]),
        'weapon': ('elbow_' + weapon_side, (0, -fore, 0), weapon),
        'leg_l': ('root', (-hx, hy, 0), [('thigh', None, None, True)]),
        'knee_l': ('leg_l', (0, -thigh, 0), [('boot', None, None, True)]),
        'leg_r': ('root', (hx, hy, 0), [('thigh',)]),
        'knee_r': ('leg_r', (0, -thigh, 0), [('boot',)]),
    }
    if offhand: n['offhand'] = ('elbow_l', (0, -fore, 0), offhand)
    return n

"""Author the two showcase meshes in Blender; run with blender -b -t 4 -P this_file.

Dimensions are in millimetres in the authoring code, converted to showcase units at
export. The top, side and angled manufacturer photographs guide separate profiles.
These are authored reconstructions, not scans or manufacturer CAD. Button geometry
uses printed numbers; the browser derives all actions from the native export.

Each mouse is one continuous outer surface, addressed by girth (0 at the crown, 75 at
the base, negative on the left) and length. Panels are cut from that surface, so both
sides of every seam share one contour, and openings are real holes. — Claude Opus 5.6
"""
import argparse
from functools import lru_cache
import json
import math
from pathlib import Path
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector
from mathutils.geometry import delaunay_2d_cdt
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'docs/models'
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
parser = argparse.ArgumentParser()
parser.add_argument('--renders')
parser.add_argument('--mouse', choices=['razer', 'corsair', 'both'], default='both')
args = parser.parse_args(ARGS)

GIRTH, WALL = 47, 28  # Girth from the crown to the widest line, then from there down to the base. — Claude Opus 5.6
FOOT = GIRTH + WALL
BASE = 2.3
TAIL = 15 + 45*math.pi/2  # Length runs around the tail as an angle; even steps in z left visible facets there. — Claude Opus 5.6
CROWN = 2.6

# Stroked legends follow the keys' own type: Corsair's is square and heavy, Razer's is light and round. Each entry is an advance width and its paths. — Claude Opus 5.6
GLYPHS = {
    '0': (.62, [([(0,0),(.62,0),(.62,1),(0,1)], True)]),
    '1': (.32, [([(0,.76),(.32,1),(.32,0)], False)]),
    '2': (.62, [([(0,1),(.62,1),(.62,.5),(0,.5),(0,0),(.62,0)], False)]),
    '3': (.62, [([(0,1),(.62,1),(.62,0),(0,0)], False), ([(.16,.5),(.62,.5)], False)]),
    '4': (.64, [([(.08,1),(0,.3),(.64,.3)], False), ([(.47,.62),(.47,0)], False)]),
    '5': (.62, [([(.62,1),(0,1),(0,.54),(.62,.54),(.62,0),(0,0)], False)]),
    '6': (.62, [([(.6,1),(0,1),(0,0),(.62,0),(.62,.55),(0,.55)], False)]),
    '7': (.62, [([(0,1),(.62,1),(.62,.74),(.24,0)], False)]),
    '8': (.62, [([(0,0),(.62,0),(.62,1),(0,1)], True), ([(0,.52),(.62,.52)], False)]),
    '9': (.62, [([(.02,0),(.62,0),(.62,1),(0,1),(0,.45),(.62,.45)], False)]),
    '/': (.34, [([(0,-.05),(.34,1.05)], False)]),
    'S': (.62, [([(.62,1),(0,1),(0,.5),(.62,.5),(.62,0),(0,0)], False)]),
    'C': (.62, [([(.62,1),(0,1),(0,0),(.62,0)], False)]),
    'I': (.02, [([(.01,0),(.01,1)], False)]),
    'M': (.76, [([(0,0),(0,1),(.38,.35),(.76,1),(.76,0)], False)]),
    'T': (.66, [([(0,1),(.66,1)], False), ([(.33,1),(.33,0)], False)]),
    'A': (.66, [([(0,0),(.33,1),(.66,0)], False), ([(.12,.32),(.54,.32)], False)]),
    'R': (.62, [([(0,0),(0,1),(.62,1),(.62,.46),(0,.46)], False), ([(.3,.46),(.64,0)], False)]),
}
NAGA_GLYPHS = {
    '1': (.28, [([(0,.8),(.28,1),(.28,0)], False)]),
    '2': (.62, [([(0,1),(.6,1),(.6,.56),(0,0),(.62,0)], False)]),
    '4': (.64, [([(.42,1),(0,.3),(.64,.3)], False), ([(.46,.56),(.46,0)], False)]),
    '7': (.6, [([(0,1),(.6,1),(.2,0)], False)]),
}


def point(x, height, length):
    """Convert authored x/up/front-back coordinates into Blender's Z-up space."""
    return (x / 20, -length / 20, (height - 20) / 20)


def steps(start, stop, count):
    return [start+(stop-start)*i/count for i in range(count+1)]


def ease(t):
    t = min(1, max(0, t))
    return t*t*(3-2*t)


def material(name, color, roughness=.55, metal=0, emission=0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color, 1)
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['Metallic'].default_value = metal
    if emission:
        bsdf.inputs['Emission Color'].default_value = (*color, 1)
        bsdf.inputs['Emission Strength'].default_value = emission
    return mat


def mesh(name, vertices, faces, mat, bevel=0, angle=30, smooth=True, weighted=False, weld=0, recalc=True, local=False):
    """Build authored millimetre geometry; local parts stay relative to the key or control that carries them."""
    data = bpy.data.meshes.new(name)
    place = (lambda x, h, z: (x/20, -z/20, h/20)) if local else point
    data.from_pydata([place(*p) for p in vertices], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    bm = bmesh.new()
    bm.from_mesh(data)
    if weld:
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=weld)
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(data)
    bm.free()
    for face in data.polygons:
        face.use_smooth = smooth
    if bevel:
        modifier = obj.modifiers.new('Manufactured edge radius', 'BEVEL')
        modifier.width = bevel / 20
        modifier.segments = 3
        modifier.limit_method = 'ANGLE'
        modifier.angle_limit = math.radians(angle)
    if weighted:  # Smooth normals made flat key faces look inflated; weight the large faces after the bevel.
        normal = obj.modifiers.new('Flat faces with rounded edges', 'WEIGHTED_NORMAL')
        normal.keep_sharp = True
    return obj


def cube(name, position, size, mat, bevel=.5):
    x, h, z = position
    w, d, l = size
    vertices = [(x+a*w/2, h+b*d/2, z+c*l/2) for a,b,c in
                [(-1,-1,-1), (1,-1,-1), (1,1,-1), (-1,1,-1),
                 (-1,-1,1), (1,-1,1), (1,1,1), (-1,1,1)]]
    obj = mesh(name, vertices, [(0,3,2,1),(4,5,6,7),(0,1,5,4),(3,7,6,2),(0,4,7,3),(1,2,6,5)], mat, bevel, weighted=bool(bevel))
    origin = Vector(point(*position))
    for vertex in obj.data.vertices:
        vertex.co -= origin
    obj.location = origin
    return obj


def slab(name, outline, centre, thickness, mat, bevel, pitch=0):
    """Cut a flat control from its plan outline. Its origin stays at its centre for the runtime's press and callout. — Claude Opus 5.6"""
    n = len(outline)
    vertices = [(x, h, z) for h in (-thickness/2, thickness/2) for x,z in outline]
    faces = [tuple(range(n)), tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    obj = mesh(name, vertices, faces, mat, bevel, weighted=True, local=True)
    obj.location = point(*centre)
    obj.rotation_euler[0] = pitch
    return obj


def interp(rows, z):
    """Interpolate measured stations without Catmull-Rom overshoot at the heel."""
    if z <= rows[0][0]:
        return rows[0][1:]
    if z >= rows[-1][0]:
        return rows[-1][1:]
    i = next(i for i in range(len(rows)-1) if rows[i][0] <= z <= rows[i+1][0])
    dz = rows[i+1][0]-rows[i][0]
    t = (z-rows[i][0])/dz
    result = []
    for k in range(1, len(rows[0])):
        slope = (rows[i+1][k]-rows[i][k])/dz
        before = (rows[i][k]-rows[max(0,i-1)][k])/(rows[i][0]-rows[max(0,i-1)][0]) if i else slope
        after = (rows[min(len(rows)-1,i+2)][k]-rows[i+1][k])/(rows[min(len(rows)-1,i+2)][0]-rows[i+1][0]) if i+2 < len(rows) else slope
        m0 = 0 if before*slope <= 0 else 2*before*slope/(before+slope)
        m1 = 0 if after*slope <= 0 else 2*after*slope/(after+slope)
        result.append((2*t**3-3*t*t+1)*rows[i][k] + (t**3-2*t*t+t)*dz*m0 + (-2*t**3+3*t*t)*rows[i+1][k] + (t**3-t*t)*dz*m1)
    return result


def rounded(points, radius, closed=True, arc=5):
    """Round every authored corner with a short arc. Equal corner counts stay matched for lofting. — Claude Opus 5.6"""
    result = []
    n = len(points)
    for i,b in enumerate(points):
        if not closed and i in (0,n-1):
            result.append(tuple(b))
            continue
        arms = []
        for other in (points[i-1], points[(i+1)%n]):
            length = math.dist(b, other)
            cut = min(radius, length*.45)/length
            arms.append([b[k]+(other[k]-b[k])*cut for k in (0,1)])
        for j in range(arc+1):
            t = j/arc
            result.append(tuple((1-t)**2*arms[0][k]+2*t*(1-t)*b[k]+t*t*arms[1][k] for k in (0,1)))
    return result


def dense(points, step, closed=True):
    """Resample an outline without dropping its authored corners. — Claude Opus 5.6"""
    result = []
    for i in range(len(points) if closed else len(points)-1):
        a, b = points[i], points[(i+1)%len(points)]
        length = math.dist(a, b)
        if length < .02:
            continue
        n = max(1, math.ceil(length/step))
        result += [(a[0]+(b[0]-a[0])*j/n, a[1]+(b[1]-a[1])*j/n) for j in range(n)]
    if not closed:
        result.append(tuple(points[-1]))
    return result


def flow(points, count=7):
    """Pass one moulded curve through a few measured points. — Claude Opus 5.6"""
    result = []
    for i in range(len(points)-1):
        a, b, c, d = points[max(0,i-1)], points[i], points[i+1], points[min(len(points)-1,i+2)]
        for j in range(count):
            t = j/count
            result.append(tuple(.5*(2*b[k]+(c[k]-a[k])*t+(2*a[k]-5*b[k]+4*c[k]-d[k])*t*t+(3*b[k]-a[k]-3*c[k]+d[k])*t**3) for k in (0,1)))
    result.append(tuple(points[-1]))
    return result


def offset(path, distance):
    """Shift an open line to the left of its direction of travel. — Claude Opus 5.6"""
    result = []
    for i,p in enumerate(path):
        a, b = path[max(0,i-1)], path[min(len(path)-1,i+1)]
        length = math.dist(a, b) or 1
        result.append((p[0]-(b[1]-a[1])/length*distance, p[1]+(b[0]-a[0])/length*distance))
    return result


def spin(loop):
    return 1 if sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(loop, loop[1:]+loop[:1])) > 0 else -1


def inset(loop, distance):
    """Shrink a closed outline, keeping one point for each original point. — Claude Opus 5.6"""
    n = len(loop)
    turn = spin(loop)
    result = []
    for i,p in enumerate(loop):
        a, b = loop[i-1], loop[(i+1)%n]
        length = math.dist(a, b) or 1
        result.append((p[0]-(b[1]-a[1])/length*distance*turn, p[1]+(b[0]-a[0])/length*distance*turn))
    return result


def batches(points):
    p = np.asarray(points, float).reshape(-1,2)
    return [p[i:i+2000] for i in range(0,len(p),2000)] or [p]


def inside(points, loops):
    """Test many flattened points at once. Later loops cut holes in the first. — Claude Opus 5.6"""
    result = []
    for p in batches(points):
        crossings = np.zeros(len(p), int)
        for loop in loops:
            a = np.asarray(loop, float)
            b = np.roll(a, -1, 0)
            rise = b[:,1]-a[:,1]
            spans = (a[:,1] > p[:,None,1]) != (b[:,1] > p[:,None,1])
            at = a[:,0]+(p[:,None,1]-a[:,1])*(b[:,0]-a[:,0])/np.where(rise == 0, 1, rise)
            crossings += (spans & (p[:,None,0] < at)).sum(1)
        result.append(crossings%2 == 1)
    return np.concatenate(result)


def clearance(points, loops, closed=True):
    """Measure each flattened point's distance to the nearest outline. — Claude Opus 5.6"""
    result = []
    for p in batches(points):
        nearest = np.full(len(p), 1e9)
        for loop in loops:
            a = np.asarray(loop, float)
            b = np.roll(a, -1, 0)
            if not closed:
                a, b = a[:-1], b[:-1]
            run = b-a
            t = np.clip(((p[:,None]-a)*run).sum(2)/np.maximum((run*run).sum(1), 1e-12), 0, 1)
            nearest = np.minimum(nearest, np.linalg.norm(p[:,None]-a-t[...,None]*run, axis=2).min(1))
        result.append(nearest)
    return np.concatenate(result)


def panel(name, skin, outline, mat, holes=(), spacing=1.1, lip=.3, depth=1.8, bare=lambda c,q: False, lift=0):
    """Cut one moulded panel from the shell, then roll every free edge down into its seam.

    The old panels were thick sheets with black tubes laid on top. Real rolled edges catch
    the light on both sides of a gap, which is what makes a parting line look moulded. `bare`
    marks an edge that joins its neighbour without a seam. — Claude Opus 5.6
    """
    surface, normal = skin
    loops = [dense(loop, spacing) for loop in (outline, *holes)]
    low = [min(p[k] for p in loops[0]) for k in (0,1)]
    high = [max(p[k] for p in loops[0]) for k in (0,1)]
    row = spacing*.866
    grid = [(low[0]+spacing*(i+.5*(j%2)), low[1]+row*j) for j in range(int((high[1]-low[1])/row)+2) for i in range(int((high[0]-low[0])/spacing)+2)]
    wanted = inside(grid, loops) & (clearance(grid, loops) > spacing*.6)
    flat = sum(loops, [])+[p for p,keep in zip(grid, wanted) if keep]
    edges, start = [], 0
    for loop in loops:
        edges += [(start+i, start+(i+1)%len(loop)) for i in range(len(loop))]
        start += len(loop)
    cut = delaunay_2d_cdt([Vector(p) for p in flat], edges, [], 0, 1e-6)
    coords, triangles = [tuple(p) for p in cut[0]], [tuple(face) for face in cut[2]]
    kept = inside([[sum(coords[i][k] for i in tri)/3 for k in (0,1)] for tri in triangles], loops)

    def lifted(c, q):
        p = surface(c, q)
        if not lift:
            return p
        n = normal(c, q)
        return tuple(p[k]+n[k]*lift for k in range(3))

    vertices = [lifted(*p) for p in coords]
    faces = []
    for tri,keep in zip(triangles, kept):
        if keep:  # Girth by length is a left-handed chart, so outward faces run clockwise in it. — Claude Opus 5.6
            faces.append(tri[::-1] if spin([coords[i] for i in tri]) > 0 else tri)
    for index,loop in enumerate(loops if lip else []):
        n = len(loop)
        turn = spin(loop)*(-1 if index else 1)
        start = len(vertices)
        for i,(c,q) in enumerate(loop):
            p = Vector(lifted(c, q))
            if bare(c, q):
                vertices += [tuple(p)]*5
                continue
            before, after = loop[i-1], loop[(i+1)%n]
            run = math.dist(before, after) or 1
            up = Vector(normal(c, q))
            travel = (Vector(surface(*after))-Vector(surface(*before))).normalized()
            away = Vector(surface(c+(after[1]-before[1])/run*turn*.05, q-(after[0]-before[0])/run*turn*.05))-Vector(surface(c, q))
            for axis in (travel, up):
                away -= axis*away.dot(axis)
            away.normalize()
            vertices.append(tuple(p))
            vertices += [tuple(p+away*(lip*math.sin(a))-up*(lip*(1-math.cos(a)))) for a in (.6,1.1,math.pi/2)]
            vertices.append(tuple(p+away*lip-up*(depth(c, q) if callable(depth) else depth)))
        for i in range(n):
            j = (i+1)%n
            if bare(*loop[i]) and bare(*loop[j]):
                continue
            for k in range(4):
                quad = (start+i*5+k, start+j*5+k, start+j*5+k+1, start+i*5+k+1)
                faces.append(quad if turn > 0 else quad[::-1])
    return mesh(name, vertices, faces, mat, weld=1e-4, recalc=False)


def patch(name, sample, mat, nu=32, nv=72):
    vertices = [sample(i/nu, j/nv) for j in range(nv+1) for i in range(nu+1)]
    faces = []
    for j in range(nv):
        for i in range(nu):
            k = j*(nu+1)+i
            faces.append((k,k+1,k+nu+2,k+nu+1))
    return mesh(name, vertices, faces, mat)


def loft(name, rings, mat, cap=False, **options):
    n = len(rings[0])
    faces = [(k*n+i, k*n+(i+1)%n, (k+1)*n+(i+1)%n, (k+1)*n+i) for k in range(len(rings)-1) for i in range(n)]
    if cap:
        faces.append(tuple(range((len(rings)-1)*n, len(rings)*n)))
    return mesh(name, sum(rings, []), faces, mat, **options)


def lathe(name, centre, stations, mat, segments=96):
    """Turn (sideways offset, radius) stations around the wheel's axle. — Claude Opus 5.6"""
    x, h, z = centre
    return loft(name, [[(x+a, h+math.sin(i*math.tau/segments)*r, z+math.cos(i*math.tau/segments)*r) for i in range(segments)] for a,r in stations], mat)


def pip(p, across, along, out, size, height, sides=3, taper=.4, turn=0):
    """One small raised facet, sunk slightly into the surface that carries it. — Claude Opus 5.6"""
    angles = [turn+i*math.tau/sides for i in range(sides)]
    points = [tuple(p[k]+(across[k]*math.cos(a)+along[k]*math.sin(a))*size*scale+out[k]*rise for k in range(3)) for scale,rise in ((1,-.15),(taper,height)) for a in angles]
    return points, [tuple(range(sides,2*sides))]+[(i,(i+1)%sides,(i+1)%sides+sides,i+sides) for i in range(sides)]


def facets(name, pieces, mat, local=False):
    """Join many small moulded pips into one flat-shaded mesh; tubes made the same textures heavy and soft. — Claude Opus 5.6"""
    vertices, faces = [], []
    for points,shape in pieces:
        start = len(vertices)
        vertices += points
        faces += [tuple(start+i for i in face) for face in shape]
    return mesh(name, vertices, faces, mat, smooth=False, local=local)


def tube(name, points, radius, mat, cyclic=False):
    curve = bpy.data.curves.new(name, 'CURVE')
    curve.dimensions = '3D'
    curve.resolution_u = 12
    curve.bevel_depth = radius/20
    curve.bevel_resolution = 2
    spline = curve.splines.new('POLY')
    spline.points.add(len(points)-1)
    for p, co in zip(spline.points, points):
        p.co = (*point(*co), 1)
    spline.use_cyclic_u = cyclic
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def cylinder(name, center, radius, width, mat, axis='x', segments=64):
    bpy.ops.mesh.primitive_cylinder_add(vertices=segments, radius=radius/20, depth=width/20, location=point(*center))
    obj = bpy.context.object
    obj.name = name
    if axis == 'x':
        obj.rotation_euler[1] = math.pi/2
    elif axis == 'length':
        obj.rotation_euler[0] = math.pi/2
    obj.data.materials.append(mat)
    for face in obj.data.polygons:
        face.use_smooth = True
    bevel = obj.modifiers.new('Soft moulding edge', 'BEVEL')
    bevel.width = .2/20
    bevel.segments = 2
    return obj


def legend(name, value, hand, height, weight, place, mat, tracking=.26, local=False):
    """Draw printed type as strokes, so its shape does not depend on Blender's bundled font. Also return the strokes. — Claude Opus 5.6"""
    table = {**GLYPHS, **NAGA_GLYPHS} if hand == 'razer' else GLYPHS
    radius, arc = (.22,5) if hand == 'razer' else (.07,2)
    parts, cursor = [], 0
    for character in value:
        width, paths = table[character]
        parts += [([(x+cursor,y) for x,y in path], closed) for path,closed in paths]
        cursor += width+tracking
    middle = (cursor-tracking)/2
    vertices, faces, strokes = [], [], []
    for path,closed in parts:
        path = [((x-middle)*height, (y-.5)*height) for x,y in rounded(path, radius, closed, arc)]
        strokes.append(path+path[:1] if closed else path)
        n, start = len(path), len(vertices)
        for i,p in enumerate(path):
            normals = []
            for a,b in ((path[i-1] if closed or i else None, p), (p, path[(i+1)%n] if closed or i < n-1 else None)):
                if a and b:
                    length = math.dist(a, b) or 1
                    normals.append((-(b[1]-a[1])/length, (b[0]-a[0])/length))
            mitre = [sum(v[k] for v in normals) for k in (0,1)]
            size = math.hypot(*mitre) or 1
            mitre = [v/size for v in mitre]
            reach = weight*height/2/max(.6, mitre[0]*normals[0][0]+mitre[1]*normals[0][1])
            vertices += [place(p[0]+mitre[0]*reach*s, p[1]+mitre[1]*reach*s) for s in (1,-1)]
        faces += [(start+2*i, start+2*((i+1)%n), start+2*((i+1)%n)+1, start+2*i+1) for i in range(n if closed else n-1)]
    return mesh(name, vertices, faces, mat, local=local), strokes


def keycap(name, mat, side, size, back, face, trim, top, radius, dish=0, skew=0, brow=0):
    """A moulded cap: drafted sides, one broad bevel that is deeper along the top, and a shallow thumb dish. — Claude Opus 5.6"""
    w, h = size[0]/2, size[1]/2

    def ring(out, cut, crest, r):
        z1, y0, y1 = w-cut, cut-h, h-cut-crest
        r = min(r, z1*.9, (y1-y0)*.45)
        points = []
        for k,(cz,cy) in enumerate([(z1-r,y1-r),(r-z1,y1-r),(r-z1,y0+r),(z1-r,y0+r)]):
            for j in range(5):
                a = (k+j/4)*math.pi/2
                z, y = cz+r*math.cos(a), cy+r*math.sin(a)
                points.append((side*out, y-skew*z-brow*(w-z)*max(0,y)/h, z))
        return points

    rings = [ring(back,0,0,radius), ring(face-1.2,.06,0,radius), ring(face-.14,trim-.22,top*.9,radius*.75),
             ring(face,trim,top,radius*.65), ring(face-dish*.7,trim+.9,top,radius*.5), ring(face-dish,trim+1.7,top,radius*.4)]
    return loft(name, rings, mat, cap=True, weighted=True, local=True)


def seat(location, outward, upward, side):
    """Square a key to its own patch of thumb wall. Local X stays the axis the runtime presses along. — Claude Opus 5.6"""
    flat = lambda v: Vector((v[0], -v[2], v[1]))
    x = (flat(outward)*side).normalized()
    z = flat(upward)
    z = (z-x*z.dot(x)).normalized()
    frame = Matrix((x, z.cross(x), z)).transposed().to_4x4()
    frame.translation = Vector(point(*location))
    return frame


def make_mouse(brand):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    razer = brand == 'razer'
    side = 1 if razer else -1
    shell = material('Graphite moulded ABS', (.021,.024,.028), .68)
    click = material('Satin click plates', (.025,.028,.032), .64)
    rubber = material('Fine rubber grip', (.012,.014,.016), .86)
    black = material('Panel seams and chassis', (.004,.005,.006), .65)
    gloss = material('Gloss black trim', (.006,.007,.008), .3)
    key_mat = material('Keycaps', (.018,.020,.023), .78)
    textured = material('Textured keycaps', (.018,.020,.023), .78)
    for mat in [key_mat, textured]:  # The SE alternates texture, not silver and black keys; its coated keys need a muted dielectric reflection.
        mat.node_tree.nodes.get('Principled BSDF').inputs['Specular IOR Level'].default_value = .12
    yellow = material('Scimitar yellow insert', (.82,.75,.018), .45)  # The SE is a lemon yellow; the earlier value leaned towards orange. — Claude Opus 5.6
    green = material('Naga green lighting', (.012,.65,.001), .4, emission=.5)
    white = material('White markings', (.82,.85,.85), .48, emission=.12)
    # Every station is z, left width, right width, centre height, left shoulder height, right shoulder height. Widths near the tail are before it closes.
    # The Naga's side photograph shows its lip and tail about 5 mm higher than the first model, which made it look like a wedge. — Claude Opus 5.6
    rows = ([[-60,29,24,20.5,16.5,16],[-48,28,25.5,26,21,19.5],[-34,26.5,27,31.8,25.5,23.5],[-20,26.5,28.2,36.8,29,27],[-5,27.5,28.8,40.8,32,29.3],[10,29.5,28.6,42.9,33,30],[22,31.5,28,42.4,31.5,28.8],[34,33,27.6,39,27.5,25.5],[46,34,27.3,32.5,22.5,21],[56,34,27,25,18,17],[60,34,27,21.5,15.5,15.5]] if razer else
            [[-60,26,26.5,19.5,17.5,16.5],[-45,28.5,29.5,26.8,24.6,22.5],[-28,31,32,34,32,28.5],[-10,33.4,34.5,39.3,36.6,32.5],[8,34.6,36,42,37.6,34],[23,35,36.4,41,35,32.5],[37,35,36.4,36.2,29,27.5],[48,35,36.4,29.5,22.5,22],[57,35,36.4,22.5,16.5,16.5],[60,35,36.4,20,14,14]])
    rest = [[-60,0],[-29,0],[-24,3.5],[-16,11.5],[-8,13],[2,12.3],[15,7.5],[30,2.5],[45,0],[60,0]]  # The Naga's ring-finger ledge starts with a sharp scoop and fades into the palm. — Claude Opus 5.6
    # Where the top panel ends, as a share of the half width. The Naga's seam climbs over its thumb grid, then drops back to the tail. — Claude Opus 5.6
    parting_rows = ({-1:[[-60,.93],[-30,.9],[0,.88],[25,.9],[45,.93],[60,.95]],
                     1:[[-60,.92],[-45,.91],[-26,.85],[-17,.775],[-8,.735],[2,.71],[11,.72],[20,.775],[28,.865],[40,.925],[60,.95]]} if razer else
                    {-1:[[-60,.972],[60,.972]], 1:[[-60,.972],[60,.972]]})

    @lru_cache(maxsize=None)
    def station(q):
        angle = min(max(0,(q-15)/45), math.pi/2)
        z = q if q <= 15 else 15+45*math.sin(angle)
        left, right, height, left_shoulder, right_shoulder = interp(rows, z)
        closing = max(0, math.cos(angle))
        plan = closing**.86
        return z, left*plan, right*plan, height-6*(1-closing)**3, left_shoulder, right_shoulder, math.sin(angle)**2, plan

    def flare(sign, t, z):
        """Extra width below the widest line: a thumb waist, a finger ledge, or a filled grip."""
        if razer and sign < 0:
            return interp(rest, z)[0]*(ease(t/.72)-.24*max(0,(t-.72)/.28)**2)
        if razer:
            return -2.2*ease(t)
        return -t*t if sign < 0 else 1.6*math.sin(math.pi*min(t,1))**2-1.6*t*t

    def surface(c, q):
        # A superellipse meets the wall vertically. The earlier crown stopped at a 60 degree crease along both shoulders. — Claude Opus 5.6
        z, left, right, height, left_shoulder, right_shoulder, tail, plan = station(q)
        sign = 1 if c >= 0 else -1
        width, shoulder = (right, right_shoulder) if sign > 0 else (left, left_shoulder)
        girth = abs(c)
        if girth <= GIRTH:
            u = math.sin(girth/GIRTH*math.pi/2)
            return sign*width*u, shoulder+(height-shoulder)*math.sqrt(max(0,1-u**CROWN)), z
        t = (girth-GIRTH)/WALL
        tuck = tail*t**1.8  # The heel curves under towards the base instead of ending in a wall. — Claude Opus 5.6
        return sign*(width+flare(sign,t,z)*plan)*(1-.1*tuck), shoulder-(shoulder-BASE)*t, z-(z-15)*.16*tuck

    def normal(c, q):
        q = min(q, TAIL-.04)
        a, b, d, e = surface(c+.04,q), surface(c-.04,q), surface(c,q+.04), surface(c,q-.04)
        return tuple(Vector([d[k]-e[k] for k in range(3)]).cross(Vector([a[k]-b[k] for k in range(3)])).normalized())

    skin = (surface, normal)

    def along(z):
        return z if z <= 15 else 15+45*math.asin(min(1,(z-15)/45))

    def over(x, z):
        """Shell coordinates of a point seen from above."""
        q = along(z)
        _, left, right, *_ = station(q)
        u = min(1, abs(x)/max(.001, right if x > 0 else left))
        return math.copysign(GIRTH*2/math.pi*math.asin(u), x), q

    def beside(sign, h, z):
        """Shell coordinates of a point seen from one side."""
        q = along(z)
        _, _, _, height, left_shoulder, right_shoulder, *_ = station(q)
        shoulder = right_shoulder if sign > 0 else left_shoulder
        if h > shoulder:
            v = min(1, (h-shoulder)/(height-shoulder))
            return sign*GIRTH*2/math.pi*math.asin((1-v*v)**(1/CROWN)), q
        return sign*(GIRTH+WALL*(shoulder-h)/(shoulder-BASE)), q

    def top(x, z):
        return surface(*over(x, z))[1]

    def pitch(z):
        return -math.atan((top(0,z+.1)-top(0,z-.1))/.2)

    def seam(sign, z):
        return sign*GIRTH*2/math.pi*math.asin(interp(parting_rows[sign], z)[0]), along(z)

    def widen(c, q, mm):
        """Move away from the crown by a real distance; girth is compressed around the shoulder."""
        scale = .1/max(.04, math.dist(surface(c-.05,q), surface(c+.05,q)))
        return c+math.copysign(1, c)*mm*scale, q

    def frame(c, q, lift=0):
        p, n = surface(c, q), Vector(normal(c, q))
        a, b = surface(c, q+.1), surface(c, q-.1)
        run = Vector([a[k]-b[k] for k in range(3)]).normalized()
        return tuple(p[k]+n[k]*lift for k in range(3)), run, n.cross(run), n

    def backing(name, line):
        """Keep light out of a seam without filling it flush."""
        vertices = []
        for pair in zip(offset(line,-2.2), offset(line,2.2)):
            for c,q in pair:
                p, n = surface(c, q), normal(c, q)
                vertices.append(tuple(p[k]-n[k]*1.2 for k in range(3)))
        mesh(name, vertices, [(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(line)-1)], black)

    half = 5.2 if razer else 6.2  # Half the slot between the click plates. — Claude Opus 5.6
    lean = 10.5 if razer else 7  # How far the side panels' front edges rake back towards the base. — Claude Opus 5.6
    gap = .47  # Half a parting line plus its rolled lip. — Claude Opus 5.6
    lip_line = lambda x: -60.4+.0035*x*x
    front = lambda c: -57.3+lean*max(0,(abs(c)-GIRTH)/WALL)**1.15
    trench = lambda z: 1.9+2.7*ease((-23-z)/4)
    joined = lambda c,q: q > TAIL-.01

    def depth(c, q):
        if abs(c) < 9 and -59 < q < 4:
            return trench(q)+.3
        if not razer and c < 0 and -14.5 < q < 33:
            return 3.4
        return 1.8

    wells = []
    if razer:
        # Naga's click fingers continue into the palm. Do not invent the Scimitar's transverse click-plate seam here.
        ends = {s: abs(surface(*seam(s,-58))[0])-.4 for s in (-1,1)}
        slot = [(-half,lip_line(half)),(-half,-23.8),(-3.1,-22),(-3.1,-1.6),(-2.3,-.5),(2.3,-.5),(3.1,-1.6),(3.1,-22),(half,-23.8),(half,lip_line(half))]
        outline = [over(x,lip_line(x)) for x in steps(-ends[-1],-half-.8,16)]
        outline += [over(*p) for p in dense(slot,1,False)]
        outline += [over(x,lip_line(x)) for x in steps(half+.8,ends[1],16)]
        outline += [widen(*seam(1,station(q)[0]),-gap) for q in steps(-57.4,TAIL-1,130)]
        outline += [widen(*seam(-1,station(q)[0]),-gap) for q in steps(TAIL-1,-57.4,130)]
        panel('Continuous Naga top', skin, outline, click, depth=depth)

        # The side photograph shows four leaning column wells with shell between them, not twelve separate sockets. — Claude Opus 5.6
        columns = [(-12.4,29,.22),(-3.1,30.7,.07),(6.2,31.5,0),(15.6,31.8,0)]
        for z0,h0,brow in columns:
            line = lambda h: z0+(h0-h)*.28
            high, low = h0+5, h0-23.6
            corners = [(line(low)-4.26,low),(line(low)+4.26,low),(line(high)+4.26,high),(line(high)-4.26,high-brow*8.52)]
            wells.append([beside(1,h,z) for z,h in dense(rounded(corners,1.6),1)])
        for sign in (-1,1):
            upper = [widen(*seam(sign,station(q)[0]),gap) for q in steps(-57.3,TAIL,130)]
            outline = upper+[(sign*c,TAIL) for c in steps(abs(upper[-1][0])+1,FOOT,30)]
            outline += [(sign*FOOT,q) for q in steps(TAIL-1,front(FOOT),110)]
            outline += [(sign*c,front(c)) for c in steps(FOOT-1,abs(upper[0][0])+1,32)]
            panel('Thumb housing' if sign == side else 'Finger-rest shell', skin, outline, shell, holes=wells if sign == side else (), depth=2.3 if sign == side else 1.8, bare=joined)
            backing('Upper shell separation', [seam(sign,station(q)[0]) for q in steps(-57,TAIL-.5,110)])
        for well in wells:
            panel('Key well floor', skin, well, black, spacing=3, lip=0, lift=-2.05)

        # The finger rest has its own inlaid rubber pad with a fine hexagonal tread. — Claude Opus 5.6
        pad_outline = rounded([(-16,5),(33,4.6),(37,9),(28,17),(8,21.5),(-8,20),(-17,13)],4)
        panel('Curved rubber finger grip', skin, [beside(-1,h,z) for z,h in pad_outline], rubber, lip=.25, depth=.8, lift=.15)
        sites = [(-16+k*2.1+(r%2)*1.05,5.5+r*1.75) for r in range(10) for k in range(27)]
        allowed = inside(sites,[pad_outline]) & (clearance(sites,[pad_outline]) > 1.5)
        pieces = []
        for (z,h),ok in zip(sites,allowed):
            if ok:
                p, run, rise, out = frame(*beside(-1,h,z),.15)
                pieces.append(pip(p,run,rise,out,.96,.2,6,.8))
        facets('Hexagonal rubber texture', pieces, rubber)
    else:
        parting = lambda x: -22+8.5*(abs(x)/32)**.65
        for sign in (-1,1):
            edge = abs(surface(*seam(sign,-14))[0])
            tip = abs(surface(*seam(sign,-58.2))[0])
            outline = [over(sign*x,lip_line(x)) for x in steps(tip-.4,half,20)]
            outline += [over(sign*half,z) for z in steps(-59.5,parting(half)-1.2,34)]
            outline += [over(sign*x,parting(x)-gap) for x in steps(half,edge-.5,18)]
            outline += [widen(*seam(sign,z),-gap) for z in steps(parting(edge)-1.2,-57.6,36)]
            panel('Independent click plate '+str(sign), skin, outline, click, depth=depth)
            backing('Click plate parting line', [over(sign*x,parting(x)) for x in steps(half+.5,edge,20)])
        # The palm is one piece: it hoods the key slider on the left, stops at the rubber on the right, and reaches the base behind both. — Claude Opus 5.6
        hood = flow([seam(-1,-13.3)]+[beside(-1,h,z) for z,h in [(-6,36.3),(2,36.7),(10,36.6),(18,36),(24.5,34),(29.5,29.5),(31.6,22.5),(30.6,13),(27.6,6),(25.2,BASE)]])
        grip_edge = flow([seam(1,-13.3)]+[beside(1,h,z) for z,h in [(-6,33.2),(4,33.6),(13,33),(22,30),(29.5,24),(34,15),(35.5,7),(35.8,BASE)]])
        reach = {s: abs(surface(*seam(s,-13.3))[0])-.7 for s in (-1,1)}
        # The slot ends in the photographed chisel cut, further back on the finger side. — Claude Opus 5.6
        notch = rounded([(-half,parting(half)+gap),(-6,-5.8),(6,1.8),(half,parting(half)+gap)],1.1,False)
        outline = [over(-x,parting(x)+gap) for x in steps(reach[-1],half+.6,18)]
        outline += [over(*p) for p in dense(notch,1,False)]
        outline += [over(x,parting(x)+gap) for x in steps(half+.6,reach[1],18)]
        outline += offset(grip_edge,.6)
        outline += [(FOOT,q) for q in steps(grip_edge[-1][1]+1.2,TAIL-1,44)]
        outline += [(c,TAIL) for c in steps(FOOT,-FOOT,130)]
        outline += [(-FOOT,q) for q in steps(TAIL-1,hood[-1][1]+1.2,52)]
        outline += offset(hood,-.6)[::-1]
        panel('Scimitar palm shell', skin, outline, shell, depth=depth, bare=joined)

        rim = [widen(*seam(1,z),gap) for z in steps(-57.3,-14.2,36)]
        grip = rim+offset(grip_edge,-.6)[1:]
        grip += [(FOOT,q) for q in steps(grip_edge[-1][1]-1.8,front(FOOT),60)]
        grip += [(c,front(c)) for c in steps(FOOT-1,abs(rim[0][0])+1,32)]
        panel('Curved rubber finger grip', skin, grip, rubber)
        backing('Grip separation', [seam(1,z) for z in steps(-57,-13.5,40)]+grip_edge[1:])
        # The photograph shows chunky triangular nubs breaking the right-hand silhouette. — Claude Opus 5.6
        sites = [beside(1,4.6+r*2.1,-53+k*2.5+(r%2)*1.25) for r in range(14) for k in range(37)]
        allowed = inside(sites,[grip]) & (clearance(sites,[grip]) > 1.5)
        pieces = []
        for i,(spot,ok) in enumerate(zip(sites,allowed)):
            if ok:
                p, run, rise, out = frame(*spot)
                pieces.append(pip(p,run,rise,out,1.15,.45,3,.35,math.pi/2 if i%2 else -math.pi/2))
        facets('Triangular grip nubs', pieces, rubber)
        patch('Key slider chassis', lambda u,v: (-25.9,2.2+(station(along(-50+81*v))[4]-3.7)*u,-50+81*v), black, 4, 40)

    # Close the underside with a low dark plate, set in from the shell so that its edge reads as a separate part. — Claude Opus 5.6
    lower = []
    runs = steps(front(FOOT)-1.4,TAIL-.8,84)
    for q in runs:
        a, b = surface(-FOOT,q), surface(FOOT,q)
        width = b[0]-a[0]
        for share,trim,h in [(0,.35,2.6),(0,.5,1.5),(0,1.1,1.15),(.3,0,1.15),(.5,0,1.15),(.7,0,1.15),(1,-1.1,1.15),(1,-.5,1.5),(1,-.35,2.6)]:
            lower.append((a[0]+width*share+math.copysign(min(abs(trim),width*.3),trim),h,a[2]-max(0,a[2]-15)*.015))
    mesh('Underside', lower, [(j*9+i,j*9+i+1,j*9+i+10,j*9+i+9) for j in range(len(runs)-1) for i in range(8)], black)

    # The nose follows the side panels' raked front edges and stays under the click plates, never sealed with an ellipsoid cap. — Claude Opus 5.6
    nose_top = surface(0,-57)[1]-4.9

    def nose(a, v):
        h = 2.5+(nose_top-2.5)*v
        z = -57.3+lean*(1-v)+1
        edge = surface(*beside(1 if a >= 0 else -1,h,z))
        middle = -57.4+(lean-2.5)*(1-v)
        return edge[0]*abs(a), h, middle+(z-middle)*abs(a)**2.6

    def fascia(u, v):
        x, h, z = nose(2*u-1,min(1,v/.9))
        return x, h, z+max(0,v-.9)*70  # The last rows fold back under the plates and close the hollow behind them. — Claude Opus 5.6
    patch('Sloping front fascia', fascia, black, 40, 20)
    if razer:
        for sign in [-1,1]:
            def grille(a, v, sign=sign, raise_by=.12):
                x, h, z = nose(sign*a,v)
                return x, h, z-raise_by
            patch('Front grille '+str(sign), lambda u,v: grille(.27+.64*u,.1+.78*v), rubber, 16, 10)
            border = dense([(.27,.1),(.91,.1),(.91,.88),(.27,.88)],.05)
            tube('Front grille frame', [grille(a,v,raise_by=.2) for a,v in border], .28, shell, True)
            holes = []
            for row in range(7):
                for col in range(9):
                    a, v = .315+col*.0665+(row%2)*.033, .16+row*.105
                    holes.append(([grille(a+math.cos(k*math.tau/6)*.03,v+math.sin(k*math.tau/6)*.05,raise_by=.2) for k in range(6)],[(0,1,2,3,4,5)]))
            facets('Honeycomb vent', holes, black)
        cable = lambda t: (14*t*t,6-4*t*t,-58-35*t+9*t*t)  # A straight cable read as a broken rod; let the braid leave the strain relief in a relaxed curve.
        tube('Braided cable', [cable(t) for t in steps(0,1,50)], 1.3, rubber)
        for direction in (-1,1):
            for phase in (0,math.pi):
                strand = []
                for t in steps(.18,1,110):
                    run = Vector((28*t,-8*t,-35+18*t)).normalized()
                    across = run.cross(Vector((0,1,0))).normalized()
                    rise = across.cross(run)
                    turn = phase+direction*t*34
                    p = cable(t)
                    strand.append(tuple(p[k]+(across[k]*math.cos(turn)+rise[k]*math.sin(turn))*1.25 for k in range(3)))
                tube('Cable braid', strand, .2, rubber)
        cylinder('Cable strain relief', (0,6,-57.5), 2.3, 13.5, black, 'length')
        for i in range(4):
            cylinder('Cable boot rib', (0,6,-56.5-i*2.1), 2.75, 1.15, rubber, 'length')
    else:
        _, h, z = nose(0,.55)
        cube('USB-C recess', (0,h,z-.1), (10,4.8,.8), gloss, 1.8)
        cube('USB-C inner tongue', (0,h,z-.4), (7,.7,.3), rubber, .2)

    # A real slot runs back from the nose, with the wheel standing in it and the speech control immediately behind. — Claude Opus 5.6
    slot_end = 1.2 if razer else 3
    def floor(u, v):
        x, z = (u-.5)*13.4, -57.5+(slot_end+57.5)*v
        return x, top(x,z)-trench(z), z
    patch('Control trench', floor, gloss, 8, 60)
    wheel_z = -35.5 if razer else -36.5
    wheel_y = top(0,wheel_z)-(5.8 if razer else 4.6)
    wheel = (0,wheel_y,wheel_z)
    tread = []
    if razer:
        lathe('Wheel rubber', wheel, [(-3.35,8.2),(-3.3,10.4),(-3,10.75),(3,10.75),(3.3,10.4),(3.35,8.2)], rubber)
        for s in (-1,1):
            lathe('Wheel illuminated side', wheel, [(s*3.35,10.2),(s*3.6,10.3),(s*4,10.1),(s*4.1,9.7),(s*4.05,9.1)], green)
            lathe('Wheel dark hub', wheel, [(s*4,9.15),(s*4.05,8.7),(s*3.8,5),(s*3.8,.01)], rubber)
        for ring in range(40):  # Rows of separate square blocks, as in the angled photograph. — Claude Opus 5.6
            a = ring*math.tau/40
            out, run = (0,math.sin(a),math.cos(a)), (0,math.cos(a),-math.sin(a))
            tread += [pip((x,wheel_y+out[1]*10.75,wheel_z+out[2]*10.75),(1,0,0),run,out,.64,.4,4,.82,math.pi/4) for x in (-2.25,-.75,.75,2.25)]
    else:
        lathe('Wheel rubber', wheel, [(-3.7,8.5),(-3.7,10.2),(-3.3,10.65),(-1.8,10.9),(1.8,10.9),(3.3,10.65),(3.7,10.2),(3.7,8.5)], rubber)
        for s in (-1,1):
            lathe('Yellow wheel hub', wheel, [(s*3.7,9.9),(s*3.95,10.15),(s*4.35,9.95),(s*4.5,9.5),(s*4.5,6.4)], yellow)
            lathe('Wheel dark hub', wheel, [(s*4.42,6.5),(s*4.3,.01)], black)
        for ring in range(36):  # A knurl of interlocking raised triangles covers the whole tread. — Claude Opus 5.6
            for col in range(4):
                for flip in (0,1):
                    a = (ring+(col%2)*.5+flip*.5)*math.tau/36
                    out, run = (0,math.sin(a),math.cos(a)), (0,math.cos(a),-math.sin(a))
                    x = (col-1.5)*1.7+(.23 if flip else -.23)
                    radius = 10.9 if abs(x) < 1.8 else 10.9-(abs(x)-1.8)/6
                    tread.append(pip((x,wheel_y+out[1]*radius,wheel_z+out[2]*radius),(1,0,0),run,out,.9,.28,3,.62,math.pi*flip))
    facets('Wheel tread', tread, rubber)
    if razer:
        for z in [-16.7,-6.1]:
            button = slab('speech' if z == -6.1 else 'top_secondary', rounded([(-2.5,-5.05),(2.5,-5.05),(2.5,5.05),(-2.5,5.05)],.9), (0,top(0,z)+.1,z), 1.7, key_mat, .4, pitch(z))
            button['speech'] = z == -6.1
        for sign in [-1,1]:
            x = sign*8.5
            z = -35
            points = [(x-sign*.8,top(x-sign*.8,z-1)+.06,z-1),(x,top(x,z)+.06,z),(x-sign*.8,top(x-sign*.8,z+1)+.06,z+1)]
            tube('Wheel tilt marking', points, .15, black)
        tube('Control tail groove', [(0,top(0,z)+.02,z) for z in steps(.8,3.6,6)], .24, black)
    else:
        # The SE's top button is a chisel: its finger-side edge runs further back. — Claude Opus 5.6
        speech = slab('speech', [(-4.15,-7),(4.15,-7),(4.15,7.3),(-4.15,3.4)], (0,top(0,-12.2)+.15,-12.2), 2, key_mat, .45, pitch(-12.2))
        speech['speech'] = True
        slab('Status indicator', rounded([(-4.3,-.95),(4.3,-.95),(4.3,.95),(-4.3,.95)],.85), (0,top(0,-22.1)-.95,-22.1), 1.6, white, .2, pitch(-22.1))

    keys = []  # Printed number, seat, outward direction, up direction, column, row. — Claude Opus 5.6
    if razer:
        for column,(z0,h0,_) in enumerate(columns):
            for row in range(3):
                z, h = z0+row*2.6, h0-row*9.3
                spot = beside(1,h,z)
                p, n = surface(*spot), normal(*spot)
                a, b = surface(*beside(1,h+.5,z-.14)), surface(*beside(1,h-.5,z+.14))
                keys.append((column*3+row+1,tuple(p[k]+n[k]*.7 for k in range(3)),n,tuple(a[k]-b[k] for k in range(3)),column,row))
    else:
        # The Key Slider is one gently crowned plate that leans in at the top, under the palm's hood. — Claude Opus 5.6
        plate = lambda z,h: 33-.0015*(z-10)**2-(h-17)*.09
        for column,z0 in enumerate([-22.2,-9.85,2.5,14.85]):
            for row in range(3):
                z, h = z0+row, 17.4+(1-row)*8.1+column*.8
                keys.append((column*3+3-row,(-(plate(z,h)+.2),h,z),(-1,.09,.003*(z-10)),(0,1,-.1),column,row))
        # Two matched outlines: the yellow rim, and the pocket that hugs the twelve keys. All keys stay inside the yellow. — Claude Opus 5.6
        rim = rounded([(-30,2.2),(-31.6,30.4),(-27.6,31.9),(-8,33.8),(10,35),(20,34.5),(26.3,31.2),(30.3,22.3),(29.6,12),(25.4,4.6),(15,2.2)],4)
        pocket = rounded([(-26.3,4.35),(-29.1,28.7),(-28.2,29.6),(-8,31.3),(10,32.5),(19.9,33),(21.2,32.2),(22.7,20.4),(23.7,9.4),(22.9,7.7),(13,6.7)],.9)
        ring = lambda loop,rise: [(-(plate(z,h)+rise),h,z) for z,h in loop]
        loft('Solid yellow Key Slider housing', [ring(inset(rim,cut),rise) for cut,rise in [(-.8,-6.5),(-.8,-1.7),(-.1,-1.3),(0,-.5),(.2,-.12),(.55,0),(.95,-.05),(1.15,-.5)]], yellow)
        inner = inset(rim,1.2)
        middle = [tuple((a[k]+b[k])/2 for k in (0,1)) for a,b in zip(inner,pocket)]
        loft('Gloss keypad bezel', [ring(inset(rim,1.1),-.75),ring(inner,-.3),ring(middle,-.4),ring(pocket,-.7),ring(pocket,-3.4)], gloss)
        mesh('Recessed keypad backing', ring(pocket,-3.3), [tuple(range(len(pocket)))], black)

        # The nose insert is a folded wedge: an engraved band under the plate, a knurled face, and a plain return into the keypad.
        # Before this it was a flat block standing 5 mm proud of the nose. — Claude Opus 5.6
        rim_points = [(-25.6,17.4,-57.6),(-28.4,25.2,-41.5),(-27.66,28.9,-32.2),(-26.4,2.6,-31.8),(-28.6,2.6,-38.6),(-26.85,2.6,-50.2),(-27.4,12.2,-56.6)]
        peak = (-30.4,17.4,-42.2)
        faces = [(0,1,7,6),(1,2,7),(7,2,3,4),(6,7,4,5),tuple(range(8,15))]+[(i,(i+1)%7,(i+1)%7+8,i+8) for i in range(7)]
        mesh('Textured yellow front insert', rim_points+[peak]+[(-20,h,z) for _,h,z in rim_points], faces, yellow, .28, angle=12, weighted=True)
        blend = lambda a,b,t: Vector(a).lerp(Vector(b),t)
        start, stop = blend(rim_points[0],rim_points[6],.52), blend(rim_points[1],peak,.52)
        run = (stop-start).normalized()
        rise = Vector(rim_points[0])-Vector(rim_points[6])
        rise = (rise-run*rise.dot(run)).normalized()
        out = run.cross(rise)
        out = out if out.x < 0 else -out
        centre = start.lerp(stop,.45)+out*.07
        legend('Scimitar side engraving', '//SCIMITAR', brand, 1.45, .13, lambda x,y: tuple(centre+run*x+rise*y), black, .42)
        run = (Vector(peak)-Vector(rim_points[6])).normalized()
        rise = Vector(rim_points[6])-Vector(rim_points[5])
        rise = (rise-run*rise.dot(run)).normalized()
        out = run.cross(rise)
        out = out if out.x < 0 else -out
        knurl = []
        for r in range(9):
            for k in range(20):
                p = blend(blend(rim_points[5],rim_points[4],.08+k*.0442),blend(rim_points[6],peak,.08+k*.0442),.08+r*.105)
                knurl.append(pip(p,run,rise,out,.56,.13,3,.3,math.pi/2 if (r+k)%2 else -math.pi/2))
        facets('Yellow insert knurl', knurl, yellow)

    for number,spot,outward,upward,column,row in keys:
        assembly = bpy.data.objects.new('Key assembly '+str(number), None)
        bpy.context.collection.objects.link(assembly)
        assembly.matrix_world = seat(spot,outward,upward,side)
        assembly['button'] = number
        # Only the cap and its markings travel. The well stays in the shell, where the old sockets moved with each press. — Claude Opus 5.6
        if razer:
            crest = 1.2 if row == 0 else .5
            parts = [keycap('button_'+str(number),key_mat,side,(7.04,9.2),-2.5,2,.8,crest,1,.12,.28,columns[column][2] if row == 0 else 0)]
            parts.append(legend('number_'+str(number),str(number),brand,3,.125,lambda x,y: (side*2.05,-x-crest/2,-y),green,local=True)[0])
        else:
            coated = column%2 == 1
            face, crest = (2.25,.2) if coated else (2,.4)
            parts = [keycap('button_'+str(number),textured if coated else key_mat,side,(11.3,7.3),-2.2,face,1.2 if coated else .95,crest,1.4 if coated else .85)]
            number_mesh, strokes = legend('number_'+str(number),str(number),brand,3.5,.185,lambda x,y: (side*(face+.05),y-crest/2,x),white,local=True)
            parts.append(number_mesh)
            if coated:
                # The manufacturer SE hero photograph shows a fine triangular texture that stops around each number. — Claude Opus 5.6
                cells = [((k-8.5)*.49,(r-2.5)*.83-crest/2,(k+r)%2) for r in range(6) for k in range(18)]
                free = np.min([clearance([(z,h+crest/2) for z,h,_ in cells],[path],False) for path in strokes],axis=0) > .72
                pieces = [pip((side*face,h+(-.07 if up else .07),z),(0,0,1),(0,1,0),(side,0,0),.45,.17,3,.3,math.pi/2 if up else -math.pi/2) for (z,h,up),ok in zip(cells,free) if ok]
                parts.append(facets('Key texture',pieces,textured,True))
        for part in parts:
            part.parent = assembly

    # Import the actual trademark outlines as a thin conforming inlay, rather than inventing replacement wordmarks.
    outlines=json.loads((OUT/'marks.json').read_text())[brand]
    curve=bpy.data.curves.new('Manufacturer emblem','CURVE')
    curve.dimensions='2D'
    curve.fill_mode='BOTH'
    for outline in outlines:
        spline=curve.splines.new('POLY')
        spline.points.add(len(outline)-1)
        for p,(x,y) in zip(spline.points,outline):
            p.co=((x-12)/20,-(y-12)/20,0,1)
        spline.use_cyclic_u=True
    logo=bpy.data.objects.new('Manufacturer emblem',curve)
    bpy.context.collection.objects.link(logo)
    logo.data.materials.append(green if razer else white)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=logo
    logo.select_set(True)
    bpy.ops.object.convert(target='MESH')
    logo=bpy.context.object
    bm=bmesh.new()
    bm.from_mesh(logo.data)
    bmesh.ops.triangulate(bm,faces=bm.faces[:])
    bmesh.ops.subdivide_edges(bm,edges=bm.edges[:],cuts=2,use_grid_fill=True)
    bm.to_mesh(logo.data)
    bm.free()
    scale=.85 if razer else .8
    for p in logo.data.vertices:
        x=p.co.x*20*scale
        z=-p.co.y*20*scale+(35 if razer else 34)
        p.co=point(x,top(x,z)+.12,z)
    logo.select_set(False)

    # Sensor, feet and screws keep a full rotation believable without exporting private serial labels.
    cube('Optical sensor housing',(0,.9,0),(12,.9,18),rubber,.4)
    cube('Sensor lens',(0,.42,0),(4,.3,7),material('Sensor glass',(.012,.016,.023),.12,.15),.14)
    feet=material('PTFE feet',(.38,.39,.4),.55)
    for z,w in [(-41 if razer else -44,37),(41,32)]:
        slab('PTFE glide',rounded([(-w/2,-4),(w/2,-4),(w/2,4),(-w/2,4)],3),(0,.5,z),1.3,feet,.3)
    for x in [-20,20]:
        cylinder('Base screw',(x,1.05,26),1.65,.35,rubber,'up',16)

    # A small generated normal tile supplies material grain in both Blender and glTF; it is not a photo or a second shape source.
    image=bpy.data.images.new('Moulded plastic microtexture',width=256,height=256,alpha=True)
    rng=np.random.default_rng(24)
    heights=rng.random((256,256))
    dx=(np.roll(heights,1,0)-np.roll(heights,-1,0))*.15
    dy=(np.roll(heights,1,1)-np.roll(heights,-1,1))*.15
    pixels=np.ones((256,256,4),dtype=np.float32)
    pixels[:,:,0]=.5+dx
    pixels[:,:,1]=.5+dy
    pixels[:,:,2]=.99
    image.pixels.foreach_set(pixels.ravel())
    image.colorspace_settings.name='Non-Color'
    image.pack()
    for mat in [shell,click,rubber,key_mat,textured]:
        nodes=mat.node_tree.nodes
        texture=nodes.new('ShaderNodeTexImage')
        texture.image=image
        texture.extension='REPEAT'
        normal_map=nodes.new('ShaderNodeNormalMap')
        normal_map.inputs['Strength'].default_value=.3 if mat in [shell,click,key_mat] else .55
        mat.node_tree.links.new(texture.outputs['Color'],normal_map.inputs['Color'])
        mat.node_tree.links.new(normal_map.outputs['Normal'],nodes.get('Principled BSDF').inputs['Normal'])

    # Convert curves and apply bevels for reproducible glTF geometry, with every hardware key left independently pickable.
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.convert(target='MESH')
    for obj in list(bpy.context.scene.objects):
        if obj.type=='MESH':
            bpy.context.view_layer.objects.active=obj
            for mod in list(obj.modifiers):
                bpy.ops.object.modifier_apply(modifier=mod.name)
    for obj in list(bpy.context.scene.objects):
        if obj.type!='MESH':continue
        for old in list(obj.data.uv_layers):  # Blender's own cylinder map would become the first exported set and carry the grain instead. — Claude Opus 5.6
            obj.data.uv_layers.remove(old)
        uv=obj.data.uv_layers.new(name='Material grain')
        for face in obj.data.polygons:
            dominant=max(range(3),key=lambda i:abs(face.normal[i]))
            axes=[i for i in range(3) if i!=dominant]
            for loop in face.loop_indices:
                p=obj.data.vertices[obj.data.loops[loop].vertex_index].co
                uv.data[loop].uv=(p[axes[0]]*2,p[axes[1]]*2)
    # Batch fixed parts by material; hundreds of individual grip details would otherwise overwhelm mobile draw calls.
    for assembly in [o for o in bpy.context.scene.objects if o.get('button')]:
        children=[o for o in assembly.children if o.type=='MESH']
        bpy.ops.object.select_all(action='DESELECT')
        for obj in children:obj.select_set(True)
        bpy.context.view_layer.objects.active=children[0]
        bpy.ops.object.join()
        children[0].name='Key surfaces '+str(assembly['button'])
    fixed={}
    for obj in list(bpy.context.scene.objects):
        if obj.type=='MESH' and not obj.parent and not obj.get('speech'):
            name=obj.data.materials[0].name
            fixed.setdefault(name,[]).append(obj)
    for name,objects in fixed.items():
        bpy.ops.object.select_all(action='DESELECT')
        for obj in objects:obj.select_set(True)
        bpy.context.view_layer.objects.active=objects[0]
        bpy.ops.object.join()
        objects[0].name='Fixed '+name
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=str(OUT/(brand+'.glb')),export_format='GLB',export_extras=True,export_yup=True,export_cameras=False,export_lights=False,export_draco_mesh_compression_enable=True,export_draco_mesh_compression_level=6)
    if args.renders:
        render_views(brand)


def render_views(brand):
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.samples=32
    scene.cycles.use_denoising=True
    scene.render.threads_mode='FIXED'
    scene.render.threads=4
    scene.render.resolution_x=1000
    scene.render.resolution_y=760
    scene.render.resolution_percentage=100
    scene.world.color=(.25,.25,.25)
    scene.world.use_nodes=True
    scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.32,.35,.4,1)
    scene.world.node_tree.nodes['Background'].inputs[1].default_value=.35
    scene.view_settings.view_transform='AgX'
    ground=material('Render ground',(.31,.32,.34),.85)
    cube('Render ground',(0,-1.2,0),(200,.2,200),ground,0)
    for name,pos,power,size in [('Large key',(-5,8,-3),650,7),('Rim',(5,6,4),800,5),('Front fill',(0,4,-8),160,4)]:
        data=bpy.data.lights.new(name,'AREA')
        data.energy=power
        data.shape='DISK'
        data.size=size
        obj=bpy.data.objects.new(name,data)
        bpy.context.collection.objects.link(obj)
        obj.location=(pos[0],-pos[2],pos[1])
        obj.rotation_euler=(-obj.location).to_track_quat('-Z','Y').to_euler()
    camera_data=bpy.data.cameras.new('Comparison camera')
    camera=bpy.data.objects.new('Comparison camera',camera_data)
    bpy.context.collection.objects.link(camera)
    scene.camera=camera
    camera_data.type='ORTHO'
    camera_data.ortho_scale=8.2
    side=1 if brand=='razer' else -1
    # The last four match the website's resting view, the product photographs' rear view, the nose and the finger side. — Claude Opus 5.6
    for view,pos in [('angle',(side*7,8,-9)),('side',(side*12,2,-.5)),('top',(0,16,.01)),('stage',(side*9.4,6,4.5)),('rear',(side*5,10,9)),('front',(side*4,3,-12)),('grip',(-side*11,4,1))]:
        camera.location=(pos[0],-pos[2],pos[1])
        target=Vector((0,0,0))
        camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(Path(args.renders)/(brand+'-'+view+'.png'))
        bpy.ops.render.render(write_still=True)


OUT.mkdir(exist_ok=True)
for mouse in ['corsair','razer'] if args.mouse=='both' else [args.mouse]:
    make_mouse(mouse)

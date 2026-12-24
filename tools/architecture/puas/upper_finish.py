"""Reject flush partition caps in the exported upstairs floor, independent of Blender."""
import struct

from .plan import require


def _vertices(data, binary, index):
    accessor = data["accessors"][index]
    view = data["bufferViews"][accessor["bufferView"]]
    size = {("VEC3",5126):"<fff", ("SCALAR",5121):"<B",
            ("SCALAR",5123):"<H", ("SCALAR",5125):"<I"}
    fmt = struct.Struct(size[accessor["type"],accessor["componentType"]])
    start = view.get("byteOffset",0) + accessor.get("byteOffset",0)
    stride = view.get("byteStride",fmt.size)
    return [fmt.unpack_from(binary,start+i*stride) for i in range(accessor["count"])]


def _crosses(points, rect):
    # Separating axes of a triangle and an axis-aligned room rectangle.
    x,z,u,v = rect
    corners = [(x,z),(x,v),(u,z),(u,v)]
    axes = [(0,1),(1,0)]
    for (a,b),(c,d) in zip(points,points[1:]+points[:1]):
        axes.append((b-d,c-a))
    for dx,dz in axes:
        p = [dx*a+dz*b for a,b in points]
        r = [dx*a+dz*b for a,b in corners]
        if min(max(p),max(r))-max(min(p),min(r)) <= .00005*(dx*dx+dz*dz)**.5:
            return False
    return True


def verify(plan, data, binary):
    """Shell triangles use building-local metres, with Y up in the GLB."""
    levels = {level["id"]:level["y"] for level in plan["floors"]}
    upper = [(levels[r["floor"]],r) for r in plan["rooms"]
             if r["reachable"] and levels[r["floor"]] > 0]
    if not upper:
        return
    shell, = (m for m in data["meshes"] if m["name"]=="Shell")
    for piece in shell["primitives"]:
        if data["materials"][piece["material"]]["name"] != "plaster":
            continue
        pos = _vertices(data,binary,piece["attributes"]["POSITION"])
        idx = _vertices(data,binary,piece["indices"])
        for i in range(0,len(idx),3):
            a,b,c = (pos[idx[i+k][0]] for k in range(3))
            if max(abs(a[1]-b[1]),abs(a[1]-c[1])) > .00005:
                continue
            if (b[2]-a[2])*(c[0]-a[0]) <= (b[0]-a[0])*(c[2]-a[2]):
                continue
            for height,room in upper:
                if abs(height-a[1]) <= .00005:
                    require(not _crosses([(x,z) for x,_,z in (a,b,c)],room["rect"]),
                            f"{plan['id']} flush plaster cap at {a} in {room['id']}")

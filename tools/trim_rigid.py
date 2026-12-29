"""Offline culling for stationary solids in the SAME rigid mesh only.
Never look through other limbs, adjacent moving tools or across sockets.
Conservative margin is larger than the 1/4096-stud position quantizer."""
def trim_rigid(chunks):
    # Use only closed convex polyhedra as occluders. Internal bevel slivers
    # and non-planar quads are deliberately disqualified as occluders.
    all_points=[]
    planes=[]
    faces=[]
    off=0
    for piece in chunks:
        piece.normal_update()
        piece.verts.index_update()
        pos=np.array([tuple(v.co) for v in piece.verts])
        all_points.append(pos)
        poly=[tuple(off+v.index for v in f.verts) for f in piece.faces]
        faces.append(poly)
        n=np.array([tuple(f.normal) for f in piece.faces])
        d=pos[np.array([f[0]-off for f in poly])]
        base=np.sum(n*d,axis=1)
        if (pos@n.T-base).max()<1e-5 and all(e.is_manifold for e in piece.edges):
            planes.append((pos.min(0),pos.max(0),n,base))
        off+=len(pos)
    pts=np.concatenate(all_points)
    margin=.0013
    test=np.zeros((len(pts),len(planes)),dtype=bool)
    for i,(lo,hi,n,d) in enumerate(planes):
        candidates=np.flatnonzero(((pts>lo+margin)&(pts<hi-margin)).all(axis=1))
        if len(candidates):test[candidates,i]=(pts[candidates]@n.T<d-margin).all(axis=1)
    # A bit per convex body. If a face's vertices all lie inside one body,
    # so does the entire face. For overlaps, certify each sector separately.
    mask=[int.from_bytes(row,'little') for row in np.packbits(test,axis=1,bitorder='little')]
    def hidden(face,polygon):
        if any(not mask[v] for v in face):return False
        common=mask[face[0]]
        for v in face[1:]:common&=mask[v]
        if common:return True
        # The centre is in the convex hull. The edge endpoints and centre
        # must all be contained by the same volume for each radial triangle.
        if len(face)>3 and (any(not loop.is_convex for loop in polygon.loops) or any(abs((v.co-polygon.verts[0].co).dot(polygon.normal))>1e-5 for v in polygon.verts)):return False
        centre=pts[list(face)].mean(axis=0)
        for a,b in zip(face,face[1:]+face[:1]):
            shared=mask[a]&mask[b]
            while shared:
                bit=shared&-shared
                _,_,n,d=planes[bit.bit_length()-1]
                if (centre@n.T<d-margin).all():break
                shared^=bit
            else:return False
        return True
    for mesh,polys in zip(chunks,faces):
        buried=[f for f,poly in zip(mesh.faces,polys) if hidden(poly,f)]
        if buried:
            bmesh.ops.delete(mesh,geom=buried,context='FACES')
            # No orphan vertices in either the glTF or the packed mesh.
            loose=[v for v in mesh.verts if not v.link_faces]
            if loose:bmesh.ops.delete(mesh,geom=loose,context='VERTS')

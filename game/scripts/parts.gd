extends RefCounted

# Shared geometry and paint. A bevelled cuboid uses six 4x4 grids.
static var shapes := {}
static var paints := {}
static var fonts := {}

static func font(weight=850):
	if fonts.has(weight):
		return fonts[weight]
	var file = FontFile.new()
	file.load_dynamic_font("res://assets/nunito.ttf")
	var f = FontVariation.new()
	f.base_font = file
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):weight}
	fonts[weight] = f
	return f

static func group(parent,pos=Vector3.ZERO):
	var n = Node3D.new()
	parent.add_child(n)
	n.position = pos
	return n

static func paint(color):
	if paints.has(color):
		return paints[color]
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if color in ["ffc330","ffb520","6999ad","415875","d2efff","29b3ce","fc3857","76ceec","16b8de"]:
		m.specular_mode=BaseMaterial3D.SPECULAR_SCHLICK_GGX
		m.roughness=.39
		m.metallic=.16
	elif color in ["ffdfaa","e79550","9a5e43"]:m.roughness=.71
	else:m.roughness=.94
	if m.albedo_color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paints[color] = m
	return m

static func part(p,pos,s,c,mesh):
	var n = MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = paint(c)
	p.add_child(n)
	n.position = pos
	n.scale = s
	return n

static func bevel(size,r):
	var h = size * 0.5
	r = min(r,h[h.min_axis_index()]*0.99)
	var inner = h-Vector3.ONE*r
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		var u = (axis+1)%3
		var v = (axis+2)%3
		for side in [-1,1]:
			var offset = (axis*2 + (1 if side==1 else 0))*16
			for y in 4:
				for x in 4:
					var pt = Vector3.ZERO
					pt[axis] = side*h[axis]
					pt[u] = [-h[u],-inner[u],inner[u],h[u]][x]
					pt[v] = [-h[v],-inner[v],inner[v],h[v]][y]
					var base = pt.clamp(-inner,inner)
					var normal = (pt-base).normalized()
					st.set_normal(normal)
					st.add_vertex(base+normal*r)
					if x<3 and y<3:
						for i in ([0,4,5,0,5,1] if side==1 else [0,1,5,0,5,4]):
							st.add_index(offset+y*4+x+i)
	return st.commit()

static func box(p,pos,s,c,r=0.0):
	if r>0.0:
		var k = str(s,":",r)
		if not shapes.has(k):
			shapes[k] = bevel(s,r)
		return part(p,pos,Vector3.ONE,c,shapes[k])
	if not shapes.has("box"):
		shapes.box = BoxMesh.new()
	return part(p,pos,s,c,shapes.box)

static func ball(p,pos,s,c):
	if not shapes.has("ball"):
		var mesh = SphereMesh.new()
		mesh.radial_segments = 12
		mesh.rings = 7
		shapes.ball = mesh
	return part(p,pos,s,c,shapes.ball)

static func cyl(p,pos,r,h,c,top=1.0):
	var k = str("c",top)
	if not shapes.has(k):
		var mesh = CylinderMesh.new()
		mesh.radial_segments = 14
		mesh.rings = 1
		mesh.height = 1.0
		mesh.bottom_radius = 1.0
		mesh.top_radius = top
		shapes[k] = mesh
	return part(p,pos,Vector3(r,h,r),c,shapes[k])

static func rod(p,a,b,r,c):
	var n = cyl(p,(a+b)*0.5,r,a.distance_to(b),c)
	n.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return n

static func ring(p,pos,r,t,c):
	var k = str("r",r,t)
	if not shapes.has(k):
		var mesh = TorusMesh.new()
		mesh.inner_radius = r-t
		mesh.outer_radius = r+t
		mesh.rings = 20
		mesh.ring_segments = 6
		shapes[k] = mesh
	var n = part(p,pos,Vector3.ONE,c,shapes[k])
	n.rotation.x = PI/2
	return n

static func label3(p,pos,msg,size,c):
	var n = Label3D.new()
	n.font = font(950)
	n.text = msg
	n.font_size = 64
	n.outline_size = 0
	n.pixel_size = size/64.0
	n.modulate = Color(c)
	p.add_child(n)
	n.position = pos
	return n

static func cross3(p,pos,r,c):
	box(p,pos,Vector3(r*0.36,r,r*0.14),c,r*0.06)
	box(p,pos,Vector3(r,r*0.36,r*0.14),c,r*0.06)

static func shadow(p,x,z,w,d):
	return ball(p,Vector3(x,0.016,z),Vector3(w,0.008,d),"153c522c")

static func bottle(p,pos,c):
	var b = group(p,pos)
	cyl(b,Vector3(0,0.12,0),0.091,0.22,c)
	ball(b,Vector3(0,0.22,0),Vector3(0.18,0.09,0.18),c)
	cyl(b,Vector3(0,0.28,0),0.073,0.06,"fff4df")
	cyl(b,Vector3(0,0.12,0),0.093,0.11,"fffdf5")
	cross3(b,Vector3(0,0.12,0.096),0.075,"e94a57")
	return b


static func anchor(parent,id,pos,yaw=0.0):
	var m=Marker3D.new()
	m.name=id
	parent.add_child(m)
	m.position=pos
	m.rotation.y=yaw
	return m

static func debug(root,enabled):
	for a in root.find_children("*","Marker3D",true,false):
		if !a.has_node("Guide") and enabled:
			var g=group(a)
			g.name="Guide"
			for i in 3:
				rod(g,Vector3.ZERO,Basis.IDENTITY[i]*0.25,0.014,["ff2859","7cf53a","398bff"][i])
			var tag=label3(g,Vector3(0,.27,0),a.name,.085,"ffffff")
			tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			tag.outline_size=16
			tag.no_depth_test=true
		if a.has_node("Guide"):
			a.get_node("Guide").visible=enabled

# One coloured, opaque surface per static group. Movable nodes never enter this batch.
static var atlas
static var assemblies={}

# Fixed details (e.g. both lenses + rims) use one immutable surface shared
# across actors. The parent remains free to move or hide in the rig.
static func assembly(root,key):
	if !assemblies.has(key):
		batch(root)
		assemblies[key]=root.get_child(-1).mesh
	else:
		for part in root.get_children():
			part.visible=false
			part.queue_free()
		var draw=MeshInstance3D.new()
		draw.mesh=assemblies[key]
		draw.material_override=atlas
		root.add_child(draw)

static func batch(root):
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var indices=PackedInt32Array()
	var inv=root.global_transform.affine_inverse()
	for n in root.find_children("*","MeshInstance3D",true,false):
		var m=n.material_override
		if !m or m.transparency!=0 or m==atlas:
			continue
		var tf=inv*n.global_transform
		var a=n.mesh.surface_get_arrays(0)
		var offset=verts.size()
		var local:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var ns:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		for j in ix.size():
			ix[j]+=offset
		indices.append_array(ix)
		verts.append_array(tf*local)
		var mat=tf.basis.inverse().transposed()
		var tint=PackedColorArray()
		tint.resize(local.size())
		tint.fill(m.albedo_color)
		colors.append_array(tint)
		for j in ns.size():
			ns[j]=(mat*ns[j]).normalized()
			var y=(tf*local[j]).y
			var factor=.90+.08*smoothstep(0,2.8,y)+.022*ns[j].y
			colors[offset+j]=m.albedo_color*Color(factor,factor,factor,1)
		normals.append_array(ns)
		n.visible=false
		n.queue_free()
	if verts.is_empty():return
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=verts
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	if !atlas:
		atlas=paint("ffffff").duplicate()
		atlas.vertex_color_use_as_albedo=true
		atlas.vertex_color_is_srgb=true
	var piece=MeshInstance3D.new()
	piece.mesh=mesh
	piece.material_override=atlas
	root.add_child(piece)

static func shoe(ankle):
	box(ankle,Vector3(0,.01,.059),Vector3(.341,.243,.46),"fff9ee",.107)
	box(ankle,Vector3(0,-.091,.059),Vector3(.348,.094,.467),"688cab",.043)

static func wheel(root,pos,r,depth,metal):
	var hub=group(root,pos)
	cyl(hub,Vector3.ZERO,r,depth,"243955").rotation.x=PI/2
	for d in [-1,1]:
		cyl(hub,Vector3(0,0,d*.52*depth),r*.701,depth*.096,metal).rotation.x=PI/2
		for j in 3:
			box(hub,Vector3(0,0,d*.613*depth),Vector3(r*1.25,r*.123,depth*.068),"fff3bf").rotation.z=j*PI/3
		cyl(hub,Vector3(0,0,d*.65*depth),r*.217,depth*.132,"203e5b").rotation.x=PI/2
	batch(hub)
	return hub

static func layer(root,bits):
	for visual in root.find_children("*","VisualInstance3D",true,false):
		visual.layers=bits

static func contact(strength):
	var m=paint("153c522c")
	m.albedo_color=Color("153c52",clampf(.175*strength,0,.63))

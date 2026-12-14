extends Node3D
const P=preload("res://scripts/parts.gd")
const W="fffcf2"
const BLUE="205877"
const MINT="28b5ad"
const RED="ef454f"
const GOLD="ffad3d"
const TEAL="197886"
const INK="273c5c"
var shell
var anchors={}
var moving={}

func _ready():
	shell=P.group(self)
	build()
	P.batch(shell)

func build():pass

func mark(id,pos,yaw=0.0,parent=null):
	var m=P.anchor(parent if parent else self,id,pos,yaw)
	anchors[id]=m
	return m

func b(x,y,z,w,h,d,c,r=0.0):
	return P.box(shell,Vector3(x,y,z),Vector3(w,h,d),c,r)

func room(z,base,wall,trim,wood,tile_a,tile_b):
	b(0,3.8,z-.101,19,8,.2,wall)
	b(0,.828,z,19,1.656,.11,base)
	for k in range(-14,15):
		b(k*.613,.821,z+.058,.022,1.639,.011,trim)
	b(0,1.64,z+.068,19,.106,.118,wood,.025)
	b(0,.115,z+.061,19,.23,.14,wood,.032)
	b(0,4.67,z+.005,19,.087,.088,wood)
	b(0,4.874,z+.005,19,.274,.07,base)
	b(0,5.621,z+.003,19,1.22,.036,wall)
	b(0,6.313,z,19,.204,.238,wood)
	for d in [-1,1]:
		var x=d*5.18
		b(x,3.5,2,.16,7,12,wall)
		b(x,.84,2,.187,1.68,12,base)
		b(x,1.661,2,.239,.136,12,wood)
		b(x,.104,2,.235,.208,12,wood)
	for i in range(-5,6):
		for j in range(-4,7):
			b(i*1.15,-.055,j*1.15+.51,1.144,.11,1.144,(tile_a if (i+j)%2==0 else tile_b))

func plant(x,z,sc=1.0):
	var pot=P.group(shell,Vector3(x,0,z))
	pot.scale=Vector3.ONE*sc
	P.shadow(pot,0,0,1.091,.776)
	P.cyl(pot,Vector3(0,.303,0),.266,.606,"f08058",1.32)
	P.cyl(pot,Vector3(0,.559,0),.382,.132,"ffcb77")
	for j in 8:
		var stem=P.group(pot,Vector3(0,.56,0))
		stem.rotation.y=j*2.4
		P.ball(stem,Vector3(.213,.312+j*.038,0),Vector3(.284,.97,.183),["18977b","53c672","86d65f"][j%3]).rotation.z=-1.0+j*.13

	return pot

func doorway(x,z,txt,col="2593a5",open=false,width=1.96):
	b(x,1.835,z,width+.266,3.67,.261,W,.076)
	b(x,1.765,z+.129,width,3.53,.114,INK if open else col,.044)
	if open:
		b(x,1.652,z+.196,width-.175,3.303,.023,"497790")
		b(x,.51,z+.208,width-.181,1.02,.021,"80b4bf")
	else:
		b(x,2.58,z+.205,width*.644,.99,.098,TEAL,.065)
		b(x,2.58,z+.252,width*.597,.901,.064,"b2f2f9",.042)
		P.cross3(shell,Vector3(x,2.562,z+.31),.447,W)
		b(x-width*.341,1.37,z+.252,.091,.486,.1,GOLD,.036)
	b(x,3.946,z+.191,width*.872,.411,.138,col,.067)
	P.label3(shell,Vector3(x,3.944,z+.27),txt,.212,W)

func window(x,z,w=2.58):
	b(x,2.891,z,w,2.12,.17,W,.08)
	b(x,2.891,z+.11,w-.171,1.956,.066,"7dd8f6")
	for j in 6:
		var tx=x+(j-2.5)*(w-.2)/6.0
		b(tx,2.242,z+.17,(w-.21)/6.0,.524+j%3*.171,.047,"54b0d3" if j%2==0 else "7ac7d8")
		for k in 2:b(tx,2.253+k*.166,z+.206,.128,.087,.02,"c4fcf6")
	for j in 3:P.ball(shell,Vector3(x-.577+j*.204,3.377+(j%2)*.115,z+.176),Vector3(.472,.272,.056),W)
	P.ball(shell,Vector3(x+.502,3.366,z+.177),Vector3(.485,.485,.064),"ffe28e")
	b(x,2.862,z+.223,.072,1.938,.066,W)
	b(x,1.864,z+.244,w+.19,.141,.36,W,.041)
	b(x,3.996,z+.233,w+.248,.088,.121,TEAL,.038)
	for j in 4:
		P.cyl(shell,Vector3(x+w*.491-j*.133,2.934,z+.351),.113,2.063,"28beba" if j%2==0 else "329fa8")

func couch(x,z,sc=1.0):
	var bed=P.group(shell,Vector3(x,0,z))
	bed.scale=Vector3.ONE*sc
	for i in [-1,1]:
		for j in [-1,1]:
			P.cyl(bed,Vector3(i*1.255,.416,j*.542),.065,.83,BLUE)
	P.shadow(bed,0,0,3.905,2.021)
	P.box(bed,Vector3(0,.782,0),Vector3(3.547,.218,1.54),TEAL,.082)
	P.box(bed,Vector3(0,.977,0),Vector3(3.531,.266,1.52),W,.121)
	P.box(bed,Vector3(-.667,1.074,0),Vector3(2.06,.118,1.539),"69bbe6",.051)
	P.box(bed,Vector3(1.024,1.2,0),Vector3(.855,.197,1.172),"ffe6b7",.091)
	mark("BedAnchor",Vector3(0,1.109,0),0,bed)

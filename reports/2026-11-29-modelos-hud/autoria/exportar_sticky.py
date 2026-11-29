import bpy,bmesh,sys,os,json,math
from mathutils import Matrix,Vector
out=sys.argv[sys.argv.index('--')+1]
os.makedirs(out,exist_ok=True)
scene=bpy.context.scene
objects=[o for o in scene.objects if o.type=='MESH' and o.visible_get() and not o.hide_render]
deps=bpy.context.evaluated_depsgraph_get()
copies=[]
for o in objects:
    me=bpy.data.meshes.new_from_object(o.evaluated_get(deps),depsgraph=deps)
    # Pecas centrais (cinto e ziper) acompanham o tronco, mesmo abaixo do quadril.
    region=0
    if o.name in ['Sphere','Torus','Cone','Cone.001','Cone.002','Cube','Cube.001','Cube.002','Cube.003']:region=1
    elif o.name in ['Cube.008','Cube.009','Cube.010','Cube.011','Cube.012','Cube.013','Sphere.001','Cube.014','Cube.015','Cube.016','Sphere.002','Cube.023','Cube.024']:region=2
    attr=me.attributes.new('ExportRegion','INT','FACE')
    for poly in me.polygons:attr.data[poly.index].value=region
    c=bpy.data.objects.new(o.name+'_export',me);scene.collection.objects.link(c)
    me.transform(o.matrix_world); copies.append(c)
for o in list(scene.objects):
    if o not in copies: bpy.data.objects.remove(o,do_unlink=True)
bpy.ops.object.select_all(action='DESELECT')
for c in copies:c.select_set(True)
bpy.context.view_layer.objects.active=copies[0];bpy.ops.object.join(); obj=bpy.context.object
obj.name='StickyFingers_Bake'
# Recorta as malhas rígidas nos eixos das articulações antes de gerar UVs.
bm=bmesh.new();bm.from_mesh(obj.data)
for z in [1.2,2.15,3.15,4.22]:
    bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),dist=0.00001,plane_co=(0,0,z),plane_no=(0,0,1),clear_inner=False,clear_outer=False)
bm.to_mesh(obj.data);bm.free()
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=0.006)
bpy.ops.object.mode_set(mode='OBJECT')
# Atlas único para preservar cores e padrões procedurais. Os originais ficam intactos.
scene.render.engine='CYCLES';scene.cycles.samples=8
scene.render.bake.use_clear=True;scene.render.bake.margin=8
maps={}
for kind in ['NORMAL','ROUGHNESS','EMIT']:
    img=bpy.data.images.new('Sticky_'+kind,width=2048,height=2048,alpha=False)
    if kind!='EMIT':img.colorspace_settings.name='Non-Color'
    for mat in obj.data.materials:
        mat.use_nodes=True
        nt=mat.node_tree
        node=nt.nodes.new('ShaderNodeTexImage');node.image=img;nt.nodes.active=node
        if kind=='EMIT':
            bs=next((n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'),None)
            output=next(n for n in nt.nodes if n.type=='OUTPUT_MATERIAL')
            em=nt.nodes.new('ShaderNodeEmission')
            if bs:
                col=bs.inputs['Base Color']
                if col.is_linked:nt.links.new(col.links[0].from_socket,em.inputs['Color'])
                else:em.inputs['Color'].default_value=col.default_value
            nt.links.new(em.outputs[0],output.inputs['Surface'])
    bpy.ops.object.bake(type=kind)
    img.filepath_raw=os.path.join(out,'Sticky_'+kind+'.png');img.file_format='PNG';img.save()
    maps[kind]=img
    print('BAKED',kind,flush=True)
mat=bpy.data.materials.new('Sticky_Atlas_2048');mat.use_nodes=True
nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF')
for kind,socket in [('EMIT','Base Color'),('ROUGHNESS','Roughness')]:
    n=nt.nodes.new('ShaderNodeTexImage');n.image=maps[kind];nt.links.new(n.outputs['Color'],bs.inputs[socket])
n=nt.nodes.new('ShaderNodeTexImage');n.image=maps['NORMAL'];normal=nt.nodes.new('ShaderNodeNormalMap');nt.links.new(n.outputs['Color'],normal.inputs['Color']);nt.links.new(normal.outputs['Normal'],bs.inputs['Normal'])
obj.data.materials.clear();obj.data.materials.append(mat)
for p in obj.data.polygons:p.material_index=0
groups={}
def group(center,region):
    if region==1:return 'Head'
    if region==2:return 'Torso'
    x,y,z=center;y+=0.11
    if z>=4.22:return 'Head'
    if z>=2.15 and abs(y)>1.075:
        return ('Left' if y>0 else 'Right')+('UpperArm' if z>=3.15 else 'LowerArm')
    if z<2.15:return ('Left' if y>0 else 'Right')+('UpperLeg' if z>=1.2 else 'LowerLeg')
    return 'Torso'
for p in obj.data.polygons:groups.setdefault(group(p.center,obj.data.attributes['ExportRegion'].data[p.index].value),[]).append(p.index)
# Converter +X de frente para -Z no Roblox; glTF fará Z-up -> Y-up.
transform=Matrix.Rotation(math.pi/2,4,'Z')@Matrix.Translation(Vector((0.3,0.11,-0.18)))
manifest=[]
for name,inds in groups.items():
    new=obj.copy();new.data=obj.data.copy();scene.collection.objects.link(new);new.name='SF_'+name
    bm=bmesh.new();bm.from_mesh(new.data);bm.faces.ensure_lookup_table()
    keep=set(inds);bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.index not in keep],context='FACES')
    bm.to_mesh(new.data);bm.free();new.data.transform(transform)
    new.data.calc_loop_triangles()
    assert len(new.data.loop_triangles)<20000,(name,len(new.data.loop_triangles))
    manifest.append({'name':new.name,'triangles':len(new.data.loop_triangles)})
bpy.data.objects.remove(obj,do_unlink=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(out,'Sticky-Fingers.glb'),export_format='GLB',use_selection=True,export_materials='EXPORT',export_yup=True)
pts=[o.matrix_world@v.co for o in scene.objects if o.type=='MESH' for v in o.data.vertices]
report={'parts':manifest,'size_authored_studs':[max(p[i] for p in pts)-min(p[i] for p in pts) for i in range(3)],'front':'Source +X becomes Roblox -Z','source':bpy.data.filepath,'maps':['Sticky_EMIT.png','Sticky_NORMAL.png','Sticky_ROUGHNESS.png']}
with open(os.path.join(out,'Sticky-export.json'),'w',encoding='utf8') as f:json.dump(report,f,indent=2)
print('EXPORT_DONE',report,flush=True)


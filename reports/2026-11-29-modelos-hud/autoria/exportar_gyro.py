import bpy,sys,os,math,json,bmesh
from mathutils import Matrix,Vector
out=sys.argv[sys.argv.index('--')+1];os.makedirs(out,exist_ok=True)
scene=bpy.context.scene;deps=bpy.context.evaluated_depsgraph_get()
source=[o for o in scene.objects if o.type=='MESH' and o.visible_get() and not o.hide_render and o.name!='robloxdefaultavatar']
copies=[]
for o in source:
    mesh=bpy.data.meshes.new_from_object(o.evaluated_get(deps),depsgraph=deps)
    mesh.transform(o.matrix_world)
    c=bpy.data.objects.new(o.name,mesh);scene.collection.objects.link(c);copies.append(c)
for o in list(scene.objects):
    if o not in copies:bpy.data.objects.remove(o,do_unlink=True)
bpy.ops.object.select_all(action='DESELECT')
for o in copies:o.select_set(True)
bpy.context.view_layer.objects.active=copies[0];bpy.ops.object.join();obj=bpy.context.object;obj.name='Gyro_Acessorios'
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(72),island_margin=.003)
bpy.ops.object.mode_set(mode='OBJECT')
scene.render.engine='CYCLES';scene.cycles.samples=4;scene.render.bake.margin=6
maps={}
for kind in ['NORMAL','ROUGHNESS','EMIT']:
    img=bpy.data.images.new('Gyro_'+kind,width=2048,height=2048,alpha=False)
    if kind!='EMIT':img.colorspace_settings.name='Non-Color'
    for mat in obj.data.materials:
        if mat is None:continue
        mat.use_nodes=True;nt=mat.node_tree
        n=nt.nodes.new('ShaderNodeTexImage');n.image=img;nt.nodes.active=n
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
    img.filepath_raw=os.path.join(out,'Gyro_'+kind+'.png');img.file_format='PNG';img.save();maps[kind]=img
    print('BAKED',kind,flush=True)
mat=bpy.data.materials.new('Gyro_Atlas_2048');mat.use_nodes=True
nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF')
for kind,socket in [('EMIT','Base Color'),('ROUGHNESS','Roughness')]:
    n=nt.nodes.new('ShaderNodeTexImage');n.image=maps[kind];nt.links.new(n.outputs['Color'],bs.inputs[socket])
n=nt.nodes.new('ShaderNodeTexImage');n.image=maps['NORMAL'];nm=nt.nodes.new('ShaderNodeNormalMap');nt.links.new(n.outputs['Color'],nm.inputs['Color']);nt.links.new(nm.outputs['Normal'],bs.inputs['Normal'])
obj.data.materials.clear();obj.data.materials.append(mat)
for f in obj.data.polygons:f.material_index=0
# Divide espacialmente em partes <=19000 triangulos; nenhuma reducao de faces.
def split_groups(faces):
    tris=sum(max(0,len(f.vertices)-2) for f in faces)
    if tris<=19000:return [faces]
    centers=[f.center for f in faces]
    axis=max(range(3),key=lambda i:max(p[i] for p in centers)-min(p[i] for p in centers))
    faces=sorted(faces,key=lambda f:f.center[axis]);half=len(faces)//2
    return split_groups(faces[:half])+split_groups(faces[half:])
groups=split_groups(list(obj.data.polygons))
transform=Matrix.Rotation(math.pi/2,4,'Z')@Matrix.Translation(Vector((.0124,.0611,-1.947)))
manifest=[]
for i,faces in enumerate(groups):
    c=obj.copy();c.data=obj.data.copy();scene.collection.objects.link(c);c.name='Gyro_Part_'+str(i+1).zfill(2);c.data.name=c.name
    keep={f.index for f in faces};bm=bmesh.new();bm.from_mesh(c.data);bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.index not in keep],context='FACES')
    bm.to_mesh(c.data);bm.free();c.data.transform(transform);c.data.calc_loop_triangles()
    assert len(c.data.loop_triangles)<=19000
    manifest.append({'name':c.name,'triangles':len(c.data.loop_triangles)})
bpy.data.objects.remove(obj,do_unlink=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(out,'Gyro-Spin.glb'),export_format='GLB',use_selection=True,export_yup=True)
report={'parts':manifest,'triangles':sum(p['triangles'] for p in manifest),'source':bpy.data.filepath,'avatarExcluded':True,'anchor':'belt center, +X source faces Roblox -Z','simplified':False}
with open(os.path.join(out,'Gyro-export.json'),'w',encoding='utf8') as f:json.dump(report,f,indent=2)
print('EXPORT_DONE',report,flush=True)

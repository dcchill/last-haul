import fs from 'node:fs';
import {createRequire} from 'node:module';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {dequantize, flatten, prune, clearNodeTransform} from '@gltf-transform/functions';
import {MeshoptDecoder} from 'meshoptimizer';
import {PNG} from 'pngjs';

const folder='node_modules/@loaders.gl/textures/dist/libs/basis_transcoder';
const require=createRequire(import.meta.url);
// The loader distributes Emscripten CommonJS glue in an ES module package.
fs.copyFileSync(folder+'.js', '.basis_transcoder.cjs');
const makeBasis=require('./.basis_transcoder.cjs');
const basis=await makeBasis({wasmBinary:fs.readFileSync(folder+'.wasm')});
basis.initializeBasis();
await MeshoptDecoder.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
for (const file of process.argv.slice(2)){
 const doc=await io.read(file);
 const root=doc.getRoot();
 for(const tex of root.listTextures()){
  const k=new basis.KTX2File(tex.getImage());
  if(!k.startTranscoding()) throw Error(file);
  const width=k.getWidth(),height=k.getHeight();
  const data=Buffer.alloc(width*height*4);
  if(!k.transcodeImage(data,0,0,0,13,0,-1,-1))throw Error(file);
  k.close();k.delete();
  tex.setMimeType('image/png').setImage(PNG.sync.write({width,height,data}));
 }
 for(const e of root.listExtensionsUsed()) if (['KHR_texture_basisu','EXT_meshopt_compression'].includes(e.extensionName))e.dispose();
 await doc.transform(dequantize(),flatten());
 for(const node of root.listNodes()){
  const mesh=node.getMesh();
  if(!mesh)continue;
  if(mesh.listParents().filter(parent=>parent.propertyType==="Node").length>1){
   const copy=doc.createMesh(node.getName());
   for(const prim of mesh.listPrimitives())copy.addPrimitive(prim.clone());
   node.setMesh(copy);
  }
  clearNodeTransform(node);
 }
 await doc.transform(prune());
 await io.write(file.replace('.glb','-plain.glb'),doc);
}

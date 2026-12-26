// Narrow offline packager for this project's existing Roblox binary template.
// Only named CTT script sources and the temporary lineup's parent are updated.
// No external dependencies. Requires Node.js with Zstandard support.
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {zstdCompressSync as compress, zstdDecompressSync as decompress} from 'node:zlib';
import assert from 'node:assert/strict';
import crypto from 'node:crypto';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
process.chdir(root);
const utf8=b=>b.toString('utf8');
function u32(n){const b=Buffer.alloc(4); b.writeUInt32LE(n); return b;}
function packString(b){return Buffer.concat([u32(b.length),b]);}
function str(b,pos){let end=pos+4+b.readUInt32LE(pos); assert(end<=b.length,'Truncated string');return [b.subarray(pos+4,end),end];}
function refs(b,n,offset){
  let last=0, arr=[];
  for(let i=0;i<n;i++){
    let v=0;
    for(let j=0;j<4;j++) v=(v<<8)|b[offset+i+j*n];
    last+=(v>>>1)^-(v&1);arr.push(last);
  }
  return arr;
}
function packRefs(arr){
  const b=Buffer.alloc(arr.length*4);let last=0;
  arr.forEach((ref,i)=>{
    const delta=ref-last;last=ref;
    const value=(delta<<1)^(delta>>31);
    for(let k=0;k<4;k++) b[i+k*arr.length]=value>>>(24-8*k);
  });
  return b;
}
function open(file){
  const source=fs.readFileSync(file), head=source.subarray(0,32);
  assert.equal(utf8(head.subarray(0,8)),'<roblox!');
  const objects=new Map(), classes=new Map(), chunks=[], names=new Map();
  let pos=32,parent=null;
  while(pos<source.length){
    const raw=source.subarray(pos,pos+16);
    const kind=utf8(raw.subarray(0,4)),compressed=raw.readUInt32LE(4),size=raw.readUInt32LE(8);
    pos+=16;
    const body=source.subarray(pos,pos+(compressed||size));
    pos+=body.length;
    const data=compressed?decompress(body):body;
    assert.equal(data.length,size);
    const chunk={kind,raw,body,data};chunks.push(chunk);
    if(kind==='INST'){
      const num=data.readUInt32LE(0);
      const [type,p]=str(data,4);
      const count=data.readUInt32LE(p+1), ids=refs(data,count,p+5);
      classes.set(num,ids);
      for(const id of ids) { assert(!objects.has(id)); objects.set(id,{id,type:utf8(type)}); }
    }
    if(kind==='PROP'){
      const ids=classes.get(data.readUInt32LE(0));
      const [key,at]=str(data,4), prop=utf8(key);
      if(!['Name','Source'].includes(prop)) continue;
      assert.equal(data[at],1,'Unexpected string format');
      chunk.prefix=data.subarray(0,at+1);chunk.values=[]; chunk.prop=prop;chunk.ids=ids;
      let p=at+1;
      for(const id of ids){
        const [value,next]=str(data,p);p=next;
        objects.get(id)[prop]=utf8(value);
        chunk.values.push(value);
      }
      assert.equal(p,data.length);
    }
    if(kind==='PRNT'){
      assert.equal(data[0],0);
      const count=data.readUInt32LE(1);
      assert.equal(data.length,count*8+5);
      const ids=refs(data,count,5), to=refs(data,count,5+4*count);
      assert(packRefs(ids).equals(data.subarray(5,5+4*count)));
      assert(packRefs(to).equals(data.subarray(5+4*count)));
      parent={chunk,ids,to};
      for(const [i,id] of ids.entries()){
        const obj=objects.get(id);
        assert(obj&&obj.parent===undefined);
        obj.parent=to[i];
      }
    }
  }
  assert.equal(classes.size,head.readUInt32LE(16));
  assert.equal(objects.size,head.readUInt32LE(20));
  assert(parent&&parent.ids.length===objects.size);
  for(const o of objects.values()){
    const arr=[o.Name];let v=o;
    while(v.parent!==-1){
      v=objects.get(v.parent);
      assert(v&&v!==o&&arr.length<300,'bad hierarchy');arr.unshift(v.Name);
    }
    o.path=arr.join('.');
    if(names.has(o.path)) names.set(o.path,null);else names.set(o.path,o);
  }
  return {chunks,objects,head,parent,names};
}
function normalized(s){return s.replace(/\r/g,'').replace(/^\ufeff/,'');}
const roots={shared:'ReplicatedStorage.CTT',server:'ServerScriptService.CTTServer',client:'StarterPlayer.StarterPlayerScripts.CTTClient'};
function listScripts(){
  const scripts=new Map();
  for(const [dir,base] of Object.entries(roots)){
    for(const file of fs.readdirSync('src/'+dir).filter(n=>n.endsWith('.luau'))){
      const name=base+'.'+file.split('.')[0];
      const type=file.endsWith('.client.luau')?'LocalScript':file.endsWith('.server.luau')?'Script':'ModuleScript';
      const src=normalized(fs.readFileSync('src/'+dir+'/'+file,'utf8'));
      assert(!scripts.has(name)&&src.startsWith('--!strict')&&!src.includes('\uFFFD'));
      scripts.set(name,{type,src});
    }
  }
  return scripts;
}
const hash=buf=>crypto.createHash('sha256').update(buf).digest('hex');
const flags=process.argv.slice(2);
const tour=flags.includes('--tour');
const test=flags.includes('--multiplayer-test');
const [file='CTT.rbxl',dest]=flags.filter(arg=>arg!=='--tour' && arg!=='--multiplayer-test');
if(test){
  assert(!tour, 'Use a normal profile for the multiplayer test');
  assert(/\.studio-test\.rbxl$/i.test(dest||file),'Use a separate .studio-test.rbxl filename');
}
if(tour && dest)assert(/All-Eras/i.test(path.basename(dest)),'Choose a named All-Eras playtest output');
const tree=open(file);
const scripts=listScripts(),changes=[];
if(tour){
  const entry=scripts.get('ServerScriptService.CTTServer.Collection');
  const block=normalized(fs.readFileSync('tools/TourProfile.luau','utf8')).trimEnd();
  const marker='\tB.resetDaily(p,now)\n\treturn p';
  assert.equal(entry.src.split(marker).length,2,'Missing new-profile insertion point');
  assert(block.includes('if game:GetService("RunService"):IsStudio() then'));
  entry.src=entry.src.replace(marker,()=>['\tB.resetDaily(p,now)',...block.split('\n').map(line=>'\t'+line),'\treturn p'].join('\n'));
}
if(test){
  for(const side of ['client','server']){
    const driver=normalized(fs.readFileSync('tools/Multiplayer.'+side+'.luau','utf8')).trimEnd();
    assert(driver.includes('RunService:IsStudio()'));
    scripts.get(roots[side]+'.Main').src+='\n\n'+driver+'\n';
  }
}
const stats={tour,test,count:tree.objects.size,modules:scripts.size,scripts:[],preview:tree.names.has("Workspace.CTT_Preview")};
for(const [name,{type,src}] of scripts){
  const obj=tree.names.get(name);
  assert(obj&&obj.type===type,'Missing or duplicate script: '+name);
  if(normalized(obj.Source)!==src)changes.push({name,old:obj.Source.length,new:src.length});
  stats.scripts.push({name,source:src.length});
}
console.log(JSON.stringify({file,...stats,scripts:undefined,changes}));
if(dest){
  assert.notEqual(path.resolve(file),path.resolve(dest));
  assert(dest.endsWith('.rbxl')&&!fs.existsSync(dest+'.lock')&&!fs.existsSync(dest),'Use a fresh output filename');
  const {parent,objects,chunks}=tree;
  const preview=tree.names.get("Workspace.CTT_Preview");
  if(preview){
    const storage=tree.names.get('ServerStorage.CTTOriginals');
    assert(preview.type==='Folder'&&storage?.type==='Folder');
    const i=parent.ids.indexOf(preview.id);
    assert(i>=0);
    parent.to[i]=storage.id;
    parent.chunk.replace=Buffer.concat([parent.chunk.data.subarray(0,5+4*parent.ids.length),packRefs(parent.to)]);
  }
  for(const c of chunks){
    if(c.prop!=='Source')continue;
    const changed=c.ids.map((id,i)=>{
      const script=scripts.get(objects.get(id).path);
      return packString(script?Buffer.from(script.src,'utf8'):c.values[i]);
    });
    const updated=Buffer.concat([c.prefix,...changed]);
    if(!updated.equals(c.data)) c.replace=updated;
  }
  const out=[tree.head];
  for(const chunk of chunks){
    if(!chunk.replace){out.push(chunk.raw,chunk.body);continue;}
    const body=compress(chunk.replace),raw=Buffer.from(chunk.raw);
    raw.writeUInt32LE(body.length,4);raw.writeUInt32LE(chunk.replace.length,8);out.push(raw,body);
  }
  const saved=Buffer.concat(out);
  fs.mkdirSync(path.dirname(dest),{recursive:true});
  fs.writeFileSync(dest,saved,{flag:'wx'});
  const result=open(dest);
  assert(!result.names.has('Workspace.CTT_Preview'));
  assert.equal(objects.size,result.objects.size);
  for(const [name,{src}] of scripts) assert.equal(result.names.get(name).Source,src,name);
  for(const [id,obj] of objects){
    const after=result.objects.get(id);
    assert.equal(after.Name,obj.Name);
    if(id!==preview?.id) assert.equal(after.parent,obj.parent);
    if(!scripts.has(obj.path)) assert.equal(after.Source,obj.Source);
  }
  for(const [idx,c] of chunks.entries()) if(!c.replace)assert(c.body.equals(result.chunks[idx].body));
  console.log({output:dest,size:saved.length,sha256:hash(saved),verifiedSources:scripts.size});
}

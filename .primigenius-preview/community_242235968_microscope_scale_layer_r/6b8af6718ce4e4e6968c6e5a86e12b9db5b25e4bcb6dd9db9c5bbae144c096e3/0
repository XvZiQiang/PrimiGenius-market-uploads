'use strict';
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const code=fs.readFileSync(path.join(__dirname,'../embedded-bridge.js'),'utf8');
const {id}=require('../config.json');
async function test(hasSvg){
  const calls=[];
  const host={pickFiles:async options=>options,config:async()=>({paths:{outputsDir:'C:/results',pluginDir:'C:/plugins/'+id}})};
  const window={PrimiGeniusWebAppBridge:host};
  const document={createElement:()=>({}),head:{append(s){assert.equal(s.src,'/plugin-webapp-api/'+id+'/bridge/client.js');s.onload()}}};
  const fetch=async (url,options)=>{
    const body=options.body&&JSON.parse(options.body);
    calls.push({url,body});
    const reply=url==='/r/list-packages'?{packages:hasSvg?[{package:'svglite'}]:[]}:
      url.startsWith('/r/serve-file')?{r:'4.6.1',count:2}:{status:'success',outDir:body.outDir};
    return {ok:true,json:async()=>reply};
  };
  vm.runInNewContext(code,{window,document,location:{pathname:'/plugin-webapp/'+id+'/index.html'},fetch,TextEncoder,crypto:require('node:crypto').webcrypto});
  const client=await window.ScaleLayerEmbedded.connect();
  assert.equal(await client.pickFiles('a'),'a');
  const p={example:'C:/sample/1.jpg',input_dir:'C:/输入 图片',output_dir:'C:/结果',replacement_label:'1000 μm'};
  await client.runTask('scale_layer',{...p,op:'preview'});
  assert.equal(calls[1].url,hasSvg?'/r/run-script':'/run-plugin');
  assert.equal(calls[1].body.params.example,p.example);
  assert.equal(calls[1].body.params.input_dir,undefined);
  assert.equal(calls[3].url,'/remove-dir');
  assert.match(calls[3].body.path,/^C:\/results\/\.scale-layer\/[a-f0-9]{32}$/);
  const result=await client.runTask('scale_layer',{...p,op:'run'});
  assert.equal(result.output_dir,p.output_dir);
  assert.equal(calls[4].url,'/run-plugin');
  const save=calls[4].body;
  assert.equal(save.outDir,p.output_dir);
  assert.equal(save.params.input_dir,p.input_dir);
  const options=JSON.parse(Buffer.from(save.params.payload,'hex'));
  assert.equal(options.replacement_label,p.replacement_label);
  assert.equal(options.example,undefined);
  assert.equal(calls.length,6);
  for(const output_dir of ['C:\\输入 图片','C:/输入 图片/sub','c:/SAMPLE','C:/a/../sample','C:/']){
    await assert.rejects(client.runTask('scale_layer',{...p,op:'run',output_dir}));
  }
  assert.equal(calls.length,6);
}
Promise.all([test(true),test(false)]).catch(e=>{console.error(e);process.exitCode=1;});

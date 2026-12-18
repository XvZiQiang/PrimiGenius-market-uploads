'use strict';


const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const {id:pluginId}=require('../config.json');
const root=path.resolve(__dirname,'..');
const hostCode=fs.readFileSync(path.join(__dirname,'language-host.js'),'utf8');
const sourceSvg='<svg xmlns="http://www.w3.org/2000/svg" width="640" height="480"><rect width="640" height="480" fill="#687785"/><circle cx="200" cy="200" r="50" fill="#37434f"/><path d="M450 425h140m-140-8v16m140-16v16" stroke="white" stroke-width="4"/><text x="485" y="413" fill="white">2000 μm</text></svg>';
const layerSvg='<svg xmlns="http://www.w3.org/2000/svg" width="180" height="50"><text x="55" y="20" fill="white">1000 μm</text><path d="M10 35h160m-160-8v16m160-16v16" stroke="white" stroke-width="4"/></svg>';
const dataUrl=svg=>'data:image/svg+xml;base64,'+Buffer.from(svg).toString('base64');
let releaseHealth,healthReady=false,failHealth=false;
const healthGate=new Promise(resolve=>{releaseHealth=()=>{healthReady=true;resolve();};});
const requests=[];
function send(res,data,type='application/json',code=200){res.writeHead(code,{'Content-Type':type+';charset=utf-8','Cache-Control':'no-store'});res.end(typeof data==='string'?data:JSON.stringify(data));}
const pluginServer=http.createServer(async(req,res)=>{
  try{
    const url=new URL(req.url,'http://127.0.0.1');
if(url.pathname.endsWith('/bridge/client.js'))return send(res,"window.PrimiGeniusWebAppBridge={config:async()=>({paths:{pluginDir:'C:/plugins/test',outputsDir:'C:/results'}}),pickFiles:async()=>{window.fixturePickerCalls=(window.fixturePickerCalls||0)+1;return {canceled:true,filePaths:[]};}};",'text/javascript');
    if(url.pathname==='/r/list-packages')return send(res,{packages:[{package:'svglite'}]});
    if(url.pathname==='/remove-dir'||url.pathname==='/check-podman')return send(res,{status:'success'});
    if(url.pathname==='/r/run-script'||url.pathname==='/run-plugin'){
      const chunks=[];for await(const chunk of req)chunks.push(chunk);
      const body=JSON.parse(Buffer.concat(chunks));
      const p=JSON.parse(Buffer.from(body.params.payload,'hex'));
      requests.push(p);
      if(p.op==='health'&&!healthReady)await healthGate;
      if(p.op==='health'&&failHealth)return send(res,{status:'failed',message:'R container engine is unavailable'});
      return send(res,{status:'success',outDir:body.outDir});
    }
    if(url.pathname==='/r/serve-file'){
      const p=requests.find(v=>url.searchParams.get('path').includes(v.job));
      if(p.op==='health')return send(res,{r:'4.6.1'});
      if(p.op==='inspect')return send(res,{status:'success',width:640,height:480,mode:'RGB',preview:dataUrl(sourceSvg)});
      if(p.op==='view')return send(res,{status:'success',rect:p.view,preview:dataUrl(sourceSvg)});
      if(p.op==='preview')return send(res,{status:'success',layer:dataUrl(layerSvg),preview:dataUrl(sourceSvg),layer_size:[180,50],scale:p.new_scale_bar?{label:p.target_reading+' μm',foreground:[255,255,255],mode:'new_scale_bar',ratio:p.target_reading/p.source_reading}:p.replace_label?{label:p.replacement_label,foreground:[255,255,255],mode:'replace_label'}:{label:null,foreground:[255,255,255],mode:'copy'}});
      return send(res,{status:'success',count:1,output_dir:p.output_dir});
    }
    const name=path.posix.basename(url.pathname);
    if(!['index.html','app.js','viewport.js','style.css','host-language.js','embedded-bridge.js'].includes(name))return send(res,'Not found','text/plain',404);
    send(res,fs.readFileSync(path.join(root,name),'utf8'),name.endsWith('.js')?'text/javascript':name.endsWith('.css')?'text/css':'text/html');
  }catch(error){send(res,{status:'error',message:error.message},'application/json',500);}
});
const listen=server=>new Promise(resolve=>server.listen(0,'127.0.0.1',()=>resolve(server.address().port)));
const close=server=>new Promise(resolve=>{server.close(resolve);server.closeAllConnections?.();});

module.exports=async function checkLanguage(browser){
  let hostServer;
  try{
    const pluginPort=await listen(pluginServer),pluginUrl=`http://127.0.0.1:${pluginPort}/plugin-webapp/${pluginId}/index.html`;
    hostServer=http.createServer((_req,res)=>send(res,`<!doctype html><button id="english">English</button><button id="chinese">中文</button><h2 id="title">Microscope Scale Layer</h2><iframe class="webapp-iframe" src="${pluginUrl}" style="width:1200px;height:760px;border:0"></iframe><script>let currentLang='en';${hostCode}\nfunction updateLanguage(lang){currentLang=lang;broadcastWebappLanguage();document.querySelector('#title').textContent=lang==='zh'?'显微图像比例尺图层':'Microscope Scale Layer';}document.querySelector('#english').onclick=()=>updateLanguage('en');document.querySelector('#chinese').onclick=()=>updateLanguage('zh');bindWebappLanguage(document.querySelector('iframe'));</script>`,'text/html'));
    const port=await listen(hostServer);

    const page=await browser.newPage({viewport:{width:1380,height:1000}});const errors=[];page.on('pageerror',error=>errors.push(error.message));
    await page.goto(`http://127.0.0.1:${port}/host.html`,{waitUntil:'domcontentloaded'});


    let app=page.frames().find(item=>item.url()===pluginUrl);
    if(!app){await page.waitForSelector('iframe');for(let i=0;i<50&&!app;i++){app=page.frames().find(item=>item.url()===pluginUrl);if(!app)await new Promise(resolve=>setTimeout(resolve,20));}}
    assert.ok(app,'plugin fixture frame was not created');
    await app.locator('#example').waitFor();
    assert.equal(await app.locator('#example').getAttribute('placeholder'),'Select an image with text and a scale bar');
    await page.click('#chinese');
    await app.waitForFunction(()=>document.querySelector('#example').placeholder==='选择带文字和尺线的图片');
    assert.equal(healthReady,false,'language must work during startup');
    await app.click('[data-pick="example"]');assert.equal(await app.evaluate(()=>window.fixturePickerCalls),1,'file picker must work while runtime initialization is pending');
    releaseHealth();await app.waitForFunction(()=>document.querySelector('#status').textContent==='请选择示例图片。');
    assert.equal(await app.evaluate(()=>{try{void parent.primigeniusRuntimeUI;return false;}catch(_){return true;}}),true,'fixture must enforce real cross-origin isolation');

    await app.fill('#example','C:/fixtures/示例.png');await app.click('#load');
    await app.waitForFunction(()=>document.querySelector('#imageInfo').textContent==='640 × 480 px');
    await app.fill('#input_dir','C:/输入 图片');await app.fill('#output_dir','C:/输出 图片');
    await app.check('#replace_label');await app.fill('#replacement_label','1000 μm');await app.locator('#replacement_label').press('Tab');
    const box=await app.locator('#viewer').boundingBox();
    await page.mouse.move(box.x+box.width*.55,box.y+box.height*.7);await page.mouse.down();
    await page.mouse.move(box.x+box.width*.85,box.y+box.height*.88,{steps:6});await page.mouse.up();
    await app.locator('#layer').waitFor({state:'visible'});
    await app.locator('#viewer').hover();await page.mouse.wheel(0,-300);await app.waitForFunction(()=>view.zoom>1);
    await app.evaluate(()=>{window.fixtureMountId='keep-this-document';});
    const snapshot=()=>app.evaluate(()=>({mount:window.fixtureMountId,example:document.querySelector('#example').value,input:document.querySelector('#input_dir').value,output:document.querySelector('#output_dir').value,label:document.querySelector('#replacement_label').value,selected:document.querySelector('#replace_label').checked,roi:[...roi],zoom:view.zoom,layer:document.querySelector('#layer').src}));
    const before=await snapshot();
    await page.click('#english');await app.waitForFunction(()=>document.querySelector('#run').textContent==='Save to folder');
    assert.equal(await app.locator('#output_dir').getAttribute('placeholder'),'Keep file names; sources stay untouched');
    assert.equal(await app.locator('#status').textContent(),'The original bar is kept; the whole label was drawn again.');
    assert.deepEqual(await snapshot(),before,'translation must preserve image/ROI/values/preview/document');
    await page.click('#chinese');await app.waitForFunction(()=>document.querySelector('#run').textContent==='保存到目录');
    assert.equal(await app.locator('#status').textContent(),'原尺线已保留；整段文字已替换。');
    assert.equal(await app.locator('#language').getAttribute('aria-label'),'界面语言');
    assert.deepEqual(await snapshot(),before);

    await app.evaluate(()=>window.postMessage({type:'primigenius:webapp:language',pluginId:location.pathname.split('/')[2],lang:'en'},'*'));
    await page.evaluate(origin=>document.querySelector('iframe').contentWindow.postMessage({type:'primigenius:webapp:language',pluginId:'another',lang:'en'},origin),new URL(pluginUrl).origin);
    assert.equal(await app.locator('#run').textContent(),'保存到目录');

    await app.check('#new_scale_bar');await app.fill('#source_reading','2000');await app.fill('#target_reading','1000');await app.locator('#target_reading').press('Tab');
    await app.waitForFunction(()=>document.querySelector('#status').textContent.includes('0.5'));
    await page.click('#english');await app.waitForFunction(()=>document.querySelector('#status').textContent.includes('The new bar is 0.5'));
    assert.equal(await app.inputValue('#source_reading'),'2000');assert.equal(await app.inputValue('#target_reading'),'1000');
    await app.click('#preview');await app.waitForFunction(()=>document.querySelector('#status').textContent.includes('The new bar is 0.5'));
    await app.fill('#target_reading','0');await app.locator('#target_reading').press('Tab');
    await app.waitForFunction(()=>document.querySelector('#status').textContent.startsWith('Enter positive source'));
    await page.click('#chinese');await app.waitForFunction(()=>document.querySelector('#status').textContent.startsWith('请填写大于0'));
    assert.equal(await app.inputValue('#target_reading'),'0');

    await page.evaluate(url=>{const frame=document.createElement('iframe');frame.className='webapp-iframe';frame.src=url;document.body.append(frame);bindWebappLanguage(frame);},pluginUrl);
    await page.waitForFunction(()=>document.querySelectorAll('iframe').length===2);
    let second;for(let i=0;i<50&&!second;i++){second=page.frames().filter(item=>item.url()===pluginUrl)[1];if(!second)await new Promise(resolve=>setTimeout(resolve,20));}
    await second.waitForFunction(()=>document.querySelector('#run')?.textContent==='保存到目录');
    await page.click('#english');await Promise.all([app,second].map(item=>item.waitForFunction(()=>document.querySelector('#run').textContent==='Save to folder')));

    failHealth=true;
    await page.evaluate(url=>{const frame=document.createElement('iframe');frame.className='webapp-iframe';frame.src=url;document.body.append(frame);bindWebappLanguage(frame);},pluginUrl);
    let broken;for(let i=0;i<50&&!broken;i++){broken=page.frames().filter(item=>item.url()===pluginUrl)[2];if(!broken)await new Promise(resolve=>setTimeout(resolve,20));}
    await broken.waitForFunction(()=>document.querySelector('#status')?.classList.contains('error'));
    await page.click('#chinese');await broken.waitForFunction(()=>document.querySelector('#status').textContent.startsWith('无法启动 R'));
    await page.click('#english');await broken.waitForFunction(()=>document.querySelector('#status').textContent.startsWith('The R environment is unavailable'));
    assert.equal(errors.length,0,errors.join('\n'));assert.ok(requests.some(p=>p.op==='preview'&&p.lang==='zh'));assert.ok(requests.some(p=>p.op==='preview'&&p.lang==='en'));
  }finally{releaseHealth();if(hostServer)await close(hostServer);await close(pluginServer);}
};

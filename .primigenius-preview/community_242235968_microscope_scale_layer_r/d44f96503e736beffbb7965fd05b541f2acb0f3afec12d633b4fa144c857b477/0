'use strict';
const $=id=>document.getElementById(id);
const viewer=$('viewer'),canvas=$('canvas'),ctx=canvas.getContext('2d'),view=new ImageViewport();
let bridge,sourceImage,nativeSize,roi=null,tile=null,busy=false,panMode=false,spaceHeld=false,drag=null;
let runtimeState='starting',startupError=null;
let loadId=0,previewTimer,detailTimer,detailVersion=0,pendingPreview=false,lastKey=null;

const DEFAULT_LANG='en';
const I18N={
  en:{
    appTitle:'Scale Layer',languageLabel:'Language',canvasAria:'Example image canvas',layerAlt:'Transparent text and scale bar',
    labelExample:'Example image',placeholderExample:'Select an image with text and a scale bar',
    btnSelect:'Select',btnLoad:'Load',loadTitle:'Load the typed image path',
    labelInput:'Input folder',placeholderInput:'Images with the same size and magnification',
    labelOutput:'Output folder',placeholderOutput:'Keep file names; sources stay untouched',
    imageInfo:'After loading, select the text and the full bar on the right.',
    optReplaceLabel:'Use new text, keep the original bar',
    labelText:'Text to show',placeholderText:'e.g. 1000 μm',
    labelHint:'You may select only the bar and its ends. The bar length is kept; enter the label for your calibration.',
    optNewBar:'Use new text and a new bar',
    labelSource:'Source reading (μm)',labelTarget:'Output reading (μm)',placeholderSource:'e.g. 2000',
    newBarHint:'For example 2000 → 1000 halves the bar. Select only the full bar and its ends; text and line width keep their size.',
    outputSettings:'Output settings',optOverwrite:'Replace existing files with the same name',
    statusConnecting:'Preparing R… First use may take a minute.',btnPreview:'Re-extract',btnRun:'Save to folder',
    selectionNone:'No selection',selectionSize:'{w} × {h} px',
    btnPanSelect:'Drag: select',btnPanMove:'Drag: pan',btnFocus:'Zoom to selection',btnFit:'Reset',
    viewerAria:'Example image. Scroll to zoom, Space + drag to pan, drag to select',
    emptyHint:'Select an example image',
    gesture:'Scroll to zoom · Space + drag to pan · Drag to select',
    resultLabel:'Extracted layer',downloadLayer:'Download transparent layer',
    layerHint:'Extraction starts after you select',
    modeHintNewBar:'The new bar scales with the readings; text, stroke width and tick height keep their size.',
    modeHintReplace:'The original bar is kept; text and unit are redrawn, so the font may differ from the example.',
    modeHintCopy:'Nothing checked: reuse the example text and bar.',
    statusReady:'Select an example image.',statusLoading:'Loading…',statusExtracting:'Extracting…',
    statusExtracted:'Extracted. Ready to save.',statusSaving:'Checking and saving…',
    statusSaved:'Saved {count} image(s).\n{dir}',
    statusSelectBarOnly:'Select the full bar and both ends; preview updates when you release.',
    statusSelectText:'Select the text and the full bar; extraction starts when you release.',
    statusNeedReadings:'Enter positive source and output readings, for example 2000 and 1000.',
    statusNeedLabel:'Enter the full label, for example 1000 μm.',
    newLabelPrefix:'New text: {label}',
    ratioStatus:'The new bar is {ratio}× its original length; the label was updated.',
    replacedStatus:'The original bar is kept; the whole label was drawn again.',
    errOpenInHost:'Image processing is not ready. You can choose files and folders while initialization completes.',
    errNeedExample:'Load an example image first.',
    errSelectArea:'Select the text together with the full horizontal bar.',
    errNeedLabel:'Enter the full label, for example 1000 μm.',
    errNeedReadings:'Enter positive source and output readings, for example 2000 and 1000.',
    errNeedFolders:'Choose both the input and the output folder.',
    errPickExample:'Choose an example image.',
    errRMissing:'The image runtime could not start. Reopen the plugin and try again.',
    filterImages:'Images',pickExampleTitle:'Choose an example image',pickFolderTitle:'Choose a folder'
  },
  zh:{
    appTitle:'比例尺图层',languageLabel:'界面语言',canvasAria:'示例图片画布',layerAlt:'透明文字和比例尺',
    labelExample:'示例图片',placeholderExample:'选择带文字和尺线的图片',
    btnSelect:'选择',btnLoad:'载入',loadTitle:'读取填写的图片路径',
    labelInput:'输入目录',placeholderInput:'同尺寸、同倍率图片',
    labelOutput:'输出目录',placeholderOutput:'保留原文件名，原图不变',
    imageInfo:'选图后，在右侧框住文字和完整尺线。',
    optReplaceLabel:'使用新文字，保留原尺线',
    labelText:'要显示的文字',placeholderText:'例如：1000 μm',
    labelHint:'可以只框尺线和两端，不必框原文字。尺线长度保留，文字请按实际标定填写。',
    optNewBar:'使用新文字，使用新尺线',
    labelSource:'原图读数（μm）',labelTarget:'输出读数（μm）',placeholderSource:'例如：2000',
    newBarHint:'例如 2000 → 1000，尺线长度减半。只需框完整尺线和两端，字号、线宽不拉伸。',
    outputSettings:'输出设置',optOverwrite:'替换输出目录中已有同名文件',
    statusConnecting:'正在准备 R，首次使用可能需要约一分钟。',btnPreview:'重新提取',btnRun:'保存到目录',
    selectionNone:'尚未框选',selectionSize:'{w} × {h} px',
    btnPanSelect:'拖动：框选',btnPanMove:'拖动：移动',btnFocus:'放大选区',btnFit:'复位',
    viewerAria:'示例图片，滚轮缩放，空格加拖动移动，直接拖动框选',
    emptyHint:'选择示例图片',
    gesture:'滚轮缩放 · 空格＋拖动移动 · 直接拖动框选',
    resultLabel:'提取结果',downloadLayer:'下载透明图层',
    layerHint:'框选后自动提取',
    modeHintNewBar:'新尺线按读数比例改变长度；文字、粗细与端点高度不拉伸。',
    modeHintReplace:'原尺线保留；文字与单位整体重写，字体可能与示例不同。',
    modeHintCopy:'不勾选：沿用示例的文字和尺线。',
    statusReady:'请选择示例图片。',statusLoading:'正在载入…',statusExtracting:'正在提取…',
    statusExtracted:'已提取，可保存。',statusSaving:'正在检查并保存…',
    statusSaved:'已保存 {count} 张图片。\n{dir}',
    statusSelectBarOnly:'只需框住完整尺线和两端，松开后自动预览。',
    statusSelectText:'框住文字和完整尺线，松开后自动提取。',
    statusNeedReadings:'请填写大于0的原图读数和输出读数，例如2000和1000。',
    statusNeedLabel:'填写要显示的整段文字，例如 1000 μm。',
    newLabelPrefix:'新文字：{label}',
    ratioStatus:'新尺线长度为原来的 {ratio} 倍；文字已更新。',
    replacedStatus:'原尺线已保留；整段文字已替换。',
    errOpenInHost:'图像处理尚未就绪，可以先选择文件和目录。',
    errNeedExample:'请先载入示例图片。',
    errSelectArea:'请框住文字和完整的水平尺线。',
    errNeedLabel:'请填写整段文字，例如 1000 μm。',
    errNeedReadings:'请填写大于0的原图读数和输出读数，例如2000和1000。',
    errNeedFolders:'请选择输入和输出目录。',
    errPickExample:'请选择示例图片。',
    errRMissing:'图像运行环境无法启动，请重新打开插件后重试。',
    filterImages:'图片',pickExampleTitle:'选择示例图片',pickFolderTitle:'选择目录'
  }
};
const DYNAMIC=new Set(['status','selectionInfo','resultValue','imageInfo','pan','modeHint','zoomLabel']);
const state={lang:DEFAULT_LANG,status:{key:'statusConnecting',values:null,error:false},resultLabel:null};

function normalizeLang(value){
  const text=String(value||'').trim().toLowerCase();
  if(text.startsWith('zh'))return 'zh';
  if(text.startsWith('en'))return 'en';
  return null;
}
function t(key,values){
  const table=I18N[state.lang]||I18N.en;
  let text=table[key]||I18N.en[key]||key;
  if(values)for(const name in values)text=text.split('{'+name+'}').join(values[name]);
  return text;
}
function applyI18n(){
  document.title=t('appTitle');
  document.querySelectorAll('[data-i18n]').forEach(el=>{if(!DYNAMIC.has(el.id))el.textContent=t(el.dataset.i18n);});
  document.querySelectorAll('[data-i18n-placeholder]').forEach(el=>{el.placeholder=t(el.dataset.i18nPlaceholder);});
  document.querySelectorAll('[data-i18n-title]').forEach(el=>{el.title=t(el.dataset.i18nTitle);});
  document.querySelectorAll('[data-i18n-aria]').forEach(el=>{el.setAttribute('aria-label',t(el.dataset.i18nAria));});
}
function renderStatus(){
  if(!state.status)return;
  const entry=state.status;
  $('status').textContent=entry.key?t(entry.key,entry.values):entry.messages?entry.messages[state.lang]||entry.messages.en:entry.text;
  $('status').classList.toggle('error',Boolean(entry.error));
}
function refreshTexts(){
  $('pan').textContent=t(panMode?'btnPanMove':'btnPanSelect');
  $('modeHint').textContent=t($('new_scale_bar').checked?'modeHintNewBar':$('replace_label').checked?'modeHintReplace':'modeHintCopy');
  $('selectionInfo').textContent=roi?t('selectionSize',{w:roi[2],h:roi[3]}):t('selectionNone');
  if(!nativeSize)$('imageInfo').textContent=t('imageInfo');
  $('resultValue').textContent=state.resultLabel?t('newLabelPrefix',{label:state.resultLabel}):t('resultLabel');
  $('layerHint').textContent=t('layerHint');
  $('canvas').setAttribute('aria-label',t('canvasAria'));$('layer').alt=t('layerAlt');
  renderStatus();
}
function applyLang(value){
  const next=normalizeLang(value)||DEFAULT_LANG;
  state.lang=next;$('language').value=next;
  document.documentElement.lang=next==='zh'?'zh-CN':'en';
  applyI18n();refreshTexts();
}

function status(text,error=false){ state.status={text,error}; renderStatus(); }
function statusText(key,values,error=false){ state.status={key,values,error}; renderStatus(); }
function showError(error){
  if(error.uiKey){statusText(error.uiKey,null,true);return;}
  if(error.messages){state.status={messages:error.messages,error:true};renderStatus();return;}
  const raw=String(error?.message||error||'');
  if(/R container engine is unavailable|Offline R resources are missing/i.test(raw)){statusText('errRMissing',null,true);return;}
  status(raw,true);
}
function uiError(key){return Object.assign(new Error(t(key)),{uiKey:key});}
async function guard(fn,lockInputs=false){
  if(busy)return;
  busy=true;
  const controls=document.querySelectorAll(lockInputs?'aside input, aside select, aside button':'aside button');
  controls.forEach(el=>el.disabled=true);
  try{ await fn(); }catch(e){ showError(e); }
  finally{
    busy=false; controls.forEach(el=>el.disabled=false); updateActions();
    if(pendingPreview && roi && nativeSize){ pendingPreview=false; queuePreview(); }
  }
}
async function task(p){
  if(runtimeState!=='ready')throw startupError||uiError('errOpenInHost');
  const client=bridge;
  const r=await client.runTask('scale_layer',Object.assign({lang:state.lang},p));
  if(r.status==='error'){const error=new Error(r.message);error.messages={en:r.message_en||r.message,zh:r.message_zh||r.message};throw error;}
  return r;
}
function valuesReady(){
  if($('new_scale_bar').checked)return ['source_reading','target_reading'].every(id=>Number.isFinite($(id).valueAsNumber)&&$(id).valueAsNumber>0);
  return !$('replace_label').checked||Boolean($('replacement_label').value.trim());
}
function updateActions(){
  $('preview').disabled=busy||!roi||!nativeSize||!valuesReady();
  $('run').disabled=busy||!roi||!nativeSize||!valuesReady()||!$('input_dir').value.trim()||!$('output_dir').value.trim();
  $('focus').disabled=!roi||!nativeSize;
  $('pan').disabled=!nativeSize; $('fit').disabled=!nativeSize;
}
function invalidate(){ lastKey=null; state.resultLabel=null; $('download').hidden=true; $('layer').hidden=true; $('layerHint').hidden=false; $('layerHint').textContent=t('layerHint');$('resultValue').textContent=t('resultLabel'); updateActions(); }
function payload(op){
  if(!nativeSize||nativeSize.path!==$('example').value.trim())throw uiError('errNeedExample');
  if(!roi||roi[2]<12||roi[3]<3)throw uiError('errSelectArea');
  const p={op,example:nativeSize.path,roi:[...roi],matte:'auto',replace_label:$('replace_label').checked,new_scale_bar:$('new_scale_bar').checked,
    input_dir:$('input_dir').value.trim(),output_dir:$('output_dir').value.trim(),overwrite:$('overwrite').checked};
  if(p.replace_label){p.replacement_label=$('replacement_label').value.trim();if(!p.replacement_label)throw uiError('errNeedLabel');}
  if(p.new_scale_bar){
    p.source_reading=$('source_reading').valueAsNumber;p.target_reading=$('target_reading').valueAsNumber;
    if(!valuesReady())throw uiError('errNeedReadings');
  }
  return p;
}
function layerKey(p){ const copy={...p}; for(const key of ['op','input_dir','output_dir','overwrite','lang'])delete copy[key];return JSON.stringify(copy); }
function cursor(){viewer.classList.toggle('panning',panMode||spaceHeld);viewer.classList.toggle('dragging',drag?.mode==='pan');}
function paint(){
  const dpr=window.devicePixelRatio||1;
  ctx.setTransform(dpr,0,0,dpr,0,0);ctx.clearRect(0,0,view.width,view.height);
  if(!sourceImage||!nativeSize)return;
  ctx.drawImage(sourceImage,view.x,view.y,nativeSize.width*view.scale,nativeSize.height*view.scale);
  if(tile){ const [x,y,w,h]=tile.rect;ctx.drawImage(tile.image,view.x+x*view.scale,view.y+y*view.scale,w*view.scale,h*view.scale); }
  if(roi){const [x,y,w,h]=roi;ctx.strokeStyle='#00db99';ctx.lineWidth=1.5;ctx.setLineDash([6,3]);ctx.strokeRect(view.x+x*view.scale,view.y+y*view.scale,w*view.scale,h*view.scale);ctx.setLineDash([]);}
  $('zoomLabel').textContent=view.zoom.toFixed(1)+'×';
}
function resize(){
  const r=viewer.getBoundingClientRect(),dpr=window.devicePixelRatio||1;
  view.resize(r.width,r.height);canvas.width=Math.round(r.width*dpr);canvas.height=Math.round(r.height*dpr);paint();scheduleDetail();
}
new ResizeObserver(resize).observe(viewer);
function local(e){const r=canvas.getBoundingClientRect();return[e.clientX-r.left,e.clientY-r.top];}
function imagePoint(e){return view.imagePoint(...local(e));}
function bounded(point){return[Math.max(0,Math.min(nativeSize.width-1,Math.floor(point[0]))),Math.max(0,Math.min(nativeSize.height-1,Math.floor(point[1])))];}
function scheduleDetail(){
  clearTimeout(detailTimer);const version=++detailVersion;
  if(!nativeSize||!sourceImage||view.zoom<=1.05||(sourceImage.width>=nativeSize.width&&sourceImage.height>=nativeSize.height))return;
  const rect=view.visibleRect(),example=nativeSize.path;
  if(rect[2]<1||rect[3]<1)return;
  detailTimer=setTimeout(async()=>{
    try{
      const r=await task({op:'view',example,view:rect});const img=new Image();img.src=r.preview;await img.decode();
      if(version===detailVersion&&nativeSize?.path===example){tile={image:img,rect:r.rect};paint();}
    }catch(_){/* Full-image preview remains usable if a detail refresh fails. */}
  },160);
}
function setSelection(a,b){
  roi=[Math.min(a[0],b[0]),Math.min(a[1],b[1]),Math.abs(a[0]-b[0])+1,Math.abs(a[1]-b[1])+1];
  $('selectionInfo').textContent=t('selectionSize',{w:roi[2],h:roi[3]});invalidate();paint();
}
viewer.addEventListener('wheel',e=>{
  if(!nativeSize)return;e.preventDefault();e.stopPropagation();
  const [x,y]=local(e);view.zoomAt(x,y,Math.exp(-Math.max(-220,Math.min(220,e.deltaY))*.003));paint();scheduleDetail();
},{passive:false});
viewer.addEventListener('pointerdown',e=>{
  if(!nativeSize)return;
  const mode=panMode||spaceHeld||e.button===1||e.button===2?'pan':'select';
  if(mode==='select'&&busy)return;
  const point=imagePoint(e);if(mode==='select'&&(point[0]<0||point[1]<0||point[0]>=nativeSize.width||point[1]>=nativeSize.height))return;
  e.preventDefault();viewer.focus();viewer.setPointerCapture(e.pointerId);
  drag={mode,start:bounded(point),screen:local(e),last:local(e),changed:false};cursor();
});
viewer.addEventListener('pointermove',e=>{
  if(!drag)return;const point=local(e);
  if(drag.mode==='pan'){view.pan(point[0]-drag.last[0],point[1]-drag.last[1]);drag.last=point;paint();scheduleDetail();}
  else if(Math.hypot(point[0]-drag.screen[0],point[1]-drag.screen[1])>=3||drag.changed){drag.changed=true;setSelection(drag.start,bounded(imagePoint(e)));}
});
function endDrag(e){
  if(!drag)return;const changed=drag.mode==='select'&&drag.changed;drag=null;cursor();
  if(viewer.hasPointerCapture(e.pointerId))viewer.releasePointerCapture(e.pointerId);
  if(changed)queuePreview();
}
viewer.addEventListener('pointerup',endDrag);viewer.addEventListener('pointercancel',e=>{drag=null;cursor();if(viewer.hasPointerCapture(e.pointerId))viewer.releasePointerCapture(e.pointerId);});
viewer.addEventListener('contextmenu',e=>e.preventDefault());
window.addEventListener('keydown',e=>{
  if(/INPUT|TEXTAREA|SELECT/.test(e.target.tagName))return;
  if(e.code==='Space'){spaceHeld=true;cursor();e.preventDefault();}
  if(!nativeSize||!viewer.contains(document.activeElement))return;
  if(['+','=','-','0'].includes(e.key)){e.preventDefault();if(e.key==='0')view.fit();else view.zoomAt(view.width/2,view.height/2,e.key==='-'?.8:1.25);paint();scheduleDetail();}
});
window.addEventListener('keyup',e=>{if(e.code==='Space'){spaceHeld=false;cursor();}});
window.addEventListener('blur',()=>{spaceHeld=false;drag=null;cursor();});
$('pan').addEventListener('click',()=>{panMode=!panMode;$('pan').setAttribute('aria-pressed',String(panMode));$('pan').textContent=t(panMode?'btnPanMove':'btnPanSelect');cursor();});
$('fit').addEventListener('click',()=>{view.fit();paint();scheduleDetail();});
$('focus').addEventListener('click',()=>{if(roi){view.focus(roi);paint();scheduleDetail();}});
function queuePreview(){
  clearTimeout(previewTimer);invalidate();
  if(!valuesReady()){statusText($('new_scale_bar').checked?'statusNeedReadings':'statusNeedLabel',null,true);return;}
  statusText('statusExtracting');previewTimer=setTimeout(()=>{if(!roi||!nativeSize)return;if(busy){pendingPreview=true;return;}guard(()=>extractPreview());},350);
}
async function extractPreview(){
  const p=payload('preview'),key=layerKey(p);statusText('statusExtracting');
  const r=await task(p);const img=new Image();img.src=r.layer;await img.decode();
  if(!nativeSize||!roi||!valuesReady()||nativeSize.path!==$('example').value.trim()||key!==layerKey(payload('preview')))return;
  $('layer').src=r.layer;$('layer').hidden=false;$('layerHint').hidden=true;
  const ink=r.scale?.foreground||[255,255,255];$('layerBox').classList.toggle('dark-ink',ink[0]*.299+ink[1]*.587+ink[2]*.114<128);
  $('download').href=r.layer;$('download').hidden=false;lastKey=key;statusText('statusExtracted');
  if(r.scale?.label){
    state.resultLabel=r.scale.label;
    $('resultValue').textContent=t('newLabelPrefix',{label:r.scale.label});
    if(r.scale.mode==='new_scale_bar')statusText('ratioStatus',{ratio:Number(r.scale.ratio.toPrecision(5))});
    else statusText('replacedStatus');
  }
}
async function loadExample(){
  const path=$('example').value.trim();
  clearExample();
  if(!path)throw uiError('errPickExample');
  if(runtimeState==='starting'){statusText('statusConnecting');return;}
  if(runtimeState==='failed'&&bridge?.runTask){
    statusText('statusConnecting');
    await checkRuntime();
  }
  const selection=loadId;
  statusText('statusLoading');const r=await task({op:'inspect',example:path});const img=new Image();img.src=r.preview;await img.decode();
  if(path!==$('example').value.trim()||selection!==loadId)return;
  sourceImage=img;nativeSize={width:r.width,height:r.height,path};roi=null;tile=null;detailVersion++;
  view.setImage(r.width,r.height);panMode=false;$('pan').setAttribute('aria-pressed','false');$('pan').textContent=t('btnPanSelect');cursor();
  $('emptyHint').hidden=true;$('selectionInfo').textContent=t('selectionNone');$('imageInfo').textContent=t('selectionSize',{w:r.width,h:r.height});
  invalidate();paint();statusText($('replace_label').checked||$('new_scale_bar').checked?'statusSelectBarOnly':'statusSelectText');
}
document.querySelectorAll('[data-pick]').forEach(button=>button.addEventListener('click',()=>guard(async()=>{
  if(!bridge)throw uiError('errOpenInHost');const id=button.dataset.pick;
  const r=await bridge.pickFiles({title:id==='example'?t('pickExampleTitle'):t('pickFolderTitle'),properties:[id==='example'?'openFile':'openDirectory'],
    ...(id==='example'?{filters:[{name:t('filterImages'),extensions:['tif','tiff','png','jpg','jpeg']}]}:{})});
  if(!r.canceled&&r.filePaths?.length){$(id).value=r.filePaths[0];if(id==='example'){if(runtimeState==='ready')await loadExample();else clearExample();}}
})));
$('load').addEventListener('click',()=>guard(loadExample));
$('example').addEventListener('keydown',e=>{if(e.key==='Enter')guard(loadExample);});
function clearExample(){
  clearTimeout(detailTimer);clearTimeout(previewTimer);
  loadId++;detailVersion++;pendingPreview=false;
  nativeSize=null;sourceImage=null;tile=null;roi=null;drag=null;
  $('emptyHint').hidden=false;
  $('selectionInfo').textContent=t('selectionNone');$('imageInfo').textContent=t('imageInfo');
  if(runtimeState==='ready')statusText('statusReady');
  invalidate();paint();
}
$('example').addEventListener('input',clearExample);
['input_dir','output_dir'].forEach(id=>$(id).addEventListener('input',updateActions));
$('preview').addEventListener('click',()=>{clearTimeout(previewTimer);guard(extractPreview);});
function changeMode(id){
  if($(id).checked)$(id==='replace_label'?'new_scale_bar':'replace_label').checked=false;
  $('labelOptions').hidden=!$('replace_label').checked;$('newScaleOptions').hidden=!$('new_scale_bar').checked;
  $('modeHint').textContent=t($('new_scale_bar').checked?'modeHintNewBar':$('replace_label').checked?'modeHintReplace':'modeHintCopy');
  if(roi)queuePreview();else updateActions();
}
['replace_label','new_scale_bar'].forEach(id=>$(id).addEventListener('change',()=>changeMode(id)));
['replacement_label','source_reading','target_reading'].forEach(id=>{
  $(id).addEventListener('input',()=>{clearTimeout(previewTimer);invalidate();});
  $(id).addEventListener('change',()=>{if(roi)queuePreview();});
});
$('run').addEventListener('click',()=>guard(async()=>{
  clearTimeout(previewTimer);const p=payload('run');if(!p.input_dir||!p.output_dir)throw uiError('errNeedFolders');
  if(lastKey!==layerKey(p))await extractPreview();
  if(lastKey!==layerKey(p))return;
  statusText('statusSaving');const r=await task(p);statusText('statusSaved',{count:r.count,dir:r.output_dir});
},true));
$('language').addEventListener('change',()=>applyLang($('language').value));
async function checkRuntime(){
  const health=await bridge.runTask('scale_layer',{op:'health',lang:state.lang});
  if(!health?.r || health.status==='error')throw uiError('errRMissing');
  runtimeState='ready';startupError=null;
}
async function init(){
  applyI18n();
  window.ScaleLayerHostLanguage.connect(applyLang);
  bridge=await window.ScaleLayerEmbedded.connect(hostBridge=>{bridge=hostBridge;});
  await checkRuntime();
  if(!busy)statusText('statusReady');updateActions();
  if(!busy&&$('example').value.trim()&&!nativeSize)await guard(loadExample);
}
init().catch(error=>{runtimeState='failed';startupError=error;showError(error);});


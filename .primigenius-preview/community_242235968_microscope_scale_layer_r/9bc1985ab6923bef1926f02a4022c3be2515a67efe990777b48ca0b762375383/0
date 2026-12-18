'use strict';
window.ScaleLayerEmbedded=(()=>{
  const failure=(en,zh)=>Object.assign(new Error(en),{messages:{en,zh}});
  const unavailable=()=>failure('The R environment is unavailable. Check R in PrimiGenius.','无法启动 R，请检查软件中的 R 环境。');
  const hex=bytes=>Array.from(bytes,b=>b.toString(16).padStart(2,'0')).join('');
  const normalize=s=>s.replace(/\\/g,'/').replace(/\/+$/,'').toLowerCase()+'/';
  function validate({example,input_dir,output_dir}){
    const paths=[example,input_dir,output_dir];
    if(paths.some(s=>!s||!(/^(?:[a-z]:[\\/]|[\\/]{2}[^\\/])/i.test(s))||
      /(?:^|[\\/])\.{1,2}(?:[\\/]|$)|[.\s](?:[\\/]|$)/.test(s)))
      throw failure('Select full paths using the file and folder buttons.','请用选择按钮指定完整的图片和目录路径。');
    const [file,src,dst]=paths.map(normalize);
    if(src.startsWith(dst)||dst.startsWith(src)||file.startsWith(dst)||/^[a-z]:\/$/.test(dst))
      throw failure('Choose an output folder separate from the input and example.','请选择独立的输出目录，避免覆盖输入图片或示例。');
  }
  async function api(url,body){
    const response=await fetch(url,body?{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)}:{cache:'no-store'});
    if(!response.ok)throw failure('PrimiGenius could not complete the request ('+response.status+').','软件请求失败（'+response.status+'）。');
    return response.json();
  }
  async function connect(onHostReady=()=>{}){
    const match=location.pathname.match(/\/plugin-webapp\/([a-zA-Z0-9_-]+)\//);
    if(!match)throw failure('Open this plugin from PrimiGenius.','请从 PrimiGenius 软件内打开此插件。');
    const pluginId=match[1],script=document.createElement('script');
    script.src='/plugin-webapp-api/'+pluginId+'/bridge/client.js';
    await new Promise((resolve,reject)=>{
      script.onload=resolve;
      script.onerror=()=>reject(failure('Cannot connect to PrimiGenius.','无法连接软件。'));
      document.head.append(script);
    });
    const host=window.PrimiGeniusWebAppBridge;
    if(!host)throw failure('Cannot connect to PrimiGenius.','无法连接软件。');
    onHostReady(host);
    const {paths}=await host.config();
    // A clean 1.2.7 installation otherwise starts an unrelated online SVG installation.
    const inventory=await api('/r/list-packages').catch(()=>null);
    let useR=inventory?.packages?.some(p=>p.package==='svglite')||false;
    async function execute(payload,native){
      const {example,input_dir,output_dir,...options}=payload;
      const save=options.op==='run';
      if(save)validate(payload);
      if(options.op==='health'){
        const deadline=Date.now()+90000;
        while((await api('/check-podman')).status!=='success'){
          if(Date.now()>=deadline)throw unavailable();
          await new Promise(resolve=>setTimeout(resolve,1200));
        }
      }
      const job=hex(crypto.getRandomValues(new Uint8Array(16)));
      const params={payload:hex(new TextEncoder().encode(JSON.stringify({...options,job})))};
      if(example)params.example=example;
      if(save)params.input_dir=input_dir;
      const scratch=paths.outputsDir+'/.scale-layer/'+job;
      const data={pluginId,params,outDir:save?output_dir:scratch,clientRunId:'scale-'+job};
      if(native)data.script='scripts/native.R';
      const response=await api(native?'/r/run-script':'/run-plugin',data);
      const dir=response.outDir;
      const own=!save&&dir&&normalize(dir).startsWith(normalize(scratch));
      try{
        if(response.status!=='success'){
          if(native&&options.op==='health'&&response.status!=='cancelled'){
            useR=false;
            return execute(payload,false);
          }
          const msg=response.message||response.log?.slice(-2).join(' ')||'';
          if(/Docker|Podman|engine|R runtime|Offline R/i.test(msg)||options.op==='health')throw unavailable();
          throw failure('R task failed. Check the selected paths and the task log. '+msg,'R 任务失败，请检查所选路径及任务日志。'+msg);
        }
        if(!save&&!own)throw failure('Missing preview directory.','未找到预览目录。');
        const path=save?paths.pluginDir+'/cache/save-'+job+'.json':dir+'/result.json';
        const result=await api('/r/serve-file?path='+encodeURIComponent(path));
        if(save)result.output_dir=output_dir;
        return result;
      }finally{
        // Only this request's random temporary directory is eligible for removal.
        if(!save)await api('/remove-dir',{path:scratch}).catch(()=>{});
      }
    }
    return {pickFiles:options=>host.pickFiles(options),
      runTask:(_,payload)=>execute(payload,useR&&payload.op!=='run')};
  }
  return {connect};
})();

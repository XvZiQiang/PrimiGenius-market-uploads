'use strict';
window.ScaleLayerHostLanguage=(()=>{
  function connect(applyLanguage){
    const match=location.pathname.match(/\/plugin-webapp\/([^/]+)\//);
    if(!match||window.parent===window)return ()=>{};
    let pluginId;
    try{pluginId=decodeURIComponent(match[1]);}catch(_){return ()=>{};}
    let parentOrigin=null;
    try{const origin=new URL(document.referrer).origin;if(origin!=='null')parentOrigin=origin;}catch(_){}
    function receive(event){
      if(event.source!==window.parent||(parentOrigin&&event.origin!==parentOrigin))return;
      const data=event.data;
      if(!data||data.type!=='primigenius:webapp:language'||data.pluginId!==pluginId)return;
      if(data.lang==='en'||data.lang==='zh')applyLanguage(data.lang);
    }
    function dispose(){
      window.removeEventListener('message',receive);
      window.removeEventListener('pagehide',dispose);
    }
    window.addEventListener('message',receive);
    window.addEventListener('pagehide',dispose,{once:true});
    window.parent.postMessage({type:'primigenius:webapp:language:request',pluginId},parentOrigin||'*');
    return dispose;
  }
  return {connect};
})();

'use strict';
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const root=path.join(__dirname,'..'),code=fs.readFileSync(path.join(root,'host-language.js'),'utf8');
function client(referrer='http://127.0.0.1:3000/host.html'){
  const sent=[],languages=[],listeners={};
  const parent={postMessage:(...args)=>sent.push(args)};
  const window={parent,addEventListener:(name,callback)=>listeners[name]=callback,
    removeEventListener:(name,callback)=>{if(listeners[name]===callback)delete listeners[name];}};
  const context=vm.createContext({window,document:{referrer},location:{pathname:'/plugin-webapp/market%20scale/index.html'},URL});
  vm.runInContext(code,context);const dispose=window.ScaleLayerHostLanguage.connect(lang=>languages.push(lang));
  const receive=(extra={})=>listeners.message({source:parent,origin:'http://127.0.0.1:3000',data:{type:'primigenius:webapp:language',pluginId:'market scale',lang:'zh'},...extra});
  return {sent,languages,listeners,receive,dispose};
}
const c=client();assert.equal(c.sent[0][0].pluginId,'market scale');assert.equal(c.sent[0][1],'http://127.0.0.1:3000');
c.receive();c.receive({data:{type:'primigenius:webapp:language',pluginId:'market scale',lang:'en'}});assert.deepEqual(c.languages,['zh','en']);
for(const extra of [{source:{}},{origin:'https://example.com'},{data:{type:'primigenius:webapp:language',pluginId:'another',lang:'zh'}},{data:{type:'primigenius:webapp:language',pluginId:'market scale',lang:'invalid'}}])c.receive(extra);
assert.deepEqual(c.languages,['zh','en']);c.dispose();assert.equal(c.listeners.message,undefined);
const opaque=client('file:///C:/App/resources/app.asar/src/index.html');assert.equal(opaque.sent[0][1],'*');opaque.receive({origin:'null'});assert.deepEqual(opaque.languages,['zh']);opaque.dispose();


const hostCode=fs.readFileSync(path.join(__dirname,'language-host.js'),'utf8');
const messages=[],events={};
const frame={src:'http://127.0.0.1:4000/plugin-webapp/market%20scale/index.html',contentWindow:{postMessage:(...args)=>messages.push(args)},addEventListener:(name,callback)=>events[name]=callback};
const hostListeners={};
const host=vm.createContext({currentLang:'zh',URL,document:{querySelectorAll:()=>[frame]},window:{addEventListener:(name,callback)=>hostListeners[name]=callback}});
vm.runInContext(hostCode,host);host.bindWebappLanguage(frame);assert.equal(messages.at(-1)[0].lang,'zh');assert.equal(messages.at(-1)[1],'http://127.0.0.1:4000');
host.currentLang='en';host.broadcastWebappLanguage();assert.equal(messages.at(-1)[0].lang,'en');events.load();assert.equal(messages.at(-1)[0].lang,'en');
const request={source:frame.contentWindow,origin:'http://127.0.0.1:4000',data:{type:'primigenius:webapp:language:request',pluginId:'market scale'}};
hostListeners.message(request);const count=messages.length;
for(const extra of [{source:{}},{origin:'https://example.com'},{data:{...request.data,pluginId:'another'}}])hostListeners.message({...request,...extra});
assert.equal(messages.length,count);
frame.src='https://example.com/plugin-webapp/market%20scale/index.html';host.broadcastWebappLanguage();assert.equal(messages.length,count);

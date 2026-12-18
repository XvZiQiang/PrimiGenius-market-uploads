'use strict';
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path');
const config=require('../config.json'),root=path.join(__dirname,'..');
assert.equal(config.run_mode,'webapp');
assert.equal(config.webapp_bridge.enabled,true);
assert.equal(config.webapp_bridge.tasks,undefined);
assert.equal(config.command_template,'Rscript --vanilla /scripts/scripts/native.R {payload} {example} {input_dir}');
assert.equal(config.cache_dir,'cache');
assert.deepEqual(config.parameters.map(x=>x.type),['file','directory','text']);
for(const item of [config.webapp_entry,'scripts/native.R','scripts/scale_layer.R','Microscope Scale Layer-test-figure/1.jpg','Microscope Scale Layer-test-figure/input-folder/2.jpg'])
  assert.ok(fs.existsSync(path.join(root,item)),item);
const archives=fs.readdirSync(path.join(root,'vendor'));
for(const pkg of ['jsonlite','tiff','jpeg','png'])
  assert.equal(archives.filter(f=>f.startsWith(pkg+'_')&&f.endsWith('.tar.gz')).length,1);
const code=fs.readFileSync(path.join(root,'embedded-bridge.js'),'utf8');
assert.ok(code.includes('/r/run-script')&&code.includes('/run-plugin'));
assert.ok(!code.includes('host.runTask'));

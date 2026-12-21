const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const [dir,out,size]=[process.argv[2],process.argv[3],+process.argv[4]];
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:size,height:size}});
fs.mkdirSync(out,{recursive:true});
for(const f of fs.readdirSync(dir).filter(f=>f.endsWith('.svg'))){
 const svg=fs.readFileSync(path.join(dir,f),'utf8').replace('<svg ','<svg width="'+size+'" height="'+size+'" ');
 fs.writeFileSync('/tmp/r.html',`<html><head><style>@font-face{font-family:Nunito;src:url(file://${path.resolve(__dirname,'../../app/assets/fonts/Nunito.ttf')})}html,body{margin:0;background:transparent}</style></head><body>${svg}</body></html>`);
 await p.goto('file:///tmp/r.html');await p.evaluate(()=>document.fonts.ready);
 await p.screenshot({path:path.join(out,f.replace('.svg','.png')),omitBackground:true,clip:{x:0,y:0,width:size,height:size}});}
await b.close();})();

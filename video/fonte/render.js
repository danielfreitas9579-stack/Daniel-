const{chromium}=require('playwright');const{spawn}=require('child_process');(async()=>{const k=+process.argv[2],n=4,F=1335,a=Math.floor(F*k/n),z=Math.floor(F*(k+1)/n);
const b=await chromium.launch();const p=await b.newPage({viewport:{width:1080,height:1920}});p.on('pageerror',e=>{console.log('ERR',e.message);process.exit(1)});
await p.goto('file://'+__dirname+'/index.html');await p.evaluate(()=>window.ready);
const f=spawn('ffmpeg',['-v','error','-y','-f','image2pipe','-framerate','30','-c:v','mjpeg','-i','-','-c:v','libx264','-preset','veryfast','-crf','10','-threads','1','-vf','scale=in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p',`seg${k}.mp4`],{stdio:['pipe','inherit','inherit']});
for(let i=a;i<z;i++){await p.evaluate(t=>seek(t),i/30);const j=await p.screenshot({type:'jpeg',quality:96});if(!f.stdin.write(j))await new Promise(r=>f.stdin.once('drain',r))}
f.stdin.end();await new Promise(r=>f.on('close',r));await b.close();console.log('seg',k,z-a)})()

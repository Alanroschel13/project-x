"""Build a portable art review page from the original PNGs."""
from pathlib import Path
from base64 import b64encode

root = Path(__file__).resolve().parents[1]
page = """<!doctype html><html lang="pt-BR"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>A Ponte dos Nomes</title>
<style>
body{margin:0;background:#0c1922;color:#ffedca;text-align:center;font:16px system-ui}
main{max-width:1100px;margin:auto;padding:3vw}
small{color:#86cfc5;letter-spacing:.18em}h1{font:clamp(24px,5vw,48px) Georgia;margin:12px 0 24px}
canvas{width:100%;border-radius:10px}button{border:1px solid #58716f;background:none;color:inherit;padding:12px;margin:5px;border-radius:6px;cursor:pointer}
button[aria-pressed=true]{background:#ffc260;color:#14242a}nav{margin:14px 0}
</style><main><small>PROJETO AETHER · ESTUDO VISUAL 01</small>
<h1>A Ponte dos Nomes</h1>
<canvas width="1600" height="720" aria-label="Guerreiro e adversário sobre a ponte"></canvas>
<nav></nav>Selecione o adversário para comparar as poses. Prévia estática, sem combate.</main>
<script>
const c=document.querySelector('canvas').getContext('2d');
c.scale(2,2);
const names=['Caranguejo de Bronze','Lanceiro Oco','Mariposa de Sal','Mestre das Correntes','Sineiro'];
async function start(){
const [bridge,hero,atlas,boss]=await Promise.all([IMAGES].map(async src=>{
 const img=new Image();img.src=src;await img.decode();return img;
}));
function show(i){
 c.drawImage(bridge,0,941*.14,1672,941*.66,0,0,800,360);
 c.drawImage(hero,265-84*.36,211-84*.93,84,84);
 if(i===4)c.drawImage(boss,515-112*.45,211-112*.97,112,112);
 else{
 const size=[76,91,72,104][i];
 c.drawImage(atlas,[0,627,0,598][i],i>1?627:0,627,627,515-size/2,211-size*[.86,.89,.98,.90][i],size,size);
 }
 document.querySelectorAll('button').forEach((b,j)=>b.setAttribute('aria-pressed',i===j));
}
names.forEach((name,i)=>{const b=document.createElement('button');b.textContent=name;b.onclick=()=>show(i);document.querySelector('nav').append(b)});
show(4);
}
start();
</script></html>"""
urls = []
for name in ('Bridge','Warrior','Enemies','Boss'):
    data = (root/'Content/StageArt'/(name+'.png')).read_bytes()
    urls.append("'data:image/png;base64," + b64encode(data).decode() + "'")
(root/'Saved').mkdir(exist_ok=True)
(root/'Saved/Ponte.html').write_text(page.replace('IMAGES', ','.join(urls)),encoding='utf-8')

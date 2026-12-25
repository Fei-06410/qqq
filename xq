index.html
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Gesture Christmas Tree</title>
<style>
@import url('https://fonts.googleapis.com/css2?family=Cormorant+Garamond:wght@400;600&display=swap');
*{margin:0;padding:0;box-sizing:border-box}
body{
  overflow:hidden;
  background:#000;
  font-family: 'Cormorant Garamond', serif;
  color:#fff;
}
canvas{display:block}
.text-top{
  position:absolute;
  top:32px;
  width:100%;
  text-align:center;
  font-size:48px;
  color:#4488ff;
  z-index:10;
  pointer-events:none;
}
.text-left{
  position:absolute;
  left:40px;
  top:50%;
  transform:translateY(-50%);
  z-index:10;
  pointer-events:none;
}
.msg-line{
  font-size:24px;
  color:#fff;
  margin-bottom:12px;
}
.heart-wrap{
  width:120px;
  height:120px;
  position:relative;
}
.heart{
  width:40px;
  height:36px;
  position:absolute;
  left:50%;
  top:50%;
  transform:translate(-50%,-50%);
  animation: beat 0.7s infinite;
  filter: drop-shadow(0 0 8px #ffb6c1);
}
.heart path{
  fill:#ffb6c1;
  stroke:#ffc8d6;
  stroke-width:1;
}
.floating-heart{
  position:absolute;
  width:16px;
  height:14px;
  fill:#ffb6c1;
  animation: floatUp 3s linear forwards;
}
@keyframes beat{
  0%,100%{transform:translate(-50%,-50%) scale(1)}
  50%{transform:translate(-50%,-50%) scale(1.15)}
}
@keyframes floatUp{
  0%{opacity:1;transform:translateY(0)}
  100%{opacity:0;transform:translateY(-100px)}
}
.color-select{
  position:absolute;
  bottom:40px;
  left:50%;
  transform:translateX(-50%);
  z-index:10;
  display:flex;
  gap:12px;
}
.color-btn{
  width:32px;
  height:32px;
  border-radius:50%;
  border:2px solid #fff;
  cursor:pointer;
}
.tip-text{
  position:absolute;
  bottom:10px;
  width:100%;
  text-align:center;
  font-size:14px;
  opacity:0.7;
  pointer-events:none;
}
#video{
  position:absolute;
  right:10px;
  top:10px;
  width:180px;
  transform:scaleX(-1);
  opacity:0.6;
  border-radius:8px;
  display:none;
}
</style>
</head>
<body>
<div class="text-top">Merry Christmas</div>
<div class="text-left">
  <div class="msg-line">彭佳欣，天天开心</div>
  <div class="heart-wrap" id="heartWrap">
    <svg class="heart" viewBox="0 0 24 22">
      <path d="M12 21C5 14 0 9 0 5.5A5.5 5.5 0 0 1 5.5 0C8 0 10 1.5 12 4 14 1.5 16 0 18.5 0A5.5 5.5 0 0 1 24 5.5C24 9 19 14 12 21Z"/>
    </svg>
  </div>
</div>
<div class="color-select">
  <button class="color-btn" style="background:#ffc8d6" data-color="pink"></button>
  <button class="color-btn" style="background:#3a993a" data-color="green"></button>
  <button class="color-btn" style="background:#ffd700" data-color="gold"></button>
  <button class="color-btn" style="background:#6699ff" data-color="blue"></button>
  <button class="color-btn" style="background:#b877ff" data-color="purple"></button>
  <button class="color-btn" style="background:#e8e8e8" data-color="silver"></button>
</div>
<div class="tip-text">Move mouse to rotate · Open palm: scatter · Fist: gather</div>
<video id="video" autoplay playsinline></video>
<canvas id="canvas"></canvas>

<script src="https://cdn.jsdelivr.net/npm/@mediapipe/hands/hands.js"></script>
<script src="https://cdn.jsdelivr.net/npm/@mediapipe/camera_utils/camera_utils.js"></script>
<script>
const canvas = document.getElementById('canvas');
const ctx = canvas.getContext('2d');
const video = document.getElementById('video');
const heartWrap = document.getElementById('heartWrap');

let W, H;
function resize(){
  W = canvas.width = window.innerWidth * window.devicePixelRatio;
  H = canvas.height = window.innerHeight * window.devicePixelRatio;
  ctx.scale(window.devicePixelRatio, window.devicePixelRatio);
}
resize();
window.addEventListener('resize', resize);

// 配色表
const colorMap = {
  pink: {r:255,g:200,b:214},
  green:{r:58,g:153,b:58},
  gold:{r:255,g:215,b:0},
  blue:{r:102,g:153,b:255},
  purple:{r:184,g:119,b:255},
  silver:{r:232,g:232,b:232}
};
let currentColor = colorMap.pink;

document.querySelectorAll('.color-btn').forEach(btn=>{
  btn.onclick = ()=>{
    const key = btn.dataset.color;
    currentColor = colorMap[key];
  }
})

// 粒子
class Particle{
  constructor(){
    this.reset();
  }
  reset(){
    this.treeX = 0;
    this.treeY = 0;
    this.treeZ = 0;
    this.x = (Math.random()-0.5)*1200;
    this.y = (Math.random()-0.5)*1200;
    this.z = (Math.random()-0.5)*1200;
    this.vx = 0;
    this.vy = 0;
    this.vz = 0;
    this.scatter = false;
    this.size = Math.random()*2.5 + 0.8;
  }
  setTreePos(ix){
    const ang = ix * 0.22;
    const h = ix * 2.2 - 320;
    const r = Math.max(0, 160 - Math.abs(h)*0.52);
    this.treeX = Math.cos(ang)*r;
    this.treeY = h;
    this.treeZ = Math.sin(ang)*r;
  }
  update(rotY){
    if(this.scatter){
      this.vx *= 0.96;
      this.vy *= 0.96;
      this.vz *= 0.96;
      this.x += this.vx;
      this.y += this.vy;
      this.z += this.vz;
    }else{
      this.x += (this.treeX - this.x)*0.045;
      this.y += (this.treeY - this.y)*0.045;
      this.z += (this.treeZ - this.z)*0.045;
    }
    const sx = this.x * Math.cos(rotY) - this.z * Math.sin(rotY);
    const sz = this.x * Math.sin(rotY) + this.z * Math.cos(rotY);
    const scale = 700/(700 + sz);
    const screenX = W/2 + sx * scale;
    const screenY = H/2 + this.y * scale;
    return {screenX, screenY, scale};
  }
  scatterOut(){
    this.scatter = true;
    this.vx = (Math.random()-0.5)*7;
    this.vy = (Math.random()-0.5)*7;
    this.vz = (Math.random()-0.5)*7;
  }
  gatherIn(){
    this.scatter = false;
  }
}
const particles = [];
for(let i=0;i<1200;i++){
  const p = new Particle();
  p.setTreePos(i);
  particles.push(p);
}

// 雪花
class Snow{
  constructor(){this.reset()}
  reset(){
    this.x = Math.random()*W;
    this.y = Math.random()*-H;
    this.sz = Math.random()*2 + 0.5;
    this.speed = Math.random() + 0.3;
  }
  update(){
    this.y += this.speed;
    this.x += Math.sin(this.y*0.01)*0.6;
    if(this.y > H) this.reset();
  }
}
const snows = [];
for(let i=0;i<220;i++) snows.push(new Snow());

let mouseRotY = 0;
window.addEventListener('mousemove', e=>{
  mouseRotY = (e.clientX / window.innerWidth - 0.5) * Math.PI * 0.7;
})

// 动态飘爱心
function spawnFloatHeart(){
  const svg = document.createElementNS('http://www.w3.org/2000/svg','svg');
  svg.setAttribute('viewBox','0 0 24 22');
  svg.classList.add('floating-heart');
  svg.innerHTML = `<path d="M12 21C5 14 0 9 0 5.5A5.5 5.5 0 0 1 5.5 0C8 0 10 1.5 12 4 14 1.5 16 0 18.5 0A5.5 5.5 0 0 1 24 5.5C24 9 19 14 12 21Z"/>`;
  heartWrap.appendChild(svg);
  setTimeout(()=>svg.remove(), 3000);
}
setInterval(spawnFloatHeart, 800);

// MediaPipe 手势
let handsDetector;
async function initHand(){
  const hands = new Hands({locateFile: file=>`https://cdn.jsdelivr.net/npm/@mediapipe/hands/${file}`});
  hands.setOptions({
    maxNumHands:1,
    modelComplexity:1,
    minDetectionConfidence:0.6,
    minTrackingConfidence:0.6
  });
  hands.onResults(onHandResult);
  const camera = new Camera(video, {
    onFrame: async ()=>await hands.send({image:video}),
    width:640, height:480
  });
  camera.start().then(()=>video.style.display='block');
  handsDetector = hands;
}
let lastGesture = '';
function onHandResult(res){
  if(!res.multiHandLandmarks.length) return;
  const lm = res.multiHandLandmarks[0];
  const thumb = lm[4];
  const index = lm[8];
  const mid = lm[12];
  const ring = lm[16];
  const pinky = lm[20];
  const palm = lm[0];
  const isOpen = index.y < palm.y && mid.y < palm.y && ring.y < palm.y && pinky.y < palm.y;
  const isFist = index.y > palm.y && mid.y > palm.y && ring.y > palm.y && pinky.y > palm.y;
  if(isOpen && lastGesture !== 'open'){
    particles.forEach(p=>p.scatterOut());
    lastGesture = 'open';
  }else if(isFist && lastGesture !== 'fist'){
    particles.forEach(p=>p.gatherIn());
    lastGesture = 'fist';
  }
}
initHand().catch(e=>console.log("摄像头初始化失败，手势不可用"));

// 渲染循环
function render(){
  ctx.fillStyle = 'rgba(0,0,0,0.08)';
  ctx.fillRect(0,0,window.innerWidth, window.innerHeight);

  // 雪花
  snows.forEach(s=>{
    s.update();
    ctx.beginPath();
    ctx.arc(s.x, s.y, s.sz, 0, Math.PI*2);
    ctx.fillStyle = 'rgba(255,255,255,0.7)';
    ctx.fill();
  })

  // 粒子树
  particles.forEach(p=>{
    const pos = p.update(mouseRotY);
    const alpha = Math.min(1, pos.scale * 0.85);
    ctx.beginPath();
    ctx.arc(pos.screenX, pos.screenY, p.size * pos.scale, 0, Math.PI*2);
    ctx.fillStyle = `rgba(${currentColor.r},${currentColor.g},${currentColor.b},${alpha})`;
    ctx.fill();
  })
  requestAnimationFrame(render);
}
render();
</script>
</body>
</html>

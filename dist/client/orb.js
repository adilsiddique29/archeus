/* Original archeus Clinical orb fragment shader, retained for the private welcome preview. */
(() => {
  const vertexSource = 'attribute vec2 a; void main() { gl_Position = vec4(a, 0.0, 1.0); }';
  const fragmentSource = `precision highp float;
uniform vec2 u_res; uniform float u_time,u_level,u_open,u_orbR,u_dir,u_shift; uniform vec3 u_col;
float hash(vec2 p){vec3 p3=fract(vec3(p.xyx)*0.1031);p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);}
float vnoise(vec2 p){vec2 i=floor(p),f=fract(p),u=f*f*f*(f*(f*6.0-15.0)+10.0);
  return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),u.x),u.y);}
float fbm(vec2 p){float v=0.0,a=0.5;for(int i=0;i<3;i++){v+=a*vnoise(p);p*=2.0;a*=0.5;}return v;}
vec3 aces(vec3 x){return clamp((x*(2.51*x+0.03))/(x*(2.43*x+0.59)+0.14),0.0,1.0);}
vec3 triCol(float u){vec3 vlo=vec3(0.60,0.38,1.0),blu=vec3(0.26,0.55,1.0),cyn=vec3(0.25,0.90,1.0);
  vec3 r=mix(vlo,blu,smoothstep(0.0,0.5,u));return mix(r,cyn,smoothstep(0.5,1.0,u));}
void main(){
  vec2 p=(gl_FragCoord.xy-0.5*u_res)/u_res.y;
  float t=u_time,open=u_open,lv=u_level;
  vec3 col=vec3(0.0);float orbCover=0.0;
  float W=mix(u_orbR*1.08,0.66,smoothstep(0.42,0.85,open));
  float esc=smoothstep(0.34,0.74,open);
  float sh=u_shift*smoothstep(0.35,0.85,open);
  vec2 q=vec2(p.x+sh,p.y);
  float infl=1.0+0.55*smoothstep(0.10,0.55,open);
  float stx=mix(1.0,2.5,smoothstep(0.35,0.88,open));
  float sty=mix(1.0,0.40,smoothstep(0.38,0.88,open));
  vec2 pb=vec2((p.x+sh)/(infl*stx),p.y/(infl*sty));
  float rs=u_orbR/0.135;
  float amp=(0.040+0.15*lv)*mix(0.45*rs,1.0,smoothstep(0.0,0.50,open));
  float env=smoothstep(W,W*0.5,abs(q.x));
  float actg=smoothstep(0.0,0.35,open+lv*0.5);
  float field=0.0,ridge=0.0,fil=0.0;
  for(int i=0;i<3;i++){float fi=float(i);float sx=q.x/max(W,0.001);
    float fy=(fi-1.0)*amp*0.58*env+amp*env*(sin(sx*3.4+t*0.62+fi*2.1)*0.5+sin(sx*1.8-t*0.38+fi*1.3)*0.42+(fbm(vec2(sx*1.1+fi*3.0,t*0.14))-0.5)*0.5);
    float d=abs(p.y-fy);float aa=1.2/u_res.y;float lobe=exp(-d*d/0.0048);
    float spine=1.0-smoothstep(0.0020-aa,0.0020+aa*1.5,d);field+=lobe*env;ridge+=spine*env;fil+=exp(-d*d/0.00012)*env;}
  field+=exp(-p.y*p.y/0.0040)*env*mix(0.16,0.55,smoothstep(0.0,0.50,open));
  vec3 base=mix(triCol(clamp(p.y/(0.040*rs)+0.5+0.18*sin(q.x*2.0+t*0.40),0.0,1.0)),u_col,smoothstep(0.50,0.78,open)*0.45);
  float conv=smoothstep(1.8,3.2,field);
  vec3 wcol=mix(base,vec3(1.0),clamp((conv+ridge*0.55)*actg,0.0,1.0));
  float vEnv=exp(-p.y*p.y/mix(0.0017*rs*rs,0.013,smoothstep(0.0,0.50,open)));
  float Rorb=u_orbR;float dr0=length(p);
  float wvis=0.40+0.62*smoothstep(0.0,0.48,open+lv*0.45);float wclip=smoothstep(0.55,0.82,open);
  col+=wcol*(field*0.5+ridge*0.40+fil*0.10)*vEnv*wvis*wclip;
  float scEnv=exp(-p.y*p.y/mix(0.0032*rs*rs,0.016,smoothstep(0.0,0.5,open)));
  vec3 scCol=mix(triCol(clamp(p.y/(0.050*rs)+0.5+0.15*sin(q.x*1.7-t*0.33),0.0,1.0)),u_col,smoothstep(0.5,0.78,open)*0.45);
  col+=scCol*env*scEnv*0.038*wvis*wclip;
  float closed=1.0-smoothstep(0.62,0.84,open);
  if(closed>0.004){float aaM=1.5/u_res.y;float dre=length(pb);
    float inside=1.0-smoothstep(Rorb-aaM,Rorb+aaM,dre);orbCover=inside*closed;
    float nz=sqrt(max(0.0,1.0-(dre/Rorb)*(dre/Rorb)));vec3 N=vec3(pb/Rorb,nz);
    float up=clamp(dot(N,normalize(vec3(0.0,0.62,0.79))),0.0,1.0);
    vec3 sheen=vec3(0.10,0.13,0.20)*(pow(up,2.4)*0.35+pow(up,6.0)*pow(1.0-nz,0.9)*1.35)*0.35;
    vec3 bodyFill=vec3(0.009,0.011,0.020)*nz;
    float botGlow=pow(clamp(-N.y,0.0,1.0),1.5)*pow(1.0-nz,2.2)*0.5;
    float ee=(dre-Rorb*0.984)/(Rorb*0.013);float rimLine=exp(-ee*ee);
    float lensGate=(1.0-smoothstep(0.58,0.80,open));
    float Rl=Rorb*(1.0+0.04*sin(t*4.59));float fx=clamp(pb.x/Rl,-1.0,1.0);
    float envL=pow(max(1.0-fx*fx,0.0),2.9);
    float midY=Rl*0.072*sin(t*4.96)+Rl*0.05*fx*sin(t*0.90+0.5);float sweep=Rl*0.10*sin(t*4.96+1.10);
    float thick=1.0+0.12*sin(t*12.57);float cxn=clamp((pb.x-sweep)/Rl,-1.0,1.0);float envC=pow(max(1.0-cxn*cxn,0.0),2.9);
    float topE=midY+Rl*(0.42*envC+0.060*envL*sin(fx*2.6+t*1.40))*thick;
    float botE=midY-Rl*(0.40*pow(envL,1.2)+0.050*envL*sin(fx*2.2-t*1.10+1.7))*thick;
    float span=max(topE-botE,1e-4);float v=clamp((pb.y-botE)/span,0.0,1.0);
    float inLens=smoothstep(botE-Rl*0.020,botE+Rl*0.035,pb.y)*(1.0-smoothstep(topE-Rl*0.05,topE+Rl*0.035,pb.y));
    float ev=0.5+0.5*sin(t*1.15);vec3 cIce=vec3(0.66,0.93,1.0);
    vec3 c2=mix(cIce,vec3(0.78,0.70,1.0),ev*0.45);vec3 c3=mix(vec3(0.46,0.56,1.0),vec3(0.60,0.40,1.0),ev*0.55);
    vec3 c4=mix(vec3(0.46,0.20,1.0),vec3(0.30,0.45,1.0),ev*0.40);
    float hx=1.0-clamp(abs(pb.x-sweep)/(Rl*0.34),0.0,1.0);float wWhite=pow(max(hx,0.0),0.6);
    vec3 gcol=mix(c4,c3,smoothstep(0.04,0.40,v));gcol=mix(gcol,c2,smoothstep(0.46,0.68,v));
    gcol=mix(gcol,mix(cIce,vec3(1.10),wWhite),smoothstep(0.62,0.88,v));
    float lum=0.42+1.25*smoothstep(0.52,0.96,v)+0.34*smoothstep(0.42,0.12,v);
    float tipFade=1.0-smoothstep(0.86,0.995,abs(fx));float lensBoost=1.0+0.9*smoothstep(0.0,0.45,open)+0.5*lv;
    vec3 lens=gcol*(inLens*lum)*tipFade*lensGate*lensBoost;
    float dTop=max((pb.y-topE)/Rl,0.0);float dBot=max((botE-pb.y)/Rl,0.0);
    vec3 bleed=mix(cIce,vec3(1.0),wWhite*0.5)*0.42*exp(-dTop/0.22)*step(0.001,dTop)*pow(envC,1.5)+c4*0.30*exp(-dBot/0.26)*step(0.001,dBot)*pow(envL,0.6);
    bleed*=lensGate;
    float limbW=exp(-pow((abs(fx)-1.0)/0.22,2.0))*exp(-pow((pb.y-midY)/(Rl*0.22),2.0));
    vec3 rimC=(fx<0.0)?vec3(0.56,0.50,1.0):vec3(0.46,0.55,0.82);
    vec3 rim=rimC*rimLine*limbW*(1.30*lensGate+0.35)+c4*0.35*botGlow*rimLine*lensGate;
    float lensMask=mix(inside*closed,1.0,esc);float closedFill=1.0-smoothstep(0.55,0.80,open);
    col+=(bodyFill+sheen)*inside*closedFill+(lens+bleed)*lensMask+rim*inside*closed*closed;}
  float beat=exp(-pow((open-0.68)/0.12,2.0))*u_dir;col*=1.0+0.35*beat;
  float rr=u_orbR*(1.0+1.9*smoothstep(0.50,0.88,open));float re=(dr0-rr)/(u_orbR*0.15);
  col+=vec3(0.65,0.75,1.0)*exp(-re*re)*beat*0.20*(1.0-smoothstep(0.58,0.86,open));
  col=aces(col*1.08);
  float ign=fract(52.9829189*fract(0.06711056*gl_FragCoord.x+0.00583715*gl_FragCoord.y+fract(t*0.61)));
  col+=(ign-0.5)/255.0;
  float oa=clamp(max(dot(col,vec3(0.35,0.5,0.45))*2.6,orbCover*0.62),0.0,1.0);
  gl_FragColor=vec4(col,oa);}`;
  const uniformNames = ['u_res', 'u_time', 'u_level', 'u_open', 'u_orbR', 'u_dir', 'u_shift', 'u_col'];
  const idleColor = [0.27, 0.80, 1.0];

  function compileShader(gl, type, source) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    if (gl.getShaderParameter(shader, gl.COMPILE_STATUS)) return shader;
    const message = gl.getShaderInfoLog(shader);
    gl.deleteShader(shader);
    throw new Error(message);
  }

  function createLens(canvas, options = {}) {
    const attributes = { alpha: true, antialias: false, premultipliedAlpha: false, preserveDrawingBuffer: true };
    const gl = canvas.getContext('webgl', attributes) || canvas.getContext('experimental-webgl', attributes);
    if (!gl) return null;

    const program = gl.createProgram();
    const shaders = [];
    try {
      shaders.push(compileShader(gl, gl.VERTEX_SHADER, vertexSource));
      shaders.push(compileShader(gl, gl.FRAGMENT_SHADER, fragmentSource));
      for (const shader of shaders) gl.attachShader(program, shader);
      gl.linkProgram(program);
      if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
    } catch {
      gl.deleteProgram(program);
      return null;
    } finally {
      for (const shader of shaders) gl.deleteShader(shader);
    }

    gl.useProgram(program);
    const buffer = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    const position = gl.getAttribLocation(program, 'a');
    gl.enableVertexAttribArray(position);
    gl.vertexAttribPointer(position, 2, gl.FLOAT, false, 0, 0);

    const uniforms = Object.fromEntries(uniformNames.map(name => [name, gl.getUniformLocation(program, name)]));
    gl.uniform1f(uniforms.u_open, 0);
    gl.uniform1f(uniforms.u_dir, 0);
    gl.uniform1f(uniforms.u_shift, 0);
    gl.uniform3fv(uniforms.u_col, idleColor);

    return {
      draw(cssWidth, cssHeight, diameter, seconds) {
        // Options: maxScale and maxPixels raise the drawing resolution; level(seconds) sets how lively the wave is.
        const resolution = Math.min(window.devicePixelRatio || 1, options.maxScale || 1.6, (options.maxPixels || 780) / Math.max(cssWidth, cssHeight));
        const width = Math.max(1, Math.round(cssWidth * resolution));
        const height = Math.max(1, Math.round(cssHeight * resolution));
        if (canvas.width !== width || canvas.height !== height) {
          canvas.width = width;
          canvas.height = height;
        }
        gl.viewport(0, 0, width, height);
        gl.uniform2f(uniforms.u_res, width, height);
        gl.uniform1f(uniforms.u_orbR, diameter / 2);
        gl.uniform1f(uniforms.u_time, seconds);
        gl.uniform1f(uniforms.u_level, options.level ? options.level(seconds) : 0.05 + 0.04 * Math.sin(seconds * 1.1));
        gl.drawArrays(gl.TRIANGLES, 0, 3);
      },
      dispose() {
        gl.deleteBuffer(buffer);
        gl.deleteProgram(program);
      },
    };
  }

  window.mountArcheusOrb = function mountArcheusOrb(root, options = {}) {
    const canvas = document.createElement('canvas');
    const still = document.createElement('img');
    canvas.className = 'archeus-orb__canvas';
    still.className = 'archeus-orb__still';
    still.alt = '';
    still.draggable = false;
    still.src = 'assets/orb.png';
    root.classList.add('archeus-orb');
    root.setAttribute('aria-hidden', 'true');
    root.append(still, canvas);

    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
    let lens = null;
    let active = true;
    let frameId = 0;
    let lastFrame = null;
    let elapsed = 0.85;
    let diameter = 0.58;
    let cssWidth = 0;
    let cssHeight = 0;

    function scheduleFrame() {
      if (!lens || frameId || document.hidden || !cssWidth || !cssHeight) return;
      frameId = requestAnimationFrame(render);
    }

    function render(timestamp) {
      frameId = 0;
      if (!lens || document.hidden) return;
      if (lastFrame !== null && active && !reducedMotion.matches) {
        elapsed += (options.speed || 0.16) * Math.min(0.05, (timestamp - lastFrame) / 1000);
      }
      lastFrame = timestamp;
      lens.draw(cssWidth, cssHeight, diameter, elapsed);
      root.classList.add('archeus-orb--live');
      if (active && !reducedMotion.matches) scheduleFrame();
    }

    function resize() {
      cssWidth = canvas.clientWidth;
      cssHeight = canvas.clientHeight;
      const renderedDiameter = still.clientHeight;
      if (renderedDiameter && cssHeight) diameter = renderedDiameter / cssHeight;
      scheduleFrame();
    }

    function loadLens() {
      try {
        lens = createLens(canvas, options);
      } catch {
        lens = null;
      }
      resize();
    }

    function stopFrame() {
      cancelAnimationFrame(frameId);
      frameId = 0;
      lastFrame = null;
    }

    function handleVisibility() {
      if (document.hidden) stopFrame();
      else scheduleFrame();
    }

    function handleMotionChange() {
      stopFrame();
      scheduleFrame();
    }

    function handleContextLoss(event) {
      event.preventDefault();
      stopFrame();
      lens = null;
      root.classList.remove('archeus-orb--live');
    }

    const observer = new ResizeObserver(resize);
    observer.observe(root);
    canvas.addEventListener('webglcontextlost', handleContextLoss);
    canvas.addEventListener('webglcontextrestored', loadLens);
    document.addEventListener('visibilitychange', handleVisibility);
    reducedMotion.addEventListener('change', handleMotionChange);
    loadLens();

    return {
      setActive(nextActive) {
        if (active === nextActive) return;
        active = nextActive;
        stopFrame();
        if (active) scheduleFrame();
      },
      destroy() {
        stopFrame();
        observer.disconnect();
        canvas.removeEventListener('webglcontextlost', handleContextLoss);
        canvas.removeEventListener('webglcontextrestored', loadLens);
        document.removeEventListener('visibilitychange', handleVisibility);
        reducedMotion.removeEventListener('change', handleMotionChange);
        lens?.dispose();
        lens = null;
        root.classList.remove('archeus-orb', 'archeus-orb--live');
        root.removeAttribute('aria-hidden');
        canvas.remove();
        still.remove();
      },
    };
  };
})();

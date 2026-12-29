import sys
p = sys.argv[1] if len(sys.argv) > 1 else 'build/web/index.html'
s = open(p).read()
if 'loadwrap' not in s:
    extra = '''
<style>
#loadwrap{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;
background:radial-gradient(circle at 50% 45%, #0a0c0d 0%, #000 70%);z-index:50;font-family:Georgia,serif;}
#loadtitle{color:#b9b2a0;font-size:34px;letter-spacing:10px;text-align:center;opacity:.9;
text-shadow:0 0 18px rgba(140,180,170,.25);animation:flick 6s infinite;}
#loadsub{color:#4d5150;font-size:12px;letter-spacing:4px;margin-top:14px;font-family:monospace}
#loadpct{color:#7d8a86;font-size:13px;margin-top:26px;font-family:monospace;letter-spacing:2px}
#loadbar{width:220px;height:2px;background:#1a1d1c;margin-top:10px}
#loadbarfill{height:2px;width:0%;background:#7d8a86;transition:width .2s}
@keyframes flick{0%,100%{opacity:.92}47%{opacity:.92}48%{opacity:.35}49%{opacity:.9}52%{opacity:.5}53%{opacity:.92}}
</style>
<div id="loadwrap">
	<div id="loadtitle">THE FORGOTTEN WARD</div>
	<div id="loadsub">ST. AURELIA'S HOSPITAL</div>
	<div id="loadbar"><div id="loadbarfill"></div></div>
	<div id="loadpct">0%</div>
</div>
<script>
(function(){
	var wrap=document.getElementById('loadwrap');
	var pct=document.getElementById('loadpct');
	var bar=document.getElementById('loadbarfill');
	// first visit: the service worker needs one reload to provide the isolation headers
	if(!window.crossOriginIsolated && navigator.serviceWorker && location.search.indexOf('coi=1')<0){
		setTimeout(function(){
			if(!window.crossOriginIsolated){ location.replace(location.pathname + '?coi=1'); }
		}, 1800);
	}
	var t=setInterval(function(){
		var st=document.getElementById('status');
		var p=document.getElementById('status-progress');
		var c=document.querySelector('canvas');
		if(p&&p.max&&p.value>0){
			var v=Math.round((p.value/p.max)*100);
			pct.textContent=v+'%';
			bar.style.width=v+'%';
		}
		var started=(st&&(st.style.visibility==='hidden'||st.style.display==='none'))||(c&&c.width>320);
		if(started){wrap.style.display='none';clearInterval(t);}
	},120);
})();
</script>
'''
    s = s.replace('</body>', extra + '\n</body>')
if 'coi-serviceworker.js' not in s:
    s = s.replace('\t\t<meta charset="utf-8">', '\t\t<meta charset="utf-8">\n\t\t<script src="coi-serviceworker.js"></script>', 1)
import time, re
v = str(int(time.time()))
s = re.sub(r'"index\.pck(\?v=\d+)?"', '"index.pck?v=%s"' % v, s)
open(p, 'w').write(s)
print('patched', p)

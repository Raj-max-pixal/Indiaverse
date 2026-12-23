"""Packs the two big files of the browser build and teaches the page to unpack them while they load. Usage: pack_web.py build/web"""
import gzip, pathlib, sys
o = pathlib.Path(sys.argv[1])
for n in ("index.pck", "index.wasm"):
    with open(o / n, "rb") as a: d = gzip.compress(a.read(), 9 if n.endswith("wasm") else 7, mtime=0)
    k = 60_000_000 if n.endswith("pck") else len(d); assert len(d) - k < 99e6 and k < 99e6, "too big for GitHub"      # GitHub takes files up to 100 MB: the pack travels in two pieces
    (o / (n + ".bin")).write_bytes(d[:k]); (o / n).unlink()
    if n.endswith("pck"): (o / (n + ".bin2")).write_bytes(d[k:])
js = """<script>
(() => { const real = window.fetch; window.fetch = async (u, ...a) => {
  const s = String(u && u.url || u).split('?')[0]; if (!/index\\.(pck|wasm)$/.test(s)) return real(u, ...a);
  const r = await real(s + '.bin', ...a); if (!r.ok) return r; let rd = r.body.getReader(), more = s.endsWith('pck');
  const body = new ReadableStream({async pull(c) { for (;;) {
    const {done, value} = await rd.read(); if (!done) { c.enqueue(value); return; }
    if (!more) { c.close(); return; }
    more = false; const q = await real(s + '.bin2', ...a); if (!q.ok) throw new Error('second part missing'); rd = q.body.getReader();
  } }});
  return new Response(body.pipeThrough(new DecompressionStream('gzip')), {status: 200, headers: {'Content-Type': s.endsWith('wasm') ? 'application/wasm' : 'application/octet-stream'}});
}; })();
</script>
"""
h = (o / "index.html").read_text(); assert h.count("<script") >= 2; i = h.index("<script"); (o / "index.html").write_text(h[:i] + js + h[i:])
# first visit: install the worker that isolates the page (needed for threads), wait until it runs, then load once more
h = (o / "index.html").read_text(); a = h.index("\t\tif (GODOT_CONFIG['serviceWorker'] &&"); b = h.index("\t} else {\n\t\tsetStatusMode('progress');"); assert a < b
h = h[:a] + """\t\tconst n = +(sessionStorage.getItem('tries') || 0);
		if ('serviceWorker' in navigator && n < 3) {
			sessionStorage.setItem('tries', n + 1);
			navigator.serviceWorker.register('index.service.worker.js').then(() => navigator.serviceWorker.ready).then(() => window.location.reload(), (e) => displayFailureNotice(e));
		} else {
			displayFailureNotice('This browser cannot run the game. Use a current Chrome, Edge or Firefox on a computer, not in a private window.\\nMissing: ' + missing.join(', '));
		}
""" + h[b:]
h = h.replace("setStatusMode('progress');\n\t\tengine", "sessionStorage.removeItem('tries'); setStatusMode('progress');\n\t\tengine", 1); (o / "index.html").write_text(h)
# an older visit's worker keeps old files: ask for the new one before starting. Then: how far the download is, phones held upright, full screen on phones
h = (o / "index.html").read_text(); i = h.index("\t\tengine.startGame({"); h = h[:i] + "\t\tfresh().then(() => " + h[i:].lstrip("\t"); j = h.index("}, displayFailureNotice);", i); h = h[:j] + "}, displayFailureNotice));" + h[j + len("}, displayFailureNotice);"):]
h = h.replace("const engine = new Engine(GODOT_CONFIG);", """const engine = new Engine(GODOT_CONFIG);
const note = document.createElement('div'); note.id = 'note'; note.textContent = 'INDIAVERSE is starting…'; document.getElementById('status').appendChild(note);
const phone = /Android|iPhone|iPad|Mobile/.test(navigator.userAgent);
async function fresh() {
	try {
		const r = await navigator.serviceWorker.getRegistration(); if (!r) return;
		await Promise.race([r.update(), new Promise((k) => setTimeout(k, 4000))]); const w = r.installing || r.waiting; if (!w || sessionStorage.getItem('renewed')) return;
		note.textContent = 'A new version is ready. Loading it…'; sessionStorage.setItem('renewed', 1);
		await Promise.race([new Promise((k) => { const f = () => { if (w.state === 'activated') k(); }; w.onstatechange = f; f(); }), new Promise((k) => setTimeout(k, 15000))]); location.reload(); await new Promise(() => {});
	} catch (e) { console.warn(e); }
}
if (phone) document.addEventListener('pointerup', () => { if (!document.fullscreenElement && document.documentElement.requestFullscreen) document.documentElement.requestFullscreen().then(() => screen.orientation.lock('landscape')).catch(() => {}); });""", 1)
h = h.replace("if (current > 0 && total > 0) {", "if (current > 0 && total > 0) {\n\t\t\t\t\tnote.textContent = current < total ? 'Downloading the game: ' + Math.floor(current / total * 100) + '%. Only the first visit takes this long.' : 'Starting the game. This can take a minute, please wait…';", 1)
h = h.replace("</style>", """#note { font: 600 18px 'Segoe UI', Roboto, sans-serif; color: #ffb81f; text-align: center; padding: 0 1.5rem; }
#turn { display: none; }
@media (orientation: portrait) and (pointer: coarse) { #turn { display: flex; position: fixed; inset: 0; z-index: 9; background: #180e15; color: #ffb81f; font: 700 22px 'Segoe UI', Roboto, sans-serif; align-items: center; justify-content: center; text-align: center; padding: 2rem; } }
		</style>""", 1).replace("<noscript>", '<div id="turn">Turn your phone sideways to play INDIAVERSE</div>\n\t\t<noscript>', 1)
(o / "index.html").write_text(h)
w = o / "index.service.worker.js"; t = w.read_text().replace("self.addEventListener('install', (event) => {", "self.addEventListener('install', (event) => {\n\tself.skipWaiting();", 1).replace("cache.addAll(CACHED_FILES)", "cache.addAll(CACHED_FILES.map((f) => new Request(f, {cache: 'reload'})))", 1); assert "cache: 'reload'" in t and "skipWaiting();\n" in t; t = t.replace('"index.pck"', '"index.pck.bin","index.pck.bin2"').replace('"index.wasm"', '"index.wasm.bin"'); w.write_text(t)

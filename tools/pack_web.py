"""Packs the two big files of the browser build and teaches the page to unpack them while they load. Usage: pack_web.py build/web"""
import gzip, pathlib, sys
o = pathlib.Path(sys.argv[1])
for n in ("index.pck", "index.wasm"):
    with open(o / n, "rb") as a: d = gzip.compress(a.read(), 9 if n.endswith("wasm") else 7, mtime=0)
    (o / (n + ".bin")).write_bytes(d); (o / n).unlink(); assert len(d) < 99e6, "too big for GitHub"
js = """<script>
(() => { const real = window.fetch; window.fetch = async (u, ...a) => {
  const s = String(u && u.url || u).split('?')[0]; if (!/index\\.(pck|wasm)$/.test(s)) return real(u, ...a);
  const r = await real(s + '.bin', ...a); if (!r.ok) return r;
  return new Response(r.body.pipeThrough(new DecompressionStream('gzip')), {status: 200, headers: {'Content-Type': s.endsWith('wasm') ? 'application/wasm' : 'application/octet-stream'}});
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
w = o / "index.service.worker.js"; t = w.read_text(); t = t.replace('"index.pck"', '"index.pck.bin"').replace('"index.wasm"', '"index.wasm.bin"'); w.write_text(t)

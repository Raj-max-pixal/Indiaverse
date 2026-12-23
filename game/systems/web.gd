class_name Web extends RefCounted
## The browser version: places are fetched when you travel to them; webcam add-on and World Maker stay on Windows.
const DIR := "user://web/"
static var _base := ""
static func on() -> bool: return OS.has_feature("web")
static func base() -> String:
	if _base == "": _base = str(JavaScriptBridge.eval("new URL('places/', document.baseURI).href", true))
	return _base
## Downloads one place. told(fraction) is called while it runs. "" when all is well, otherwise what went wrong.
static func fetch(id: String, node: Node, told: Callable) -> String:
	DirAccess.make_dir_recursive_absolute(DIR)
	var ver := str(ProjectSettings.get_setting("application/config/version")); if FileAccess.file_exists(DIR + id + ".ok") and FileAccess.get_file_as_string(DIR + id + ".ok") == ver: return ""
	for f in DirAccess.get_files_at(DIR): DirAccess.remove_absolute(DIR + f)      # one place at a time; the browser keeps the rest in its cache
	for x in [".occ", ".sea", ".place"]:
		var r := HTTPRequest.new(); r.process_mode = Node.PROCESS_MODE_ALWAYS; r.accept_gzip = false; node.add_child(r); var got := []; r.request_completed.connect(func(a, b, _c, d): got.append_array([a, b, d]))
		if r.request(base() + id + x + "?v=" + ver) != OK: r.queue_free(); return "The browser refused the download."
		while got.is_empty():
			if x == ".place": told.call(clampf(r.get_downloaded_bytes() / maxf(r.get_body_size(), 6e6), 0, 1))
			await node.get_tree().process_frame
		r.queue_free(); if x == ".sea" and got[1] == 404: continue
		if got[0] != HTTPRequest.RESULT_SUCCESS or got[1] != 200: return "The place could not be downloaded (%d). Check the connection and try again." % got[1]
		var f := FileAccess.open(DIR + id + x, FileAccess.WRITE); if f == null: return "The browser has no room left for this place."
		f.store_buffer(got[2]); f.close()
	var k := FileAccess.open(DIR + id + ".ok", FileAccess.WRITE); if k: k.store_string(ver); k.close()
	return ""
## A link such as .../?place=nagercoil opens straight in that town.
static func wish() -> String:
	if not on(): return ""
	var q := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('place') || ''", true)); return q if Place.index().has(q) else ""

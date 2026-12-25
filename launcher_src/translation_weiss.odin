// translation_weiss.odin -- translation packs (translation.odin), what is LIGHTNING RETURNS': the languages, where its
// text is, and the game-data mods made of a pack (XRC_MOD_DIR: src/runtime/hle_kernel32_io.c, the changed entries read
// as if appended to the archives).
// LR's text: each region's sys/white_img2<r>.win32.bin (r = a English voices, v Japanese), listed by the encrypted
// sys/filelist2<r> (filelist2.odin, XIII-2's scheme): txtres/<kind>/<name>/txtres_<lang>.ztr, the same .ztr as XIII's
// (2026-12-01: all 168 English files read). The zones' own lists (zone/filelist_zNNNN<r>, in white_img2<r>) hold no text.
// The compiled files are stored (not compressed: size = csize), as the game's own uncompressed entries.
package launcher

import "core:compress/deflate"
import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strings"
import "core:time"

TL_GAME :: "LR"
TL_TITLE :: "LIGHTNING RETURNS: FINAL FANTASY XIII"
// the languages a pack can replace (all eight of SUBTITLE_IDS: LR's archives have each one's text) and the files'
// suffix (as XIII's: jp us uk it gr fr sp ru kr ck ch)
TL_LANGS :: [8][2]string{{"english", "us"}, {"japanese", "jp"}, {"french", "fr"}, {"german", "gr"}, {"italian", "it"}, {"spanish", "sp"}, {"koreana", "kr"}, {"tchinese", "ch"}}

tl_mods_dir :: proc() -> string {return data_path("mods")}

// the file the game opens for weiss_data/<rel>: HD Textures' copy when on and it has one, else the install's
@(private = "file")
tl_game_file :: proc(rel: string) -> string {
	if settings.hd_on {
		if d := hd_dir(); d != "" {if p := pjoin({d, rel}, context.temp_allocator); file_exists(p) {return p}}
	}
	return pjoin({settings.game_dir, "weiss_data", rel}, context.temp_allocator)
}

tl_list :: proc(list_rel: string) -> (l: Fl2_List, why: string) {
	lp := tl_game_file(list_rel)
	raw, rerr := os.read_entire_file(lp, context.temp_allocator)
	if rerr != nil {return {}, fmt.tprintf("cannot read %s", lp)}
	dec, derr := fl2_decrypt(raw)
	if derr == "" {derr = fl2_parse(dec, &l)}
	if derr != "" {return {}, fmt.tprintf("%s: %s", lp, derr)}
	return l, ""
}
@(private = "file")
tl_entry :: proc(f: ^os.File, e: Fl2_Entry) -> (data: []u8, ok: bool) {
	if e.csize > 64 << 20 || e.size > 64 << 20 {return}
	buf := make([]u8, int(e.csize), context.temp_allocator)
	n, err := os.read_at(f, buf, i64(e.pos) * 0x800)
	if err != nil || n != len(buf) {return}
	if e.size == e.csize {return buf, true}
	out := make([dynamic]u8, context.temp_allocator)
	if deflate.decompress_zlib_from_bytes(&out, buf, int(e.size)) != nil || len(out) != int(e.size) {return}
	return out[:], true
}

// every text file of the language (Export Text)
tl_each_text :: proc(t: ^Task, sfx: string, x: ^Tl_Export) {
	for r in ([2]string{"a", "v"}) {
		list_rel, arc_rel := fmt.tprintf("sys/filelist2%s.win32.bin", r), fmt.tprintf("sys/white_img2%s.win32.bin", r)
		if !file_exists(tl_game_file(list_rel)) {continue}
		l, why := tl_list(list_rel)
		if why != "" {logf(t, "%s", why); continue}
		f, ferr := os.open(tl_game_file(arc_rel))
		if ferr != nil {continue}
		defer os.close(f)
		for e, k in l.entries {
			if t.failed {return}
			key, ok := tl_text_key(e.path, sfx)
			if !ok || x.seen[key] {continue}
			set_status(t, (f32(k) / f32(max(len(l.entries), 1)) + (r == "v" ? 1 : 0)) / 2, "Exporting the %s text (%d files)", x.lang, x.n)
			if data, dok := tl_entry(f, e); dok {tl_export_one(x, key, data)}
		}
	}
}

// the mods folder for the chosen pack (each region's text list and archive: the list, whole, with the changed entries
// pointing past the archive's end, and <archive>.xrcext with them; xrc_mods.txt), kept while the pack and the
// install's files are the same (xrc_mods.key). true: the .cfg is to name it
tl_make :: proc(log: ^strings.Builder) -> bool {
	dir := tl_mods_dir()
	manifest := pjoin({dir, "xrc_mods.txt"}, context.temp_allocator)
	keyf := pjoin({dir, "xrc_mods.key"}, context.temp_allocator)
	_, on := tl_chosen()
	kz := kz_files() // (Kaizo, dev launchers only -- else none: kaizo.odin; its tables edited here too, the same overlay)
	if (!on && len(kz) == 0) || settings.game_dir == "" {_ = os.remove(manifest); _ = os.remove(keyf); return false}
	key := strings.builder_make(context.temp_allocator)
	fmt.sbprintf(&key, "translation 1 hd %v\n", settings.hd_on)
	if on {tl_cache_key(&key)}
	for _, f in kz {
		fi, err := os.stat(f, context.temp_allocator)
		if err != nil {fmt.sbprintf(&key, "kaizo %s -\n", f)} else {fmt.sbprintf(&key, "kaizo %s %d %d\n", f, fi.size, time.to_unix_nanoseconds(fi.modification_time))}
	}
	for r in ([2]string{"a", "v"}) {
		for la in kz_archives(r) {for rel in la {
			if len(kz) == 0 && !strings.contains(rel, "2") {continue} // (translations: the white_img2 archives' lists alone)
			p := tl_game_file(rel)
			fi, err := os.stat(p, context.temp_allocator)
			if err != nil {fmt.sbprintf(&key, "%s -\n", p)} else {fmt.sbprintf(&key, "%s %d %d\n", p, fi.size, time.to_unix_nanoseconds(fi.modification_time))}
		}}
	}
	if old, err := os.read_entire_file(keyf, context.temp_allocator); err == nil && string(old) == strings.to_string(key) && file_exists(manifest) {return true}
	_ = os.remove(manifest)
	_ = os.remove(keyf)
	tl: Tl_Text
	if on {
		ok: bool
		tl, ok = tl_load(log)
		if !ok {return false}
	}
	m := strings.builder_make(context.temp_allocator)
	for r in ([2]string{"a", "v"}) {
		for la in kz_archives(r) {
			list_rel, arc_rel := la[0], la[1]
			text := on && list_rel == fmt.tprintf("sys/filelist2%s.win32.bin", r) // (the text: the white_img2 archives')
			if !text && len(kz) == 0 {continue}
			if !file_exists(tl_game_file(list_rel)) || !file_exists(tl_game_file(arc_rel)) {continue}
			if !tl_archive(log, &m, &tl, dir, list_rel, arc_rel, text, kz) {return false}
		}
	}
	if strings.builder_len(m) == 0 {return false}
	if !make_dirs(dir) || os.write_entire_file(manifest, m.buf[:]) != nil {fmt.sbprintf(log, "translation: cannot write in %s\n", dir); return false}
	_ = os.write_entire_file(keyf, key.buf[:])
	return true
}

// one archive's list and .xrcext (as AlbaRecomp's megapatch.odin mp_archive)
@(private = "file")
tl_archive :: proc(log, m: ^strings.Builder, tl: ^Tl_Text, dir, list_rel, arc_rel: string, text: bool, kz: map[string]string) -> bool {
	l, why := tl_list(list_rel)
	if why != "" {fmt.sbprintf(log, "translation: %s\n", why); return false}
	ap := tl_game_file(arc_rel)
	f, ferr := os.open(ap)
	if ferr != nil {fmt.sbprintf(log, "translation: cannot open %s\n", ap); return false}
	defer os.close(f)
	base, serr := os.file_size(f)
	if serr != nil || base % 0x800 != 0 {fmt.sbprintf(log, "translation: %s is not of 2048-byte sectors\n", ap); return false}
	ext := make([dynamic]u8, context.temp_allocator)
	append(&ext, ..transmute([]u8)string("XRCEXT01"))
	for k in 0 ..< 8 {append(&ext, u8(u64(base) >> uint(8 * k)))}
	n := 0
	for &e in l.entries {
		data: []u8
		if kzf, has_kz := kz[e.path]; has_kz { 	// (Kaizo's tables: kaizo.odin)
			old, dok := tl_entry(f, e)
			if !dok {fmt.sbprintf(log, "Kaizo: cannot read %s from %s\n", e.path, arc_rel); return false}
			t, terr := os.read_entire_file(kzf, context.temp_allocator)
			if terr != nil {fmt.sbprintf(log, "Kaizo: cannot read %s\n", kzf); return false}
			if !kz_apply(e.path, string(t), old, log) {return false}
			data = old
		} else if !text {
			continue
		} else if src, has := tl.files[e.path]; has {
			d, rerr := os.read_entire_file(src, context.temp_allocator)
			if rerr != nil {fmt.sbprintf(log, "translation: cannot read %s\n", src); return false}
			data = d
		} else {
			key, ok := tl_text_key(e.path, tl.sfx)
			if !ok || key not_in tl.text {continue}
			old, dok := tl_entry(f, e)
			if !dok {fmt.sbprintf(log, "translation: cannot read %s from %s\n", e.path, arc_rel); return false}
			data = tl_compile(tl, e.path, old)
			if data == nil {continue}
		}
		for (u64(len(ext) - 16) + u64(base)) % 0x800 != 0 {append(&ext, 0)}
		e.pos = (u64(len(ext) - 16) + u64(base)) / 0x800
		e.size, e.csize = u64(len(data)), u64(len(data))
		append(&ext, ..data)
		n += 1
	}
	if n == 0 {return true}
	nl, berr := fl2_build(&l)
	if berr != "" {fmt.sbprintf(log, "translation: %s: %s\n", list_rel, berr); return false}
	enc := fl2_encrypt(nl)
	defer delete(enc)
	if !make_dirs(pjoin({dir, filepath.dir(list_rel)}, context.temp_allocator)) ||
	   os.write_entire_file(pjoin({dir, list_rel}, context.temp_allocator), enc) != nil ||
	   os.write_entire_file(pjoin({dir, fmt.tprintf("%s.xrcext", arc_rel)}, context.temp_allocator), ext[:]) != nil {
		fmt.sbprintf(log, "translation: cannot write in %s\n", dir)
		return false
	}
	fmt.sbprintf(m, "%s %s %d\n", list_rel, arc_rel, base)
	if text {fmt.sbprintf(log, "translation %s: %d files in %s\n", tl.pack.name, n, arc_rel)} else {fmt.sbprintf(log, "Kaizo: %d tables in %s\n", n, arc_rel)}
	return true
}

// the .cfg's XRC_MOD_DIR (this computer's game only)
tl_cfg_line :: proc(b: ^strings.Builder) {
	log := strings.builder_make(context.temp_allocator)
	ok := tl_make(&log)
	if strings.builder_len(log) > 0 {fmt.eprint(strings.to_string(log))}
	if ok {fmt.sbprintf(b, "XRC_MOD_DIR=%s\n", tl_mods_dir())}
	when KAIZO_DEV {if kz_active() && !dp_kaizo_on() {fmt.sbprintf(b, "XRC_KAIZO_MODE=1\n")}} // (Kaizo, dev launchers: the runtime's gating -- kaizo.odin)
}

// Kaizo (DEV / TESTING ONLY -- 2026-12-11; not in release launchers: only a launcher built with -define:KAIZO=true has
// it, `sh launcher/build.sh windows -define:KAIZO=true`). LIGHTNING RETURNS' side of WhiteRecomp's KAIZO MODE
// scaffolding: the battle tables (db/resident: enemies, abilities, damage, statuses, constants, ...) edited as text and
// put into the game through the game-data overlay of mods.odin (mods_make / mods_archive: changed tables in
// <data>/mods/sys/*.xrcext, the filelist swapped in) -- the install never changes.
//
//   --kaizo-dump [DIR]   the Kaizo tables as text into DIR (default <data>/kaizo_dump), and DIR/tables.txt: every
//                        db/resident table of the archives (where each is), without a window
//   --kaizo              <data>/mods made with <data>/kaizo/*.txt applied, without a window
//
// Kaizo is on when <data>/kaizo/ holds a table file: <name>.txt edits db/resident/<name>.wdb (copy the dumped files you
// edit there, or only their blocks / lines you change). `[record]` then `field = value`, the table's own field names
// (!structitem: s string, u unsigned, i signed, f float; digits = width in bits); only values that differ from the
// game's are applied, after Hard Mode's edits; a string field takes a string the table already has. The .cfg gets
// XRC_KAIZO_MODE=1 (the runtime's gating). Not done yet (WhiteRecomp has them): a title row and save mark, AI
// behaviour, hot reload, new records, English names.
package launcher

import "core:compress/deflate"
import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"

KAIZO_DEV :: #config(KAIZO, false)

// the folder the tables' texts are in: the Data Packs tab's (the pack in use, compiled: datapack_game.odin; kz_from: one being
// checked), else a dev launcher's <data>/kaizo
kz_from: string
kz_dir :: proc() -> string {return kz_from != "" ? kz_from : dp_kaizo_on() ? dp_cache("out", "kaizo") : data_path("kaizo")}
kz_allowed :: proc() -> bool {return KAIZO_DEV || kz_from != "" || dp_kaizo_on()}
// the table a kaizo file edits ("bt_chara_spec.txt" -> "db/resident/bt_chara_spec.wdb")
kz_table_of :: proc(file: string) -> string {return fmt.tprintf("db/resident/%s.wdb", file[:len(file) - 4])}
// the kaizo files there are (table path -> file)
kz_files :: proc() -> map[string]string {
	m := make(map[string]string, allocator = context.temp_allocator)
	if !kz_allowed() {return m}
	d, err := os.open(kz_dir())
	if err != nil {return m}
	defer os.close(d)
	fis, _ := os.read_dir(d, -1, context.temp_allocator)
	for fi in fis {if strings.has_suffix(fi.name, ".txt") && fi.type != .Directory {m[kz_table_of(fi.name)] = pjoin({kz_dir(), fi.name}, context.temp_allocator)}}
	return m
}
kz_active :: proc() -> bool {return len(kz_files()) > 0}
// (the tables the dump writes: every db/resident/bt_*.wdb, and these)
kz_dumped :: proc(path: string) -> bool {
	if !strings.has_prefix(path, "db/resident/") || !strings.has_suffix(path, ".wdb") {return false}
	b := path[len("db/resident/"):]
	return strings.has_prefix(b, "bt_") || strings.contains(b, "damage") || strings.contains(b, "status") || strings.contains(b, "chara") || b == "ai.wdb"
}

kw_rd_be32 :: proc(d: []u8, o: int) -> u32 {return u32(d[o]) << 24 | u32(d[o + 1]) << 16 | u32(d[o + 2]) << 8 | u32(d[o + 3])}
kw_wr_be32 :: proc(d: []u8, o: int, v: u32) {d[o] = u8(v >> 24); d[o + 1] = u8(v >> 16); d[o + 2] = u8(v >> 8); d[o + 3] = u8(v)}

kw_Wpd :: struct {
	d:      []u8,
	recs:   [dynamic]kw_Wpd_Rec, // (the records: not the "!" ones)
	subs:   map[string]kw_Wpd_Rec, // (every record by name, "!" ones too)
	str:    []u8, // (!!string)
	flds:   map[string]kw_Fld, // (each field's place)
	arrays: map[string]kw_Str_Array, // (a packed string field's offsets)
}
kw_Wpd_Rec :: struct {
	name:      string,
	off, size: int,
}
kw_Fld :: struct {word, bit, width: int, kind: u8, ok: bool}
kw_Str_Array :: struct {off, per, bits: int}

// the records of a WPD (also wdbpack.bin's tables); ok false: not one
kw_wpd_records :: proc(d: []u8) -> (recs: [dynamic]kw_Wpd_Rec, ok: bool) {
	if len(d) < 16 || string(d[:3]) != "WPD" {return}
	n := int(kw_rd_be32(d, 4))
	if n > (len(d) - 16) / 32 {return}
	recs = make([dynamic]kw_Wpd_Rec, context.temp_allocator)
	for i in 0 ..< n {
		e := d[16 + 32 * i:][:32]
		l := 0
		for l < 16 && e[l] != 0 {l += 1}
		off, size := int(kw_rd_be32(e, 16)), int(kw_rd_be32(e, 20))
		if off > len(d) || size > len(d) - off {return}
		append(&recs, kw_Wpd_Rec{string(e[:l]), off, size})
	}
	return recs, true
}
// a table: its records, fields and strings (d changed in place by the setters)
kw_wpd_open :: proc(d: []u8) -> (w: kw_Wpd, ok: bool) {
	all := kw_wpd_records(d) or_return
	w.d = d
	w.recs = make([dynamic]kw_Wpd_Rec, context.temp_allocator)
	w.subs = make(map[string]kw_Wpd_Rec, allocator = context.temp_allocator)
	w.flds = make(map[string]kw_Fld, allocator = context.temp_allocator)
	w.arrays = make(map[string]kw_Str_Array, allocator = context.temp_allocator)
	for r in all {
		w.subs[r.name] = r
		if !strings.has_prefix(r.name, "!") {append(&w.recs, r)}
	}
	if s, has := w.subs["!!string"]; has {w.str = d[s.off:][:s.size]}
	// each word's kind
	kinds: []u8
	if t, has := w.subs["!!strtypelistb"]; has {
		kinds = d[t.off:][:t.size]
	} else if t2, has2 := w.subs["!!strtypelist"]; has2 {
		kinds = make([]u8, t2.size / 4, context.temp_allocator)
		for k in 0 ..< len(kinds) {kinds[k] = u8(kw_rd_be32(d, t2.off + 4 * k))}
	} else {return}
	si, has_si := w.subs["!structitem"]
	if !has_si {return}
	names := strings.split(strings.trim_right(string(d[si.off:][:si.size]), "\x00"), "\x00", context.temp_allocator)
	width :: proc(n: string) -> int {
		k := 1
		for k < len(n) && n[k] >= '0' && n[k] <= '9' {k += 1}
		if k == 1 {return 32}
		v, _ := strconv.parse_int(n[1:k])
		return clamp(v, 1, 32)
	}
	fi := 0
	packed_s := make([dynamic]string, context.temp_allocator)
	for kind, word in kinds {
		if fi >= len(names) {break}
		if kind != 0 {
			w.flds[names[fi]] = {word, 0, 32, kind, true}
			fi += 1
			continue
		}
		bit := 0
		for fi < len(names) {
			n := width(names[fi])
			if bit + n > 32 {break}
			w.flds[names[fi]] = {word, bit, n, 0, true}
			if len(names[fi]) > 0 && names[fi][0] == 's' {append(&packed_s, names[fi])}
			bit += n
			fi += 1
			if bit == 32 {break}
		}
	}
	// the packed string fields' offset lists
	if a, has_a := w.subs["!!strArray"]; has_a {
		inf, has_i := w.subs["!!strArrayInfo"]
		lst, has_l := w.subs["!!strArrayList"]
		if has_i && has_l && inf.size >= 4 {
			per, bits := int(d[inf.off + 2]), int(d[inf.off + 3])
			for n, k in packed_s {
				if 4 * k + 4 > lst.size || per == 0 || bits == 0 {break}
				w.arrays[n] = {a.off + int(kw_rd_be32(d, lst.off + 4 * k)), per, bits}
			}
		}
	}
	return w, true
}
// a record's field (0: none)
kw_fld_get :: proc(w: ^kw_Wpd, r: kw_Wpd_Rec, name: string) -> u32 {
	f, has := w.flds[name]
	if !has || 4 * f.word + 4 > r.size {return 0}
	v := kw_rd_be32(w.d, r.off + 4 * f.word) >> uint(f.bit)
	return f.width >= 32 ? v : v & (u32(1) << uint(f.width) - 1)
}
kw_fld_get_signed :: proc(w: ^kw_Wpd, r: kw_Wpd_Rec, name: string) -> i32 {
	f := w.flds[name]
	v := kw_fld_get(w, r, name)
	if f.width < 32 && f.width > 0 && v >> uint(f.width - 1) != 0 {return i32(v) - i32(u32(1) << uint(f.width))}
	return i32(v)
}
kw_fld_set :: proc(w: ^kw_Wpd, r: kw_Wpd_Rec, name: string, v: u32) {
	f, has := w.flds[name]
	if !has || 4 * f.word + 4 > r.size {return}
	at := r.off + 4 * f.word
	mask: u32 = f.width >= 32 ? 0xffffffff : (u32(1) << uint(f.width) - 1) << uint(f.bit)
	kw_wr_be32(w.d, at, (kw_rd_be32(w.d, at) &~ mask) | (v << uint(f.bit) & mask))
}
kw_fld_max :: proc(w: ^kw_Wpd, name: string) -> u32 {f := w.flds[name]; return f.width >= 32 ? 0xffffffff : u32(1) << uint(f.width) - 1}
kw_fld_has :: proc(w: ^kw_Wpd, names: ..string) -> bool {for n in names {if n not_in w.flds {return false}}; return true}
// a string at an offset of !!string
kw_wpd_cstr :: proc(w: ^kw_Wpd, off: u32) -> string {
	if int(off) >= len(w.str) {return ""}
	s := w.str[off:]
	l := 0
	for l < len(s) && s[l] != 0 {l += 1}
	return string(s[:l])
}
// a string field's text (packed: through its offset list)
kw_fld_str :: proc(w: ^kw_Wpd, r: kw_Wpd_Rec, name: string) -> string {
	v := kw_fld_get(w, r, name)
	if a, has := w.arrays[name]; has {
		at := a.off + 4 * (int(v) / a.per)
		if at + 4 > len(w.d) {return ""}
		sh := uint((int(v) % a.per) * a.bits)
		v = (kw_rd_be32(w.d, at) >> sh) & (u32(1) << uint(a.bits) - 1)
	}
	return kw_wpd_cstr(w, v)
}
kw_rec_by_name :: proc(w: ^kw_Wpd, name: string) -> (kw_Wpd_Rec, bool) {
	for r in w.recs {if r.name == name {return r, true}}
	return {}, false
}


// a field's value as text (the dump's and the parser's form)
kz_show :: proc(w: ^kw_Wpd, r: kw_Wpd_Rec, name: string, f: kw_Fld) -> string {
	if name[0] == 's' || f.kind == 2 {return fmt.tprintf("%q", kw_fld_str(w, r, name))}
	if f.kind == 1 {
		v := kw_fld_get(w, r, name)
		return fmt.tprintf("%v", transmute(f32)v)
	}
	if name[0] == 'i' {return fmt.tprintf("%d", kw_fld_get_signed(w, r, name))}
	return fmt.tprintf("%d", kw_fld_get(w, r, name))
}
// the fields in record order (word, bit)
kz_fields :: proc(w: ^kw_Wpd) -> []string {
	ns := make([dynamic]string, context.temp_allocator)
	for n in w.flds {append(&ns, n)}
	ctx_flds = w.flds
	slice.sort_by(ns[:], proc(a, b: string) -> bool {
		fa, fb := ctx_flds[a], ctx_flds[b]
		return fa.word != fb.word ? fa.word < fb.word : fa.bit < fb.bit
	})
	return ns[:]
}
@(private = "file")
ctx_flds: map[string]kw_Fld // (kz_fields' sort: the table's fields)

// one table as text
kz_dump_table :: proc(b: ^strings.Builder, path: string, w: ^kw_Wpd) {
	fs := kz_fields(w)
	fmt.sbprintf(b, "# Kaizo (LIGHTNING RETURNS, dev) -- %s as the game has it: %d records.\n", path, len(w.recs))
	fmt.sbprintf(b, "# Copy to <data>/kaizo/ and edit; keep only what you change. `[record]`, then `field = value`.\n")
	fmt.sbprintf(b, "# Fields (word.bit:width): ")
	for n, k in fs {f := w.flds[n]; fmt.sbprintf(b, "%s%s %d.%d:%d", k > 0 ? ", " : "", n, f.word, f.bit, f.width)}
	fmt.sbprintf(b, "\n")
	for r in w.recs {
		fmt.sbprintf(b, "\n[%s]\n", r.name)
		for n in fs {
			f := w.flds[n]
			if 4 * f.word + 4 > r.size {continue}
			fmt.sbprintf(b, "%s = %s\n", n, kz_show(w, r, n, f))
		}
	}
}

// a string field's value: the index (packed: into its list) of an existing string; ok false: the table lacks it
kz_str_value :: proc(w: ^kw_Wpd, name, s: string) -> (v: u32, ok: bool) {
	if a, has := w.arrays[name]; has {
		f := w.flds[name]
		for i in u32(0) ..< u32(1) << uint(min(f.width, 20)) {
			at := a.off + 4 * (int(i) / a.per)
			if at + 4 > len(w.d) {break}
			sh := uint((int(i) % a.per) * a.bits)
			o := (kw_rd_be32(w.d, at) >> sh) & (u32(1) << uint(a.bits) - 1)
			if kw_wpd_cstr(w, o) == s {return i, true}
		}
		return 0, false
	}
	// (an offset into !!string)
	for o := 0; o < len(w.str); {
		e := o
		for e < len(w.str) && w.str[e] != 0 {e += 1}
		if string(w.str[o:e]) == s {return u32(o), true}
		o = e + 1
	}
	return 0, false
}

// one table's edits (text) applied to d; log: each change. false: an error (said in the log)
kz_apply :: proc(path: string, text: string, d: []u8, log: ^strings.Builder) -> bool {
	w, ok := kw_wpd_open(d)
	if !ok {fmt.sbprintf(log, "Kaizo: %s is not a table it reads\n", path); return false}
	rec: kw_Wpd_Rec
	have := false
	n := 0
	for raw, ln in strings.split_lines(text, context.temp_allocator) {
		l := strings.trim_space(raw)
		if h := strings.index(l, " #"); h >= 0 && strings.count(l[:h], "\"") % 2 == 0 {l = strings.trim_space(l[:h])}
		if l == "" || l[0] == '#' {continue}
		if l[0] == '[' && l[len(l) - 1] == ']' {
			rec, have = kw_rec_by_name(&w, l[1:len(l) - 1])
			if !have {fmt.sbprintf(log, "Kaizo: %s line %d: no record %s\n", path, ln + 1, l); return false}
			continue
		}
		eq := strings.index_byte(l, '=')
		if eq < 0 || !have {fmt.sbprintf(log, "Kaizo: %s line %d: not `field = value` under a [record]\n", path, ln + 1); return false}
		name, val := strings.trim_space(l[:eq]), strings.trim_space(l[eq + 1:])
		f, hf := w.flds[name]
		if !hf || 4 * f.word + 4 > rec.size {fmt.sbprintf(log, "Kaizo: %s line %d: no field %s\n", path, ln + 1, name); return false}
		old := kz_show(&w, rec, name, f)
		if val == old {continue} // (as the game has it: nothing to change -- also a text the list below lacks, "")
		v: u32
		if name[0] == 's' || f.kind == 2 {
			s, _, uerr := strconv.unquote_string(val, context.temp_allocator)
			if uerr != nil {fmt.sbprintf(log, "Kaizo: %s line %d: %s takes a quoted string\n", path, ln + 1, name); return false}
			sv, found := kz_str_value(&w, name, s)
			if !found {fmt.sbprintf(log, "Kaizo: %s line %d: %q cannot be used for %s: only texts this table already has\n", path, ln + 1, s, name); return false}
			v = sv
		} else if f.kind == 1 {
			x, xok := strconv.parse_f32(val)
			if !xok {fmt.sbprintf(log, "Kaizo: %s line %d: %s takes a number\n", path, ln + 1, name); return false}
			v = transmute(u32)x
		} else {
			x, xok := strconv.parse_i64(val)
			if !xok {fmt.sbprintf(log, "Kaizo: %s line %d: %s takes a whole number\n", path, ln + 1, name); return false}
			mx := i64(kw_fld_max(&w, name))
			lo: i64 = name[0] == 'i' ? -(mx + 1) / 2 : 0
			hi: i64 = name[0] == 'i' ? mx / 2 : mx
			if x < lo || x > hi {fmt.sbprintf(log, "Kaizo: %s line %d: %s is %d..%d\n", path, ln + 1, name, lo, hi); return false}
			v = u32(x)
		}
		if kw_fld_get(&w, rec, name) & kw_fld_max(&w, name) == v & kw_fld_max(&w, name) {continue}
		kw_fld_set(&w, rec, name, v)
		fmt.sbprintf(log, "Kaizo: %s [%s] %s: %s -> %s\n", path[strings.last_index_byte(path, '/') + 1:], rec.name, name, old, kz_show(&w, rec, name, f))
		n += 1
	}
	if n == 0 {fmt.sbprintf(log, "Kaizo: %s: nothing differs from the game\n", path)}
	return true
}


// the archives of a region (r: "a" English voices, "v" Japanese): list and archive, as weiss_data/sys has them
kz_archives :: proc(r: string) -> [3][2]string {
	return {
		{fmt.tprintf("sys/filelist%s.win32.bin", r), fmt.tprintf("sys/white_img%s.win32.bin", r)},
		{fmt.tprintf("sys/filelist2%s.win32.bin", r), fmt.tprintf("sys/white_img2%s.win32.bin", r)},
		{fmt.tprintf("sys/filelist_scr%s.win32.bin", r), fmt.tprintf("sys/white_scr%s.win32.bin", r)},
	}
}
// an entry of an archive (stored, or zlib)
kz_entry :: proc(f: ^os.File, e: Fl2_Entry) -> (data: []u8, ok: bool) {
	if e.csize > 64 << 20 || e.size > 64 << 20 {return}
	buf := make([]u8, int(e.csize), context.temp_allocator)
	n, err := os.read_at(f, buf, i64(e.pos) * 0x800)
	if err != nil || n != len(buf) {return}
	if e.size == e.csize {return buf, true}
	out := make([dynamic]u8, context.temp_allocator)
	if deflate.decompress_zlib_from_bytes(&out, buf, int(e.size)) != nil || len(out) != int(e.size) {return}
	return out[:], true
}

// --kaizo-dump: the Kaizo tables (the first archive that has a table: its copy), and tables.txt
kz_dump :: proc(dir: string) -> bool {
	if !make_dirs(dir) {fmt.eprintln("kaizo: cannot make", dir); return false}
	done := make(map[string]bool, allocator = context.temp_allocator)
	list := strings.builder_make(context.temp_allocator)
	for r in ([2]string{"a", "v"}) {
		for la in kz_archives(r) {
			l, why := tl_list(la[0])
			if why != "" {fmt.eprintln("kaizo:", why); continue}
			af, aerr := os.open(kz_game_file(la[1]))
			if aerr != nil {continue}
			defer os.close(af)
			for e in l.entries {
				if !strings.has_prefix(e.path, "db/") {continue}
				fmt.sbprintf(&list, "%s\t%s\t%d\n", e.path, la[1], e.size)
				if !kz_dumped(e.path) || e.path in done {continue}
				d, ok := kz_entry(af, e)
				if !ok {fmt.eprintln("kaizo: cannot read", e.path); continue}
				w, wok := kw_wpd_open(d)
				if !wok {fmt.eprintln("kaizo: not a table:", e.path); done[e.path] = true; continue}
				b := strings.builder_make(context.temp_allocator)
				kz_dump_table(&b, e.path, &w)
				base := e.path[len("db/resident/"):]
				out := pjoin({dir, fmt.tprintf("%s.txt", base[:len(base) - 4])}, context.temp_allocator)
				if os.write_entire_file(out, b.buf[:]) != nil {fmt.eprintln("kaizo: cannot write", out); return false}
				fmt.printfln("kaizo: %s (%s) -> %s (%d records)", e.path, la[1], out, len(w.recs))
				done[e.path] = true
			}
		}
	}
	_ = os.write_entire_file(pjoin({dir, "tables.txt"}, context.temp_allocator), list.buf[:])
	return len(done) > 0
}
// the file the game opens for weiss_data/<rel>: HD Textures' copy when on and it has one, else the install's
kz_game_file :: proc(rel: string) -> string {
	if settings.hd_on {
		if d := hd_dir(); d != "" {if p := pjoin({d, rel}, context.temp_allocator); file_exists(p) {return p}}
	}
	return pjoin({settings.game_dir, "weiss_data", rel}, context.temp_allocator)
}

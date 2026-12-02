// Finding the player's LIGHTNING RETURNS FINAL FANTASY XIII (a Steam install) and checking that its LRFF13.exe is the version the
// bundled code was translated from: the same check the game makes when it starts (src/runtime/xrc_rt.c), a FNV-1a 64
// over the data sections, with the ranges and the hash read from the bundled dispatch table (gen/xrc_table.c).
package launcher

import "core:crypto/sha2"
import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:slice"
import "core:strconv"
import "core:strings"

GAME_FOLDER :: "LIGHTNING RETURNS FINAL FANTASY XIII"

game_exe :: proc(dir: string) -> string {return pjoin({dir, "LRFF13.exe"}, context.temp_allocator)}
movie_dir :: proc(dir: string) -> string {return pjoin({dir, "weiss_data", "movie"}, context.temp_allocator)}

is_game_dir :: proc(dir: string) -> bool {return dir != "" && file_exists(game_exe(dir))}

// Steam's install folders (each with steamapps/)
@(private = "file")
steam_roots :: proc() -> [dynamic]string {
	r := make([dynamic]string, context.temp_allocator)
	home := os.get_env("HOME", context.temp_allocator)
	when ODIN_OS == .Windows {
		if p := steam_path_from_registry(); p != "" {append(&r, p)}
		for env in ([]string{"ProgramFiles(x86)", "ProgramFiles"}) {
			if v := os.get_env(env, context.temp_allocator); v != "" {append(&r, pjoin({v, "Steam"}, context.temp_allocator))}
		}
	} else when ODIN_OS == .Darwin {
		append(&r, pjoin({home, "Library", "Application Support", "Steam"}, context.temp_allocator))
	} else {
		append(&r, pjoin({home, ".steam", "steam"}, context.temp_allocator))
		append(&r, pjoin({home, ".local", "share", "Steam"}, context.temp_allocator))
		append(&r, pjoin({home, ".var", "app", "com.valvesoftware.Steam", ".local", "share", "Steam"}, context.temp_allocator))
	}
	return r
}

// Every Steam library: the roots, and the "path" entries of their steamapps/libraryfolders.vdf.
@(private = "file")
steam_libraries :: proc() -> [dynamic]string {
	libs := make([dynamic]string, context.temp_allocator)
	for root in steam_roots() {
		append(&libs, root)
		d, err := os.read_entire_file(pjoin({root, "steamapps", "libraryfolders.vdf"}, context.temp_allocator), context.temp_allocator)
		if err != nil {continue}
		for line in strings.split_lines(string(d), context.temp_allocator) {
			l := strings.trim_space(line)
			if !strings.has_prefix(l, "\"path\"") {continue}
			v := strings.trim_space(l[6:])
			if len(v) < 2 || v[0] != '"' {continue}
			p, _ := strings.replace_all(v[1:len(v) - 1], `\\`, `\`, context.temp_allocator)
			append(&libs, p)
		}
	}
	return libs
}

find_game :: proc() -> string {
	for lib in steam_libraries() {
		d := pjoin({lib, "steamapps", "common", GAME_FOLDER}, context.temp_allocator)
		if is_game_dir(d) {return strings.clone(d)}
	}
	// (a regional edition installed under another folder name: any folder of a library that holds the game)
	for lib in steam_libraries() {
		list, err := os.read_all_directory_by_path(pjoin({lib, "steamapps", "common"}, context.temp_allocator), context.temp_allocator)
		if err != nil {continue}
		for e in list {if is_game_dir(e.fullpath) {return strings.clone(e.fullpath)}}
	}
	return ""
}

// Steam's record of an install: steamapps/appmanifest_<app>.acf (two folders above it) whose "installdir" is the
// install's folder name -- the regional editions are told apart there. The runtime does the same
// (src/runtime/host_steam.c host_steam_manifest). Its path (temp), or "".
steam_manifest :: proc(game: string) -> string {
	name := filepath.base(game)
	context.allocator = context.temp_allocator // (filepath.dir allocates)
	steamapps := filepath.dir(filepath.dir(game))
	installdir :: proc(acf: string) -> string {
		d, err := os.read_entire_file(acf, context.temp_allocator)
		if err != nil {return ""}
		for line in strings.split_lines(string(d), context.temp_allocator) {
			l := strings.trim_space(line)
			if !strings.has_prefix(l, "\"installdir\"") {continue}
			v := strings.trim_space(l[12:])
			if len(v) >= 2 && v[0] == '"' && v[len(v) - 1] == '"' {return v[1:len(v) - 1]}
		}
		return ""
	}
	na := pjoin({steamapps, "appmanifest_345350.acf"}, context.temp_allocator)
	if strings.equal_fold(installdir(na), name) {return na}
	list, err := os.read_all_directory_by_path(steamapps, context.temp_allocator)
	if err != nil {return ""}
	for e in list {
		if strings.has_prefix(e.name, "appmanifest_") && strings.has_suffix(e.name, ".acf") && strings.equal_fold(installdir(e.fullpath), name) {return e.fullpath}
	}
	return ""
}

// The Steam release's exe, as SHA-256 (the whole file: the runtime checks the translated code's own data hash again at
// start)
GAME_EXE_SHA256 :: "31a2bc59d305075f0e8eacee4f65f413a3205186b52b786d9f3a9db8aec1cf93"

check_game_exe :: proc(exe: string) -> (ok: bool, why: string, edition: string) {
	d, err := os.read_entire_file(exe, context.temp_allocator)
	if err != nil {return false, "it cannot be read", ""}
	if len(d) < 0x400 || d[0] != 'M' || d[1] != 'Z' {return false, "it is not a Windows program", ""}
	sum: [32]u8
	c: sha2.Context_256
	sha2.init_256(&c)
	sha2.update(&c, d)
	sha2.final(&c, sum[:])
	hex := strings.builder_make(context.temp_allocator)
	for b in sum {fmt.sbprintf(&hex, "%02x", b)}
	if strings.to_string(hex) != GAME_EXE_SHA256 {
		return false, fmt.tprintf("a different version of the game or a modified copy, SHA-256 %s…. This launcher needs the Steam release's own %s: in Steam, Properties > Installed Files > Verify integrity of game files", strings.to_string(hex)[:16], filepath.base(exe)), ""
	}
	return true, "", "EN"
}

@(private = "file")
steam_path_from_registry :: proc() -> string {return registry_steam_path()}

// (Linux) the wine of each Proton Steam has: steamapps/common/Proton* in every library (the microSD card's too) and
// compatibilitytools.d/* (GE-Proton and the like) in Steam's folders. Proton 5.13 on keeps it in files/bin, older
// ones in dist/bin. Convert Movies uses it when no other Wine is installed: on a Steam Deck, SteamOS's system
// partition is read-only and too small for Wine's packages (and an update would wipe them), while any Deck that runs
// FF13 through Steam already has a Proton. Newest-looking name first.
proton_wines :: proc() -> [dynamic]string {
	dirs := make([dynamic]string, context.temp_allocator)
	add :: proc(dirs: ^[dynamic]string, parent: string, prefix: string) {
		list, err := os.read_all_directory_by_path(parent, context.temp_allocator)
		if err != nil {return}
		for e in list {if strings.has_prefix(e.name, prefix) {append(dirs, e.fullpath)}}
	}
	when ODIN_OS == .Linux {
		for lib in steam_libraries() {add(&dirs, pjoin({lib, "steamapps", "common"}, context.temp_allocator), "Proton")}
		for root in steam_roots() {add(&dirs, pjoin({root, "compatibilitytools.d"}, context.temp_allocator), "")}
	}
	slice.sort_by(dirs[:], proc(a, b: string) -> bool {return filepath.base(a) > filepath.base(b)})
	wines := make([dynamic]string, context.temp_allocator)
	for d in dirs {
		for sub in ([]string{"files", "dist"}) {
			p := pjoin({d, sub, "bin", "wine"}, context.temp_allocator)
			if file_exists(p) {append(&wines, p); break}
		}
	}
	return wines
}

// (Linux) when wine is a Proton's (files/bin/wine or dist/bin/wine beside a proton script): its files (dist) folder,
// whose libraries it needs (Steam normally gives it them through LD_LIBRARY_PATH: wine.odin wine_cmd); else ""
proton_dir :: proc(wine: string) -> string {
	up :: proc(p: string) -> string {i := strings.last_index_byte(p, '/'); return i > 0 ? p[:i] : p}
	files := up(up(wine)) // (.../files)
	if b := filepath.base(files); b != "files" && b != "dist" {return ""}
	if !file_exists(pjoin({up(files), "proton"}, context.temp_allocator)) {return ""}
	return files
}

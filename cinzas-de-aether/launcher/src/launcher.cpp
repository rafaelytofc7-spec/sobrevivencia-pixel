// Cinzas de Aether - lancador Windows de arquivo unico (v1.1).
// Tela inicial simples em portugues: Jogar / Novo mundo / Como jogar.
// Extrai/atualiza o jogo em %LOCALAPPDATA%\CinzasDeAether preservando
// worlds/ (progresso) e aplica a configuracao amigavel no minetest.conf
// existente sem apagar as demais escolhas do jogador.
// "Jogar" abre direto no mundo salvo (luanti.exe --world <pasta> --go),
// sem passar pelas telas tecnicas de criacao de mundo do motor.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <knownfolders.h>
#include <algorithm>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <random>
#include <string>
#include <system_error>
#include <utility>
#include <vector>

namespace fs = std::filesystem;

#ifndef CINZAS_VERSION
#define CINZAS_VERSION "1.1.0"
#endif

static const wchar_t* kDefaultWorld = L"Blocos Procedurais";
static const int ID_PLAY = 101;
static const int ID_NEW = 102;
static const int ID_HELP = 103;
static const int ID_QUIT = 104;

static HWND g_hwnd = nullptr;
static HWND g_status = nullptr;
static HWND g_btn_play = nullptr;
static HWND g_btn_new = nullptr;
static HWND g_btn_help = nullptr;
static HWND g_btn_quit = nullptr;
static HBITMAP g_header = nullptr;
static HFONT g_font_big = nullptr;
static HFONT g_font_mid = nullptr;
static HFONT g_font_small = nullptr;
static bool g_busy = true;
static fs::path g_install;

static void pump() {
    MSG msg;
    while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) {
        TranslateMessage(&msg);
        DispatchMessageW(&msg);
    }
}

static void set_status(const std::wstring& text) {
    if (g_status) {
        SetWindowTextW(g_status, text.c_str());
        UpdateWindow(g_status);
    }
    pump();
}

static void set_buttons_enabled(bool enabled) {
    g_busy = !enabled;
    for (HWND b : {g_btn_play, g_btn_new, g_btn_help, g_btn_quit}) {
        if (b) EnableWindow(b, enabled ? TRUE : FALSE);
    }
    if (enabled && g_btn_play) SetFocus(g_btn_play);
    pump();
}

static std::wstring quote(const std::wstring& s) { return L"\"" + s + L"\""; }

static bool run_hidden_wait(std::wstring cmdline) {
    STARTUPINFOW si{};
    si.cb = sizeof(si);
    si.dwFlags = STARTF_USESHOWWINDOW;
    si.wShowWindow = SW_HIDE;
    PROCESS_INFORMATION pi{};
    if (!CreateProcessW(nullptr, cmdline.data(), nullptr, nullptr, FALSE,
                        CREATE_NO_WINDOW, nullptr, nullptr, &si, &pi)) {
        return false;
    }
    for (;;) {
        DWORD r = MsgWaitForMultipleObjects(1, &pi.hProcess, FALSE, 100, QS_ALLINPUT);
        if (r == WAIT_OBJECT_0 || r == WAIT_FAILED) break;
        pump();
    }
    DWORD code = 1;
    GetExitCodeProcess(pi.hProcess, &code);
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return code == 0;
}

static fs::path local_app_data() {
    PWSTR raw = nullptr;
    if (SUCCEEDED(SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr, &raw)) && raw) {
        fs::path p(raw);
        CoTaskMemFree(raw);
        return p;
    }
    wchar_t buf[MAX_PATH];
    DWORD n = GetEnvironmentVariableW(L"LOCALAPPDATA", buf, MAX_PATH);
    if (n > 0 && n < MAX_PATH) return fs::path(buf);
    n = GetTempPathW(MAX_PATH, buf);
    if (n > 0 && n < MAX_PATH) return fs::path(buf);
    return fs::path(L".");
}

static std::string read_text_file(const fs::path& p) {
    std::ifstream in(p, std::ios::binary);
    if (!in) return {};
    return std::string(std::istreambuf_iterator<char>(in), std::istreambuf_iterator<char>());
}

static bool write_text_file(const fs::path& p, const std::string& s) {
    std::error_code ec;
    fs::create_directories(p.parent_path(), ec);
    std::ofstream out(p, std::ios::binary | std::ios::trunc);
    if (!out) return false;
    out << s;
    return static_cast<bool>(out);
}

static std::string to_utf8(const std::wstring& w) {
    if (w.empty()) return {};
    int n = WideCharToMultiByte(CP_UTF8, 0, w.c_str(), -1, nullptr, 0, nullptr, nullptr);
    if (n <= 1) return {};
    std::string s(static_cast<size_t>(n - 1), '\0');
    WideCharToMultiByte(CP_UTF8, 0, w.c_str(), -1, s.data(), n, nullptr, nullptr);
    return s;
}

static std::wstring from_utf8(const std::string& s) {
    if (s.empty()) return {};
    int n = MultiByteToWideChar(CP_UTF8, 0, s.c_str(), -1, nullptr, 0);
    if (n <= 1) return {};
    std::wstring w(static_cast<size_t>(n - 1), L'\0');
    MultiByteToWideChar(CP_UTF8, 0, s.c_str(), -1, w.data(), n);
    return w;
}

static std::string trim(const std::string& s) {
    size_t a = s.find_first_not_of(" \t\r\n");
    if (a == std::string::npos) return {};
    size_t b = s.find_last_not_of(" \t\r\n");
    return s.substr(a, b - a + 1);
}

// Aplica pares chave=valor num arquivo de configuracao estilo Luanti,
// preservando todas as outras linhas (escolhas do jogador, semente etc.).
static bool apply_settings(const fs::path& file,
                           const std::vector<std::pair<std::string, std::string>>& kv) {
    std::string content = read_text_file(file);
    std::vector<std::string> lines;
    size_t pos = 0;
    while (pos <= content.size()) {
        size_t nl = content.find('\n', pos);
        if (nl == std::string::npos) { lines.push_back(content.substr(pos)); break; }
        lines.push_back(content.substr(pos, nl - pos));
        pos = nl + 1;
        if (pos == content.size()) break;
    }
    std::vector<bool> done(kv.size(), false);
    for (auto& line : lines) {
        std::string t = trim(line);
        if (t.empty() || t[0] == '#') continue;
        size_t eq = t.find('=');
        if (eq == std::string::npos) continue;
        std::string key = trim(t.substr(0, eq));
        for (size_t i = 0; i < kv.size(); ++i) {
            if (key == kv[i].first) {
                line = kv[i].first + " = " + kv[i].second;
                done[i] = true;
            }
        }
    }
    for (size_t i = 0; i < kv.size(); ++i) {
        if (!done[i]) lines.push_back(kv[i].first + " = " + kv[i].second);
    }
    std::string out;
    for (auto& l : lines) { out += trim(l) == "" && &l == &lines.back() ? "" : l + "\n"; }
    if (!out.empty() && out.back() != '\n') out += "\n";
    return write_text_file(file, out);
}

// Configuracao amigavel e leve para PC comum (reconfiguracao 1.1).
static void apply_friendly_config(const fs::path& install) {
    apply_settings(install / L"minetest.conf", {
        {"language", "pt_BR"},
        {"default_game", "blocos_procedurais"},
        {"mainmenu_last_selected_game", "blocos_procedurais"},
        {"server_announce", "false"},
        {"enable_damage", "true"},
        {"creative_mode", "false"},
        {"mg_name", "v7"},
        {"mg_flags", "caves,dungeons,light,decorations,biomes,ores"},
        {"mgv7_spflags", "mountains,ridges,nofloatlands,caverns"},
        {"mgv7_cave_width", "0.09"},
        {"max_block_send_distance", "4"},
        {"block_send_optimize_distance", "2"},
        {"max_block_generate_distance", "4"},
        {"active_block_range", "4"},
        {"viewing_range", "72"},
        {"fps_max", "60"},
        {"vsync", "true"},
        {"enable_shadows", "false"},
        {"enable_dynamic_shadows", "false"},
        {"enable_bloom", "false"},
        {"enable_volumetric_lighting", "false"},
        {"enable_auto_exposure", "false"},
        {"smooth_lighting", "true"},
        {"opaque_water", "false"},
        {"leaves_style", "simple"},
        {"enable_3d_clouds", "false"},
        {"sound_volume", "0.7"},
        {"gui_scaling", "1.1"},
        {"hud_scaling", "1.0"},
        {"font_size", "18"},
        {"mouse_sensitivity", "0.25"},
        {"enable_minimap", "true"},
        {"pause_on_lost_focus", "true"},
    });
}

static std::string world_mt_template(long long seed) {
    return "gameid = blocos_procedurais\n"
           "backend = sqlite3\n"
           "player_backend = sqlite3\n"
           "auth_backend = sqlite3\n"
           "creative_mode = false\n"
           "enable_damage = true\n"
           "server_announce = false\n"
           "load_mod_indie_core = true\n"
           "load_mod_apocalipse_magico = true\n"
           "mg_name = v7\n"
           "mg_flags = caves,dungeons,light,decorations,biomes,ores\n"
           "mgv7_spflags = mountains,ridges,nofloatlands,caverns\n"
           "fixed_map_seed = " + std::to_string(seed) + "\n";
}

// Garante que o mundo abre: recria world.mt se sumiu e corrige gameid/mods
// se estiverem errados, sem tocar nos dados do mundo (mapa, jogador).
static void repair_world(const fs::path& world_dir) {
    std::error_code ec;
    fs::create_directories(world_dir, ec);
    fs::path mt = world_dir / L"world.mt";
    if (!fs::exists(mt, ec) || read_text_file(mt).empty()) {
        std::mt19937_64 rng(static_cast<unsigned long long>(std::time(nullptr)) ^
                            GetCurrentProcessId());
        write_text_file(mt, world_mt_template(static_cast<long long>(rng() % 2000000000LL)));
        return;
    }
    apply_settings(mt, {
        {"gameid", "blocos_procedurais"},
        {"creative_mode", "false"},
        {"enable_damage", "true"},
        {"load_mod_indie_core", "true"},
        {"load_mod_apocalipse_magico", "true"},
    });
}

static fs::path pointer_file(const fs::path& install) {
    return install / L".cinzas-mundo-atual.txt";
}

// Mundo atual: o ultimo escolhido; senao o padrao; senao qualquer mundo
// existente; senao o padrao (criado ao jogar).
static std::wstring current_world_name(const fs::path& install) {
    std::error_code ec;
    std::wstring saved = from_utf8(trim(read_text_file(pointer_file(install))));
    auto valid = [&](const std::wstring& name) {
        return !name.empty() && name.find_first_of(L"\\/") == std::wstring::npos &&
               fs::exists(install / L"worlds" / name / L"world.mt", ec);
    };
    if (valid(saved)) return saved;
    if (valid(kDefaultWorld)) return kDefaultWorld;
    std::vector<std::wstring> names;
    for (auto& e : fs::directory_iterator(install / L"worlds", ec)) {
        if (e.is_directory(ec) && fs::exists(e.path() / L"world.mt", ec)) {
            names.push_back(e.path().filename().wstring());
        }
    }
    std::sort(names.begin(), names.end());
    if (!names.empty()) return names.front();
    return kDefaultWorld;
}

static bool world_exists(const fs::path& install, const std::wstring& name) {
    std::error_code ec;
    return fs::exists(install / L"worlds" / name / L"world.mt", ec);
}

static bool extract_resource_zip(const fs::path& zip_path) {
    HMODULE mod = GetModuleHandleW(nullptr);
    HRSRC res = FindResourceW(mod, MAKEINTRESOURCEW(101), RT_RCDATA);
    if (!res) return false;
    HGLOBAL loaded = LoadResource(mod, res);
    if (!loaded) return false;
    DWORD size = SizeofResource(mod, res);
    const void* data = LockResource(loaded);
    if (!data || size == 0) return false;
    std::ofstream out(zip_path, std::ios::binary | std::ios::trunc);
    if (!out) return false;
    out.write(static_cast<const char*>(data), size);
    return static_cast<bool>(out);
}

static bool unzip_to(const fs::path& zip_path, const fs::path& dest) {
    std::error_code ec;
    fs::create_directories(dest, ec);
    std::wstring tar = L"tar.exe -xf " + quote(zip_path.wstring()) + L" -C " + quote(dest.wstring());
    if (run_hidden_wait(tar)) return true;
    std::wstring ps = L"powershell.exe -NoProfile -ExecutionPolicy Bypass -Command \"Expand-Archive -LiteralPath '"
        + zip_path.wstring() + L"' -DestinationPath '" + dest.wstring() + L"' -Force\"";
    return run_hidden_wait(ps);
}

// Copia staging -> install preservando progresso do jogador.
static bool copy_preserving(const fs::path& staging, const fs::path& install, std::wstring& error) {
    std::error_code ec;
    bool have_worlds = fs::exists(install / L"worlds", ec);
    bool have_conf = fs::exists(install / L"minetest.conf", ec);
    fs::create_directories(install, ec);

    for (auto it = fs::recursive_directory_iterator(staging, ec);
         !ec && it != fs::recursive_directory_iterator(); it.increment(ec)) {
        const fs::path src = it->path();
        fs::path rel = fs::relative(src, staging, ec);
        if (ec) break;
        std::wstring first = rel.begin() != rel.end() ? rel.begin()->wstring() : L"";
        if (have_worlds && first == L"worlds") {
            if (it->is_directory(ec)) it.disable_recursion_pending();
            continue;
        }
        if (have_conf && rel == fs::path(L"minetest.conf")) continue;

        fs::path dst = install / rel;
        if (it->is_directory(ec)) {
            fs::create_directories(dst, ec);
        } else if (it->is_regular_file(ec)) {
            fs::create_directories(dst.parent_path(), ec);
            fs::copy_file(src, dst, fs::copy_options::overwrite_existing, ec);
            if (ec) {
                error = L"Não consegui atualizar um arquivo do jogo.\n"
                        L"Feche o jogo se ele estiver aberto e tente de novo.\n\n"
                        L"Arquivo: " + dst.wstring();
                return false;
            }
        }
        pump();
    }
    if (ec) {
        error = L"Não consegui instalar os arquivos do jogo neste computador.";
        return false;
    }
    return true;
}

static bool ensure_installed(const fs::path& install, std::wstring& error) {
    fs::path marker = install / L".cinzas-de-aether-version";
    fs::path game_exe = install / L"bin" / L"luanti.exe";
    std::error_code ec;
    bool up_to_date = fs::exists(game_exe, ec) &&
                      trim(read_text_file(marker)) == std::string(CINZAS_VERSION);
    if (!up_to_date) {
        set_status(L"Preparando o Cinzas de Aether...\nIsso só acontece na primeira abertura ou ao atualizar.");
        wchar_t temp_buf[MAX_PATH];
        GetTempPathW(MAX_PATH, temp_buf);
        std::wstring suffix = L"CinzasDeAether-" + std::to_wstring(GetCurrentProcessId());
        fs::path zip_path = fs::path(temp_buf) / (suffix + L".zip");
        fs::path staging = fs::path(temp_buf) / (suffix + L"-staging");
        fs::remove_all(staging, ec);

        bool ok = extract_resource_zip(zip_path);
        if (ok) {
            set_status(L"Extraindo o mundo e as magias...");
            ok = unzip_to(zip_path, staging);
        }
        if (ok) {
            set_status(L"Guardando seu progresso e atualizando o jogo...");
            ok = copy_preserving(staging, install, error);
        }
        fs::remove(zip_path, ec);
        fs::remove_all(staging, ec);
        if (!ok) {
            if (error.empty())
                error = L"Não consegui instalar o jogo neste computador.\n"
                        L"Confira se há espaço livre no disco e tente de novo.";
            return false;
        }
        write_text_file(marker, CINZAS_VERSION);
    }
    // Reconfiguracao amigavel vale tambem para quem ja tinha o jogo:
    // ajusta so as chaves conhecidas e preserva o resto e o mundo.
    apply_friendly_config(install);
    repair_world(install / L"worlds" / current_world_name(install));
    return true;
}

static bool launch_world(const fs::path& install, const std::wstring& world_name) {
    fs::path exe = install / L"bin" / L"luanti.exe";
    fs::path world_dir = install / L"worlds" / world_name;
    repair_world(world_dir);
    write_text_file(pointer_file(install), to_utf8(world_name));
    // --world + --go: entra direto no mundo, sem menu tecnico do motor.
    std::wstring cmd = quote(exe.wstring()) + L" --world " + quote(world_dir.wstring()) + L" --go";
    STARTUPINFOW si{};
    si.cb = sizeof(si);
    PROCESS_INFORMATION pi{};
    if (!CreateProcessW(exe.c_str(), cmd.data(), nullptr, nullptr, FALSE,
                        0, nullptr, install.c_str(), &si, &pi)) {
        return false;
    }
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return true;
}

static void refresh_status() {
    std::wstring name = current_world_name(g_install);
    if (world_exists(g_install, name)) {
        set_status(L"Seu mundo: " + name + L"\nProgresso salvo automaticamente. É só clicar em Jogar.");
        if (g_btn_play) SetWindowTextW(g_btn_play, L"▶  Jogar / Continuar");
    } else {
        set_status(L"Nenhum mundo ainda. Clique em Jogar que eu crio um para você.");
        if (g_btn_play) SetWindowTextW(g_btn_play, L"▶  Jogar");
    }
}

static void do_play() {
    if (g_busy) return;
    set_buttons_enabled(false);
    set_status(L"Abrindo seu mundo...");
    std::wstring name = current_world_name(g_install);
    if (!launch_world(g_install, name)) {
        MessageBoxW(g_hwnd,
                    L"Não consegui abrir o jogo.\n\n"
                    L"Tente de novo. Se continuar, feche outros programas pesados "
                    L"e confira se o antivírus não bloqueou o Cinzas-de-Aether.exe.",
                    L"Cinzas de Aether", MB_OK | MB_ICONERROR);
        set_buttons_enabled(true);
        refresh_status();
        return;
    }
    DestroyWindow(g_hwnd);
}

static void do_new_world() {
    if (g_busy) return;
    std::wstring current = current_world_name(g_install);
    bool has = world_exists(g_install, current);
    std::wstring msg = has
        ? L"Criar um mundo novo?\n\nSeu mundo atual (" + current +
          L") fica guardado, sem apagar nada. O botão Jogar passa a abrir o mundo novo."
        : L"Criar um mundo novo para começar?";
    if (MessageBoxW(g_hwnd, msg.c_str(), L"Cinzas de Aether",
                    MB_YESNO | MB_ICONQUESTION) != IDYES) {
        return;
    }
    std::error_code ec;
    std::wstring name;
    for (int i = 1;; ++i) {
        name = L"Mundo de Cinzas " + std::to_wstring(i);
        if (!fs::exists(g_install / L"worlds" / name, ec)) break;
    }
    fs::path dir = g_install / L"worlds" / name;
    fs::create_directories(dir, ec);
    std::mt19937_64 rng(static_cast<unsigned long long>(std::time(nullptr)) ^
                        (GetCurrentProcessId() << 16));
    if (ec || !write_text_file(dir / L"world.mt",
                               world_mt_template(static_cast<long long>(rng() % 2000000000LL)))) {
        MessageBoxW(g_hwnd, L"Não consegui criar o mundo novo. Confira o espaço livre no disco.",
                    L"Cinzas de Aether", MB_OK | MB_ICONERROR);
        return;
    }
    write_text_file(pointer_file(g_install), to_utf8(name));
    refresh_status();
    if (MessageBoxW(g_hwnd, (L"Mundo novo criado: " + name + L"\n\nEntrar nele agora?").c_str(),
                    L"Cinzas de Aether", MB_YESNO | MB_ICONQUESTION) == IDYES) {
        do_play();
    }
}

static void do_help() {
    MessageBoxW(g_hwnd,
        L"COMO JOGAR\n\n"
        L"• W A S D — andar        • Mouse — olhar em volta\n"
        L"• Espaço — pular          • Shift — descer / agachar\n"
        L"• Clique esquerdo — quebrar bloco / atacar\n"
        L"• Clique direito — colocar bloco / usar cajado\n"
        L"• E ou I — inventário      • 1 a 8 — trocar item da mão\n"
        L"• F9 — minimapa            • Esc — pausa / sair do mundo\n\n"
        L"COMANDOS (aperte T ou / dentro do jogo)\n"
        L"• /missoes — seus capítulos e progresso\n"
        L"• /classe — escolher seu caminho mágico\n"
        L"• /magias — mana, cajados e receitas\n\n"
        L"De noite aparecem os Espectros da Cinza. Faça tochas, "
        L"desça nas cavernas atrás de cristais e complete os capítulos!",
        L"Cinzas de Aether — Como jogar", MB_OK | MB_ICONINFORMATION);
}

static LRESULT CALLBACK wnd_proc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp) {
    switch (msg) {
    case WM_COMMAND:
        switch (LOWORD(wp)) {
        case ID_PLAY: do_play(); return 0;
        case ID_NEW: do_new_world(); return 0;
        case ID_HELP: do_help(); return 0;
        case ID_QUIT: DestroyWindow(hwnd); return 0;
        }
        break;
    case WM_DRAWITEM: {
        auto* di = reinterpret_cast<DRAWITEMSTRUCT*>(lp);
        if (di->CtlType != ODT_BUTTON) break;
        bool primary = di->CtlID == ID_PLAY;
        bool pressed = (di->itemState & ODS_SELECTED) != 0;
        bool disabled = (di->itemState & ODS_DISABLED) != 0;
        COLORREF bg = primary ? (pressed ? RGB(194, 84, 32) : RGB(232, 110, 44))
                              : (pressed ? RGB(52, 40, 84) : RGB(38, 28, 66));
        if (disabled) bg = RGB(70, 66, 80);
        HBRUSH brush = CreateSolidBrush(bg);
        HPEN pen = CreatePen(PS_SOLID, 2, primary ? RGB(255, 196, 110) : RGB(127, 231, 255));
        HGDIOBJ old_brush = SelectObject(di->hDC, brush);
        HGDIOBJ old_pen = SelectObject(di->hDC, pen);
        RoundRect(di->hDC, di->rcItem.left + 1, di->rcItem.top + 1,
                  di->rcItem.right - 1, di->rcItem.bottom - 1, 18, 18);
        SelectObject(di->hDC, old_brush);
        SelectObject(di->hDC, old_pen);
        DeleteObject(brush);
        DeleteObject(pen);
        wchar_t text[128] = {};
        GetWindowTextW(di->hwndItem, text, 128);
        SetBkMode(di->hDC, TRANSPARENT);
        SetTextColor(di->hDC, disabled ? RGB(170, 170, 180) : RGB(255, 246, 230));
        SelectObject(di->hDC, primary ? g_font_big : g_font_mid);
        DrawTextW(di->hDC, text, -1, &di->rcItem, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
        return TRUE;
    }
    case WM_PAINT: {
        PAINTSTRUCT ps;
        HDC dc = BeginPaint(hwnd, &ps);
        RECT rc;
        GetClientRect(hwnd, &rc);
        HBRUSH bg = CreateSolidBrush(RGB(18, 13, 36));
        FillRect(dc, &rc, bg);
        DeleteObject(bg);
        if (g_header) {
            HDC mem = CreateCompatibleDC(dc);
            HGDIOBJ old = SelectObject(mem, g_header);
            BITMAP bm{};
            GetObjectW(g_header, sizeof(bm), &bm);
            SetStretchBltMode(dc, HALFTONE);
            StretchBlt(dc, 0, 0, rc.right, 190, mem, 0, 0, bm.bmWidth, bm.bmHeight, SRCCOPY);
            SelectObject(mem, old);
            DeleteDC(mem);
        }
        EndPaint(hwnd, &ps);
        return 0;
    }
    case WM_CTLCOLORSTATIC: {
        HDC dc = reinterpret_cast<HDC>(wp);
        SetTextColor(dc, RGB(235, 228, 255));
        SetBkColor(dc, RGB(18, 13, 36));
        static HBRUSH brush = CreateSolidBrush(RGB(18, 13, 36));
        return reinterpret_cast<LRESULT>(brush);
    }
    case WM_KEYDOWN:
        if (wp == VK_RETURN && !g_busy) { do_play(); return 0; }
        if (wp == VK_ESCAPE) { DestroyWindow(hwnd); return 0; }
        break;
    case WM_DESTROY:
        PostQuitMessage(0);
        return 0;
    }
    return DefWindowProcW(hwnd, msg, wp, lp);
}

static HWND make_button(HWND parent, HINSTANCE inst, int id, const wchar_t* text,
                        int x, int y, int w, int h) {
    return CreateWindowExW(0, L"BUTTON", text,
                           WS_CHILD | WS_VISIBLE | WS_TABSTOP | BS_OWNERDRAW,
                           x, y, w, h, parent,
                           reinterpret_cast<HMENU>(static_cast<INT_PTR>(id)), inst, nullptr);
}

int WINAPI wWinMain(HINSTANCE inst, HINSTANCE, PWSTR, int) {
    CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    SetProcessDPIAware();
    g_install = local_app_data() / L"CinzasDeAether";

    WNDCLASSW wc{};
    wc.lpfnWndProc = wnd_proc;
    wc.hInstance = inst;
    wc.lpszClassName = L"CinzasDeAetherLauncher";
    wc.hbrBackground = nullptr;
    wc.hIcon = LoadIconW(inst, MAKEINTRESOURCEW(1));
    wc.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    RegisterClassW(&wc);

    g_font_big = CreateFontW(30, 0, 0, 0, FW_BOLD, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
                             OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY,
                             DEFAULT_PITCH, L"Segoe UI");
    g_font_mid = CreateFontW(22, 0, 0, 0, FW_SEMIBOLD, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
                             OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY,
                             DEFAULT_PITCH, L"Segoe UI");
    g_font_small = CreateFontW(19, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
                               OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY,
                               DEFAULT_PITCH, L"Segoe UI");
    g_header = LoadBitmapW(inst, MAKEINTRESOURCEW(102));

    const int W = 760, H = 620;
    RECT want{0, 0, W, H};
    AdjustWindowRect(&want, WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX, FALSE);
    int ww = want.right - want.left, wh = want.bottom - want.top;
    int x = (GetSystemMetrics(SM_CXSCREEN) - ww) / 2;
    int y = (GetSystemMetrics(SM_CYSCREEN) - wh) / 2;
    g_hwnd = CreateWindowExW(0, wc.lpszClassName, L"Cinzas de Aether",
                             WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX,
                             x, y, ww, wh, nullptr, nullptr, inst, nullptr);
    if (!g_hwnd) { CoUninitialize(); return 1; }

    HWND subtitle = CreateWindowExW(0, L"STATIC",
        L"RPG mágico num mundo em cinzas — explore, mine cristais e sobreviva à noite.",
        WS_CHILD | WS_VISIBLE | SS_CENTER, 40, 202, W - 80, 28, g_hwnd, nullptr, inst, nullptr);
    SendMessageW(subtitle, WM_SETFONT, reinterpret_cast<WPARAM>(g_font_small), TRUE);

    g_btn_play = make_button(g_hwnd, inst, ID_PLAY, L"▶  Jogar / Continuar", 180, 244, 400, 64);
    g_btn_new = make_button(g_hwnd, inst, ID_NEW, L"✦  Novo mundo", 180, 322, 400, 52);
    g_btn_help = make_button(g_hwnd, inst, ID_HELP, L"?  Como jogar", 180, 386, 400, 52);
    g_btn_quit = make_button(g_hwnd, inst, ID_QUIT, L"Sair", 310, 452, 140, 40);

    g_status = CreateWindowExW(0, L"STATIC", L"Preparando...",
                               WS_CHILD | WS_VISIBLE | SS_CENTER,
                               40, 512, W - 80, 56, g_hwnd, nullptr, inst, nullptr);
    SendMessageW(g_status, WM_SETFONT, reinterpret_cast<WPARAM>(g_font_small), TRUE);

    ShowWindow(g_hwnd, SW_SHOW);
    UpdateWindow(g_hwnd);
    set_buttons_enabled(false);

    std::wstring error;
    if (!ensure_installed(g_install, error)) {
        MessageBoxW(g_hwnd, error.c_str(), L"Cinzas de Aether", MB_OK | MB_ICONERROR);
        set_status(L"Algo deu errado na preparação. Feche e tente abrir de novo.");
    } else {
        refresh_status();
        set_buttons_enabled(true);
    }

    MSG msg;
    while (GetMessageW(&msg, nullptr, 0, 0) > 0) {
        if (msg.message == WM_KEYDOWN && (msg.wParam == VK_RETURN || msg.wParam == VK_ESCAPE)) {
            SendMessageW(g_hwnd, WM_KEYDOWN, msg.wParam, msg.lParam);
            continue;
        }
        TranslateMessage(&msg);
        DispatchMessageW(&msg);
    }
    CoUninitialize();
    return 0;
}

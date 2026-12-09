// Ripresa launcher.
//
// Starts the game from the directory this executable lives in, so the
// launcher works no matter which directory it is started from. The upstream
// gucci!mania launcher resolved "bin/win64/love.exe" relative to the current
// working directory, which broke when it was double-clicked outside its
// folder.
//
// Usage:
//   Ripresa.exe            start the game (no console)
//   Ripresa.exe --console  start the game with a console window attached
//   Ripresa.exe --help     show this text

#include <windows.h>
#include <shellapi.h>
#include <stdio.h>
#include <tchar.h>
#include <string>

namespace {

const wchar_t kExeName[] = L"Ripresa.exe";

std::wstring exeDirectory() {
    wchar_t path[MAX_PATH] = {0};
    DWORD n = GetModuleFileNameW(nullptr, path, MAX_PATH);
    std::wstring full(path, n);
    size_t slash = full.find_last_of(L"\\/");
    if (slash == std::wstring::npos) {
        return L".";
    }
    return full.substr(0, slash);
}

std::wstring quote(const std::wstring &s) {
    if (s.find(L' ') == std::wstring::npos) {
        return s;
    }
    return L"\"" + s + L"\"";
}

void showError(const std::wstring &message) {
    MessageBoxW(nullptr, message.c_str(), L"Ripresa", MB_OK | MB_ICONERROR);
}

} // namespace

int WINAPI wWinMain(HINSTANCE, HINSTANCE, PWSTR, int) {
    std::wstring dir = exeDirectory();
    std::wstring love = dir + L"\\bin\\win64\\love.exe";
    std::wstring lovec = dir + L"\\bin\\win64\\lovec.exe";

    int argc = 0;
    LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
    bool console = false;
    for (int i = 1; i < argc; ++i) {
        if (wcscmp(argv[i], L"--console") == 0) {
            console = true;
        } else if (wcscmp(argv[i], L"--help") == 0 || wcscmp(argv[i], L"-h") == 0) {
            if (argv) {
                LocalFree(argv);
            }
            MessageBoxW(nullptr,
                        L"Ripresa.exe\n\n"
                        L"  (no arguments)  start the game\n"
                        L"  --console        start the game with a console window\n"
                        L"  --help           show this message",
                        L"Ripresa", MB_OK | MB_ICONINFORMATION);
            return 0;
        }
    }
    if (argv) {
        LocalFree(argv);
    }

    const std::wstring &target = console ? lovec : love;
    if (GetFileAttributesW(target.c_str()) == INVALID_FILE_ATTRIBUTES) {
        showError(std::wstring(L"Cannot find bin\\win64\\love.exe next to ") + kExeName +
                  L".\n\nKeep the game folder structure intact.");
        return -1;
    }

    // LÖVE 12 (SDL3) takes the .love directly; the old layout used conf.lua
    // to mount game.love at the virtual root. Pass the file when present.
    std::wstring game = dir + L"\\game.love";
    std::wstring arg = L".";
    if (GetFileAttributesW(game.c_str()) != INVALID_FILE_ATTRIBUTES) {
        arg = L"game.love";
    }
    // LÖVE 12 ships SDL3; use its Vulkan renderer (flip-model presentation).
    std::wstring sdl3 = dir + L"\\bin\\win64\\SDL3.dll";
    std::wstring renderers;
    if (GetFileAttributesW(sdl3.c_str()) != INVALID_FILE_ATTRIBUTES) {
        renderers = L" --renderers vulkan";
    }
    std::wstring cmd = quote(target) + renderers + L" " + arg;
    STARTUPINFOW si;
    PROCESS_INFORMATION pi;
    ZeroMemory(&si, sizeof(si));
    si.cb = sizeof(si);
    ZeroMemory(&pi, sizeof(pi));

    if (!CreateProcessW(nullptr, &cmd[0], nullptr, nullptr, FALSE, 0, nullptr,
                        dir.c_str(), &si, &pi)) {
        showError(L"Failed to start the game (error " +
                  std::to_wstring(GetLastError()) + L").");
        return -1;
    }

    SetPriorityClass(pi.hProcess, HIGH_PRIORITY_CLASS);
    WaitForSingleObject(pi.hProcess, INFINITE);
    CloseHandle(pi.hProcess);
    CloseHandle(pi.hThread);
    return 0;
}

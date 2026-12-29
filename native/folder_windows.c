// The window of Windows itself for choosing a folder. Called on the thread of our own window, which waits meanwhile.
#define COBJMACROS
#include <windows.h>
#include <shobjidl.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

enum { CHOSEN = 0, CLOSED = 1, FAILED_HERE = 2 };

// UTF-8 without a zero at its end, as Windows wants a path. NULL when it can't be one.
static wchar_t *wide_path(const uint8_t *s, size_t n) {
    if (n == 0 || n > 32000) return NULL;
    wchar_t *w = calloc(n + 1, sizeof *w);
    if (w == NULL) return NULL;
    if (MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)s, (int)n, w, (int)n) <= 0) {
        free(w);
        return NULL;
    }
    for (wchar_t *c = w; *c; c++) if (*c == L'/') *c = L'\\';
    return w;
}

// Opens where `from` is, or where the last one was. `len`: how long the path is in `out`, or Windows' own number for what went wrong.
int32_t scarlet_folder_choose(const uint8_t *from, size_t from_n, uint8_t *out, size_t room, uint64_t *len) {
    *len = 0;
    int32_t r = FAILED_HERE;
    HRESULT com = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
    IFileOpenDialog *d = NULL;
    IShellItem *start = NULL, *chosen = NULL;
    PWSTR path = NULL;
    DWORD how = 0;
    HRESULT hr = CoCreateInstance(&CLSID_FileOpenDialog, NULL, CLSCTX_INPROC_SERVER, &IID_IFileOpenDialog, (void **)&d);
    if (SUCCEEDED(hr)) hr = IFileOpenDialog_GetOptions(d, &how);
    if (SUCCEEDED(hr)) hr = IFileOpenDialog_SetOptions(d, how | FOS_PICKFOLDERS | FOS_FORCEFILESYSTEM | FOS_NOCHANGEDIR | FOS_PATHMUSTEXIST);
    if (SUCCEEDED(hr)) hr = IFileOpenDialog_SetTitle(d, L"Open folder");
    if (SUCCEEDED(hr)) {
        wchar_t *w = wide_path(from, from_n);
        if (w != NULL && SUCCEEDED(SHCreateItemFromParsingName(w, NULL, &IID_IShellItem, (void **)&start))) IFileOpenDialog_SetFolder(d, start);
        free(w);
        // With our window as its owner it stays in front of it, and nothing can be pressed behind it.
        hr = IFileOpenDialog_Show(d, GetActiveWindow());
        if (hr == HRESULT_FROM_WIN32(ERROR_CANCELLED)) { r = CLOSED; hr = S_FALSE; }
        else if (SUCCEEDED(hr)) hr = IFileOpenDialog_GetResult(d, &chosen);
    }
    if (chosen != NULL) hr = IShellItem_GetDisplayName(chosen, SIGDN_FILESYSPATH, &path);
    if (path != NULL) {
        int n = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, path, -1, NULL, 0, NULL, NULL);
        if (n > 1 && (size_t)n <= room && WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, path, -1, (char *)out, n, NULL, NULL) == n) {
            *len = (uint64_t)n - 1;
            r = CHOSEN;
        } else hr = HRESULT_FROM_WIN32(ERROR_NO_UNICODE_TRANSLATION);
        CoTaskMemFree(path);
    }
    if (chosen != NULL) IShellItem_Release(chosen);
    if (start != NULL) IShellItem_Release(start);
    if (d != NULL) IFileOpenDialog_Release(d);
    if (SUCCEEDED(com)) CoUninitialize();
    if (r == FAILED_HERE) *len = (uint32_t)hr;
    return r;
}

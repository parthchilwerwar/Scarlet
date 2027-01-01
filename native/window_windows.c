// How the picture gets into the window on Windows.
//
// The toolkit asks for DirectComposition first, for windows that one can look through. For that it paints the whole window once more for every picture,
// and so for every letter. Scarlet's window has no such parts. When there is no DirectComposition the toolkit gives the picture to the window itself, so it
// hears from here that there is none: this function stands before the system's of the same name, for the linker takes it first.
// SCARLET_COMPOSED=1 asks the system all the same, to compare the two and for computers where the other way has trouble.
#include <windows.h>
#include <unknwn.h>

typedef HRESULT(WINAPI *Create)(IUnknown *, REFIID, void **);

HRESULT WINAPI DCompositionCreateDevice(IUnknown *device, REFIID what, void **out) {
    if (out) *out = NULL;
    wchar_t says[4] = {0};
    DWORD n = GetEnvironmentVariableW(L"SCARLET_COMPOSED", says, 4);
    if (n == 1 && says[0] == L'1') {
        HMODULE dll = LoadLibraryExW(L"dcomp.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
        Create create = dll ? (Create)(void *)GetProcAddress(dll, "DCompositionCreateDevice") : NULL;
        if (create) return create(device, what, out);
    }
    return E_NOTIMPL;
}

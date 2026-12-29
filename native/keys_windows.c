// The Windows Credential Manager, for one secret by its name. Nothing is kept here, and copies are wiped.
#include <windows.h>
#include <wincred.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

enum { DONE = 0, NOT_THERE = 1, REFUSED = 2, FAILED = 3 };

static int32_t why(void) {
    switch (GetLastError()) {
        case ERROR_NOT_FOUND: return NOT_THERE;
        case ERROR_ACCESS_DENIED:
        case ERROR_NO_SUCH_LOGON_SESSION: return REFUSED;
        default: return FAILED;
    }
}

// `name` is UTF-8 without a zero at its end.
static int wide(const uint8_t *name, size_t n, wchar_t out[600]) {
    if (n == 0 || n > 500 || memchr(name, 0, n) != NULL) return 0;
    int k = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)name, (int)n, out, 599);
    out[k > 0 ? k : 0] = 0;
    return k > 0;
}

int32_t scarlet_key_read(const uint8_t *name, size_t n, uint8_t *out, size_t room, uint64_t *len) {
    wchar_t w[600];
    PCREDENTIALW c = NULL;
    *len = 0;
    if (!wide(name, n, w)) return FAILED;
    if (!CredReadW(w, CRED_TYPE_GENERIC, 0, &c)) return why();
    int32_t r = FAILED;
    if (c->CredentialBlobSize > 0 && c->CredentialBlobSize <= room) {
        CopyMemory(out, c->CredentialBlob, c->CredentialBlobSize);
        *len = c->CredentialBlobSize;
        r = DONE;
    }
    SecureZeroMemory(c->CredentialBlob, c->CredentialBlobSize);
    CredFree(c);
    return r;
}

int32_t scarlet_key_write(const uint8_t *name, size_t n, const uint8_t *key, size_t k) {
    wchar_t w[600];
    if (!wide(name, n, w) || k == 0 || k > CRED_MAX_CREDENTIAL_BLOB_SIZE) return FAILED;
    CREDENTIALW c = {0};
    c.Type = CRED_TYPE_GENERIC;
    c.TargetName = w;
    c.UserName = L"Scarlet";
    c.CredentialBlob = (LPBYTE)key;
    c.CredentialBlobSize = (DWORD)k;
    // For this person on this computer: it doesn't travel to others with the account.
    c.Persist = CRED_PERSIST_LOCAL_MACHINE;
    return CredWriteW(&c, 0) ? DONE : why();
}

int32_t scarlet_key_delete(const uint8_t *name, size_t n) {
    wchar_t w[600];
    if (!wide(name, n, w)) return FAILED;
    return CredDeleteW(w, CRED_TYPE_GENERIC, 0) ? DONE : why();
}

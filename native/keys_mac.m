// The Keychain of a Mac, for one secret by its name. Nothing is kept here, and copies are wiped. From any thread.
#define __STDC_WANT_LIB_EXT1__ 1  // for memset_s
#import <Foundation/Foundation.h>
#import <Security/Security.h>
#include <string.h>

enum { DONE = 0, NOT_THERE = 1, REFUSED = 2, FAILED = 3 };

static int32_t why(OSStatus s) {
    switch (s) {
        case errSecSuccess: return DONE;
        case errSecItemNotFound: return NOT_THERE;
        // The person said no, or it is locked and nobody is there to open it.
        case errSecUserCanceled:
        case errSecAuthFailed:
        case errSecInteractionNotAllowed: return REFUSED;
        default: return FAILED;
    }
}

// Each is a password of the program Scarlet, by the name that stands for the service.
static NSMutableDictionary *entry(const uint8_t *name, size_t n) {
    if (n == 0 || n > 500 || memchr(name, 0, n) != NULL) return nil;
    NSString *s = [[NSString alloc] initWithBytes:name length:n encoding:NSUTF8StringEncoding];
    if (s == nil) return nil;
    return [@{ (id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrService: @"Scarlet", (id)kSecAttrAccount: s } mutableCopy];
}

int32_t scarlet_mac_key_read(const uint8_t *name, size_t n, uint8_t *out, size_t room, uint64_t *len) {
    *len = 0;
    @autoreleasepool {
        NSMutableDictionary *q = entry(name, n);
        if (q == nil) return FAILED;
        q[(id)kSecReturnData] = @YES;
        q[(id)kSecMatchLimit] = (id)kSecMatchLimitOne;
        CFTypeRef found = NULL;
        OSStatus s = SecItemCopyMatching((__bridge CFDictionaryRef)q, &found);
        if (s != errSecSuccess) return why(s);
        int32_t r = FAILED;
        if (found != NULL && CFGetTypeID(found) == CFDataGetTypeID()) {
            CFIndex k = CFDataGetLength(found);
            if (k > 0 && (size_t)k <= room) {
                memcpy(out, CFDataGetBytePtr(found), (size_t)k);
                *len = (uint64_t)k;
                r = DONE;
            }
            // It is ours alone, and nobody else reads it.
            memset_s((void *)CFDataGetBytePtr(found), (size_t)k, 0, (size_t)k);
        }
        if (found != NULL) CFRelease(found);
        return r;
    }
}

int32_t scarlet_mac_key_write(const uint8_t *name, size_t n, const uint8_t *key, size_t k) {
    @autoreleasepool {
        NSMutableDictionary *q = entry(name, n);
        if (q == nil || k == 0) return FAILED;
        NSMutableData *secret = [NSMutableData dataWithBytes:key length:k];
        OSStatus s = SecItemUpdate((__bridge CFDictionaryRef)q, (__bridge CFDictionaryRef)@{ (id)kSecValueData: secret });
        if (s == errSecItemNotFound) {
            q[(id)kSecValueData] = secret;
            q[(id)kSecAttrLabel] = @"Scarlet";
            // Only on this Mac, and only while it is open.
            q[(id)kSecAttrSynchronizable] = @NO;
            s = SecItemAdd((__bridge CFDictionaryRef)q, NULL);
        }
        memset_s(secret.mutableBytes, k, 0, k);
        return why(s);
    }
}

int32_t scarlet_mac_key_delete(const uint8_t *name, size_t n) {
    @autoreleasepool {
        NSMutableDictionary *q = entry(name, n);
        return q == nil ? FAILED : why(SecItemDelete((__bridge CFDictionaryRef)q));
    }
}

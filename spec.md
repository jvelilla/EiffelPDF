### PDF Library Development Plan in Eiffel 


#### 1. High-Level Requirements 
- **Core Functionality** : Generate multi-page PDFs with text/images; add dynamic footers; read/decrypt protected PDFs.
- **Security** : PDF 1.7 Standard Security Handler (RC4-40/128 via inline C for MD5 key derivation and encryption). User/owner passwords; permissions (P-value).
- **Non-Functional** :
  - Hybrid but "Pure Distribution": C logic embedded in Eiffel aliases; minimal `pdflib_headers.h` for defs.
  - Compliance: ISO 32000-1 (Annex F); uncompressed streams for MVP.
  - Limitations: Inline C for Rev 2/3 (RC4); AES-256 deferred to v2 (full external if needed).
  - API: Unchanged, e.g., `doc.encrypt_with("userpass", "ownerpass")`.

#### 2. Architecture Overview (Updated: Inline C)
- **Clusters** : `pdf_core`, `pdf_content`, `pdf_signing`, `image_handler`, `pdf_writer`, `pdf_encryption`.
- **New Files**:
  - `spec/include/pdflib_headers.h`: Minimal headers/structs (no logic).
- **Key Classes** :
  - `PDF_DOCUMENT`: Calls `CRYPTO_WRAPPER` for encryption.
  - `CRYPTO_WRAPPER`: Central inline C hub for MD5/RC4. Features: `md5_hash(data: STRING_8): ARRAY[NATURAL_8]`, `rc4_encrypt(key, data: ARRAY[NATURAL_8]): ARRAY[NATURAL_8]`.
  - `PDF_ENCRYPTOR`: Eiffel orchestration; invokes wrapper for low-level ops.
  - `PDF_READER`: Decrypts via wrapper on parse.
- **Inline C Principles** :
  - Embed full algo in `alias "C inline use ..."` blocks.
  - No statics/globals: All vars local/stack.
  - C89-style for broad compat (EiffelStudio default).
- API Example (Unchanged, but crypto now inline):
```eiffel
create doc.make_encrypted ("userpass", "ownerpass")
-- ... add pages, images, footer with date 09/12/2025 ...
doc.write_to ("protected.pdf")
```

#### 3. Implementation Phases
Phases 1-3 unchanged (skeleton, signing, basic content/images). Phase 4/5 updated for inline C.

##### Phase 1: Core PDF Skeleton (Unchanged)
- Milestone: Basic text PDF.

##### Phase 2: Signing (Footer Watermark)
- Milestone: Multi-page PDF with "This version was built for jv@example.com 09/12/2025" at bottom.

##### Phase 3: Basic Content Handling (Unprotected Images)
- Milestone: Embed/read PNG/BMP; full parse.

##### Phase 4: Protected PDFs (The Inline C Phase)
Focus: Implement Standard Security Handler via inline C for speed/security. ~2-3 weeks; test vectors from spec.

| Step | Goal | Technical Detail (Inline C) |
|------|------|----------------------------|
| 4.1: Header Setup | Define C structs/incs. | Create `spec/include/pdflib_headers.h`.<br>Content: Standard `#include <stdlib.h>`, `<string.h>`; `typedef unsigned char uint8_t; /* MD5/RC4 state structs if needed */`.<br>No logic—pure defs for alias blocks. |
| 4.2: The Wrapper | Implement Crypto Logic. | Create `CRYPTO_WRAPPER` class.<br>Features: `md5_hash`, `rc4_init`, `rc4_crypt`.<br>Crucial: Paste full C algos (RFC 1321 MD5; RC4 spec) into `alias "[ ... ]"` blocks. Use `MANAGED_POINTER` for byte buffers. |
| 4.3: Key Derivation | Pad & Hash (Algo 3.2). | Eiffel: Pad password to 32 bytes.<br>C Inline: `derive_key_c(password_ptr: POINTER; iter: INTEGER; out_key: POINTER)`—50x MD5 loop in C (Rev 3).<br>Call once per encrypt/decrypt. |
| 4.4: O/U Setup | Permissions & IDs. | Eiffel: Compute P (bits for print/edit), O/U values via wrapper hashes.<br>Embed `/Encrypt` dict in trailer: `/V 2 /Length 128 /O <hex> /U <hex> /P -4`. |
| 4.5: Object Encryption | The Object ID Mix. | Eiffel: Traverse objects; prep 5-byte salt (obj# + gen# + fixed).<br>C Inline: `encrypt_object_c(key_ptr, salt_ptr, data_ptr, len: INTEGER; out_ptr: POINTER)`—MD5 mix + RC4 XOR in one block.<br>Hex-encode strings; full-XOR streams. |
| 4.6: Read/Decrypt | Decryption Flow. | Symmetric reverse: Derive keys, verify pass (match O/U), decrypt lazily.<br>C: Reuse RC4 init/crypt blocks. |

- **Contracts**: Pre: Valid pointers/lengths; Post: Checksums match (e.g., decrypted == original bytes).
- **Milestone**: Encrypt PDF; decrypt/read with pass (test: Adobe prompts; content intact, footer visible).

##### Phase 5.5: PDF Locking Facilities
Focus: Implement permission-based restrictions independently from encryption. PDF locking restricts actions (like editing/printing) via permissions flags, while encryption scrambles content. Locking is a gate, encryption is scrambling the vault. ~1-2 weeks.

| Step | Goal | Technical Detail |
|------|------|------------------|
| 5.5.1: Permissions API | Define permission flags. | Create `PDF_PERMISSIONS` class.<br>Features: `allow_printing`, `allow_modification`, `allow_copying`, `allow_annotations`, `allow_form_filling`, `allow_accessibility`, `allow_assembly`, `allow_degraded_printing`.<br>Compute P-value according to PDF 1.7 Table 3.20 (bit flags). |
| 5.5.2: Lock Without Encryption | Apply locks to unencrypted PDFs. | Extend `PDF_DOCUMENT` with `set_permissions(p: PDF_PERMISSIONS)`.<br>Embed `/Perms` dictionary in catalog for document-level restrictions.<br>Validation: Viewers respect locks without requiring password. |
| 5.5.3: Lock With Encryption | Combine locks with existing encryption. | Integrate with Phase 5 encryption: P-value embedded in `/Encrypt` dictionary.<br>User can set both encryption and permissions: `doc.encrypt_with("user", "owner").set_permissions(perms)`.<br>Eiffel: Orchestrate permission flags with existing `PDF_ENCRYPTOR`. |
| 5.5.4: Permission Verification | Read and verify permissions. | Extend `PDF_READER` to parse `/Perms` or `/Encrypt` P-value.<br>Feature: `get_permissions: PDF_PERMISSIONS`—extract and decode flags.<br>Enable apps to check what actions are allowed before attempting. |

- **Contracts**: Pre: Valid permission combinations; Post: P-value correctly encodes all flags.
- **Milestone**: Create locked PDF (no encryption) where printing is disabled; create encrypted+locked PDF; read both and verify permissions.

##### Phase 6: Integration, Testing, and Polish (Updated)
- **Steps** (Updated):
  1. Facade: Toggle inline C via config (e.g., `use_inline_crypto: BOOLEAN`—fallback to pure Eiffel XOR if C compile fails).
  2. Testing:
     - Crypto: Unit tests with spec vectors (e.g., MD5("abc") == known hash).
     - Full: Encrypt/decrypt cycles; perms (e.g., locked print).
     - Thread: Multi-threaded encrypt (SCOOP agents); assert no races.
  3. Compliance: Validate `/Encrypt` with pdfsig tool; multi-viewer test.
  4. Docs: Inline C comments; warn "Requires C compiler (EiffelStudio default)".
  5. Optimization: Inline blocks ~100-200 LOC total; perf gain 10x vs. pure Eiffel loops.
- **Milestone**: Full protected PDF lib; distributes as Eiffel source + tiny .h.

#### 4. Code Structure Example (Inline C)
As recommended C integration self-contained, zero-config.

**File: spec/include/pdflib_headers.h**
```c
#ifndef PDFLIB_HEADERS_H
#define PDFLIB_HEADERS_H

#include <stdlib.h>
#include <string.h>

typedef unsigned char uint8_t;

#endif
```

**Class: CRYPTO_WRAPPER**
```eiffel
class CRYPTO_WRAPPER

feature -- API

    md5_hash (a_data: STRING_8): ARRAY [NATURAL_8]
            -- Calculate MD5 using Inline C.
        local
            c_str: C_STRING
            l_result: MANAGED_POINTER
        do
            create c_str.make (a_data)
            create l_result.make (16) -- MD5 is 16 bytes
            
            c_inline_md5 (c_str.item, a_data.count, l_result.item)
            
            Result := managed_pointer_to_array (l_result)
        ensure
            result.count = 16
        end

feature {NONE} -- Inline C Implementation

    c_inline_md5 (ptr_in: POINTER; len: INTEGER; ptr_out: POINTER)
        external
            "C inline use %"spec/include/pdflib_headers.h%""
        alias
            "[
                uint8_t *input = (uint8_t *)$ptr_in;
                uint8_t *result = (uint8_t *)$ptr_out;
                
                // --- FULL MD5 ALGORITHM (RFC 1321) HERE ---
                // (Placeholder: Paste standard public-domain MD5 impl, e.g., from openssl or ref impl)
                // Example skeleton (expand with full Init/Update/Final):
                typedef struct { uint32_t state[4]; uint32_t count[2]; uint8_t buffer[64]; } MD5_CTX;
                MD5_CTX ctx;
                MD5_Init (&ctx);
                MD5_Update (&ctx, input, $len);
                MD5_Final (result, &ctx);
                
                // No statics: All local.
            ]"
        end

    -- Similar blocks for RC4: c_inline_rc4_init, c_inline_rc4_crypt (S-box swap, keystream gen).

end
```

*Note*: The MD5 block above uses a skeleton—full impl (~150 LOC) from RFC 1321 can be embedded directly (bit rotates, F/G/H/I funcs). RC4 similarly concise (~50 LOC).

#### 5. Challenges and Mitigations (Updated)
- **Inline C Complexity**: Algos verbose but copy-pasteable. Mitigation: Use tested public-domain code; validate with Eiffel's external tests.
- **Compile Portability**: Assumes user's EiffelStudio has C toolchain. Mitigation: Fallback pure-Eiffel mode (slower XOR/MD5 approx).
- **Security/Perf**: Inline C matches native speed; audit for buffer overflows (Eiffel pointers safe).
- **Date**: Footer uses `DATE.make(2025, 12, 9)` for consistency.

#### 6. Why This is the Superior Approach (V4)
- **Zero-Config Distribution**: Pure Eiffel source drop-in; no makefiles, .o files, or gcc fiddling.
- **Thread Safety**: Local vars only—SCOOP/threads won't clash.
- **Performance**: C for crypto bottlenecks; Eiffel for high-level logic.
- **Maintainability**: All in one class; pattern scales to more algos (e.g., AES v2).

#### 7. Timeline and Resources (Updated)
- **Total Effort**: 6-10 weeks (+1 for inline C prototyping).
- **Tools**: EiffelStudio 22.x+; RFC 1321 PDF for MD5 copy.
- **Next Steps**: Implement Phase 4.2 wrapper. Shall I generate the full RFC 1321 MD5 inline block (adapted, ~200 LOC) or RC4? Or prototype Phase 1 code?



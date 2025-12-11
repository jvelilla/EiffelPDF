note
	description: "Cryptographic wrapper providing MD5 and RC4 via inline C."
	date: "2025-12-09"

class
	CRYPTO_WRAPPER

feature -- MD5 Operations

	md5_hash (a_data: STRING_8): ARRAY [NATURAL_8]
			-- Calculate MD5 hash of `a_data'.
			-- Returns 16-byte digest.
		local
			l_result: MANAGED_POINTER
			l_input: MANAGED_POINTER
			i: INTEGER
		do
			create l_result.make (16)
			create l_input.make (a_data.count)
			
			-- Copy input data to managed pointer
			from
				i := 1
			until
				i > a_data.count
			loop
				l_input.put_natural_8 (a_data.item (i).natural_32_code.to_natural_8, i - 1)
				i := i + 1
			end
			
			c_inline_md5 (l_input.item, a_data.count, l_result.item)
			
			Result := managed_pointer_to_array (l_result, 16)
		ensure
			valid_size: Result.count = 16
		end

feature -- RC4 Operations

	rc4_init (a_key: ARRAY [NATURAL_8]): ARRAY [NATURAL_8]
			-- Initialize RC4 S-box from `a_key'.
			-- Returns 256-byte S-box state.
		require
			valid_key: a_key.count >= 1 and a_key.count <= 256
		local
			l_key_ptr: MANAGED_POINTER
			l_sbox: MANAGED_POINTER
			i: INTEGER
		do
			create l_key_ptr.make (a_key.count)
			create l_sbox.make (256)
			
			-- Copy key to managed pointer
			from
				i := a_key.lower
			until
				i > a_key.upper
			loop
				l_key_ptr.put_natural_8 (a_key [i], i - a_key.lower)
				i := i + 1
			end
			
			c_inline_rc4_init (l_key_ptr.item, a_key.count, l_sbox.item)
			
			Result := managed_pointer_to_array (l_sbox, 256)
		ensure
			valid_size: Result.count = 256
		end

	rc4_crypt (a_sbox: ARRAY [NATURAL_8]; a_data: ARRAY [NATURAL_8]): ARRAY [NATURAL_8]
			-- Encrypt/decrypt `a_data' using RC4 with S-box `a_sbox'.
			-- RC4 is symmetric, so same operation for encryption and decryption.
		require
			valid_sbox: a_sbox.count = 256
			valid_data: a_data.count > 0
		local
			l_sbox_ptr: MANAGED_POINTER
			l_data_ptr: MANAGED_POINTER
			l_result: MANAGED_POINTER
			i: INTEGER
		do
			create l_sbox_ptr.make (256)
			create l_data_ptr.make (a_data.count)
			create l_result.make (a_data.count)
			
			-- Copy S-box
			from
				i := a_sbox.lower
			until
				i > a_sbox.upper
			loop
				l_sbox_ptr.put_natural_8 (a_sbox [i], i - a_sbox.lower)
				i := i + 1
			end
			
			-- Copy data
			from
				i := a_data.lower
			until
				i > a_data.upper
			loop
				l_data_ptr.put_natural_8 (a_data [i], i - a_data.lower)
				i := i + 1
			end
			
			c_inline_rc4_crypt (l_sbox_ptr.item, l_data_ptr.item, a_data.count, l_result.item)
			
			Result := managed_pointer_to_array (l_result, a_data.count)
		ensure
			valid_size: Result.count = a_data.count
		end

feature {NONE} -- Implementation

	managed_pointer_to_array (a_ptr: MANAGED_POINTER; a_count: INTEGER): ARRAY [NATURAL_8]
			-- Convert managed pointer to array.
		local
			i: INTEGER
		do
			create Result.make_filled (0, 1, a_count)
			from
				i := 1
			until
				i > a_count
			loop
				Result [i] := a_ptr.read_natural_8 (i - 1)
				i := i + 1
			end
		ensure
			valid_size: Result.count = a_count
		end

feature {NONE} -- Inline C: MD5

	c_inline_md5 (ptr_in: POINTER; len: INTEGER; ptr_out: POINTER)
			-- MD5 implementation (RFC 1321) via inline C.
		external
			"C inline use %"pdflib_headers.h%""
		alias
			"[
				/* Main MD5 function */
				uint8_t *input = (uint8_t *)$ptr_in;
				uint8_t *result = (uint8_t *)$ptr_out;
				MD5_CTX ctx;
				
				MD5Init(&ctx);
				MD5Update(&ctx, input, $len);
				MD5Final(result, &ctx);
			]"
		end

feature {NONE} -- Inline C: RC4

	c_inline_rc4_init (ptr_key: POINTER; key_len: INTEGER; ptr_sbox: POINTER)
			-- RC4 S-box initialization via inline C.
		external
			"C inline use %"pdflib_headers.h%""
		alias
			"[
				uint8_t *key = (uint8_t *)$ptr_key;
				uint8_t *S = (uint8_t *)$ptr_sbox;
				int i, j = 0;
				uint8_t temp;
				
				/* Initialize S-box */
				for (i = 0; i < 256; i++)
					S[i] = (uint8_t)i;
				
				/* Key scheduling algorithm (KSA) */
				for (i = 0; i < 256; i++) {
					j = (j + S[i] + key[i % $key_len]) % 256;
					temp = S[i];
					S[i] = S[j];
					S[j] = temp;
				}
			]"
		end

	c_inline_rc4_crypt (ptr_sbox: POINTER; ptr_data: POINTER; data_len: INTEGER; ptr_out: POINTER)
			-- RC4 encryption/decryption via inline C.
		external
			"C inline use %"pdflib_headers.h%""
		alias
			"[
				uint8_t *S_in = (uint8_t *)$ptr_sbox;
				uint8_t *data = (uint8_t *)$ptr_data;
				uint8_t *result = (uint8_t *)$ptr_out;
				uint8_t S[256];
				int i, j = 0, k = 0;
				uint8_t temp;
				
				/* Copy S-box (don't modify original) */
				memcpy(S, S_in, 256);
				
				/* Pseudo-random generation algorithm (PRGA) */
				for (i = 0; i < $data_len; i++) {
					j = (j + 1) % 256;
					k = (k + S[j]) % 256;
					temp = S[j];
					S[j] = S[k];
					S[k] = temp;
					result[i] = data[i] ^ S[(S[j] + S[k]) % 256];
				}
			]"
		end

end

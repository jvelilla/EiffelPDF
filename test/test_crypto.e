note
	description: "Unit tests for cryptographic operations (MD5, RC4)."
	date: "2025-12-09"

class
	TEST_CRYPTO

create
	make

feature -- Initialization

	make
		do
			print ("Running Crypto Tests...%N")
			test_md5
			test_rc4
			print ("Crypto Tests Completed.%N")
		end

feature -- Tests

	test_md5
			-- Test MD5 against RFC 1321 vectors.
		local
			crypto: CRYPTO_WRAPPER
			hash: ARRAY [NATURAL_8]
			hex: STRING_8
		do
			print ("Testing MD5... ")
			create crypto
			
			-- Test 1: "" -> d41d8cd98f00b204e9800998ecf8427e
			hash := crypto.md5_hash ("")
			hex := bytes_to_hex (hash)
			check md5_empty: hex ~ "D41D8CD98F00B204E9800998ECF8427E" end
			
			-- Test 2: "a" -> 0cc175b9c0f1b6a831c399e269772661
			hash := crypto.md5_hash ("a")
			hex := bytes_to_hex (hash)
			check md5_a: hex ~ "0CC175B9C0F1B6A831C399E269772661" end
			
			-- Test 3: "abc" -> 900150983cd24fb0d6963f7d28e17f72
			hash := crypto.md5_hash ("abc")
			hex := bytes_to_hex (hash)
			check md5_abc: hex ~ "900150983CD24FB0D6963F7D28E17F72" end
			
			-- Test 4: "message digest" -> f96b697d7cb7938d525a2f31aaf161d0
			hash := crypto.md5_hash ("message digest")
			hex := bytes_to_hex (hash)
			check md5_phrase: hex ~ "F96B697D7CB7938D525A2F31AAF161D0" end
			
			print ("OK%N")
		end

	test_rc4
			-- Test RC4 against standard vectors.
		local
			crypto: CRYPTO_WRAPPER
			key: ARRAY [NATURAL_8]
			data: ARRAY [NATURAL_8]
			encrypted: ARRAY [NATURAL_8]
			decrypted: ARRAY [NATURAL_8]
			sbox: ARRAY [NATURAL_8]
			hex: STRING_8
		do
			print ("Testing RC4... ")
			create crypto
			
			-- Test 1: Key "Key", Plaintext "Plaintext"
			-- Key: 4B 65 79
			-- Plaintext: 50 6C 61 69 6E 74 65 78 74
			-- Expected Ciphertext: BB F3 16 E8 D9 40 AF 0A D3
			
			key := string_to_bytes ("Key")
			data := string_to_bytes ("Plaintext")
			
			-- Encrypt
			sbox := crypto.rc4_init (key)
			encrypted := crypto.rc4_crypt (sbox, data)
			
			hex := bytes_to_hex (encrypted)
			check rc4_encrypt: hex ~ "BBF316E8D940AF0AD3" end
			
			-- Decrypt (using new S-box and encrypted data)
			sbox := crypto.rc4_init (key)
			decrypted := crypto.rc4_crypt (sbox, encrypted)
			
			check rc4_decrypt: bytes_to_string (decrypted) ~ "Plaintext" end
			
			print ("OK%N")
		end

feature {NONE} -- Helpers

	string_to_bytes (s: STRING_8): ARRAY [NATURAL_8]
		local
			i: INTEGER
		do
			create Result.make_filled (0, 1, s.count)
			from
				i := 1
			until
				i > s.count
			loop
				Result [i] := s.item (i).natural_32_code.to_natural_8
				i := i + 1
			end
		end

	bytes_to_string (b: ARRAY [NATURAL_8]): STRING_8
		local
			i: INTEGER
		do
			create Result.make (b.count)
			from
				i := 1
			until
				i > b.count
			loop
				Result.append_character (b [i].to_character_8)
				i := i + 1
			end
		end

	bytes_to_hex (a_bytes: ARRAY [NATURAL_8]): STRING_8
			-- Convert byte array to hex string.
		local
			i: INTEGER
			hex_chars: STRING_8
		do
			hex_chars := "0123456789ABCDEF"
			create Result.make (a_bytes.count * 2)
			from
				i := a_bytes.lower
			until
				i > a_bytes.upper
			loop
				Result.append_character (hex_chars.item (((a_bytes [i] |>> 4) & 0x0F).to_integer_32 + 1))
				Result.append_character (hex_chars.item ((a_bytes [i] & 0x0F).to_integer_32 + 1))
				i := i + 1
			end
		end

end

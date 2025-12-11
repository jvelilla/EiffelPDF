note
	description: "Extensive test cases for PDF Security Handler (Revision 3) using AutoTest."
	date: "2025-12-11"
	testing: "type/manual"

class
	TEST_PDF_SECURITY_HANDLER

inherit
	EQA_TEST_SET

feature -- Test Support

	last_encryptor: detachable PDF_ENCRYPTOR

feature -- Tests

	test_padding_string
			-- Verify the padding string matches PDF spec.
		local
			pad: ARRAY [NATURAL_8]
			expected: ARRAY [NATURAL_8]
		do
			pad := common_padding_string
			expected := <<
				0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41,
				0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08,
				0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80,
				0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A
			>>
			assert ("Padding string correct", equal_arrays (pad, expected))
		end

	test_debug_vector
			-- Verify against the specific debug values from Phase 5 Implementation Notes.
		local
			enc: PDF_ENCRYPTOR
			file_id: ARRAY [NATURAL_8]
			key: ARRAY [NATURAL_8]
			u_cal: ARRAY [NATURAL_8]
			expected_u: ARRAY [NATURAL_8]
		do
			print ("%N[Test Debug Vector]%N")
			
			-- File ID: 00..0F
			create file_id.make_filled (0, 1, 16)
			across 1 |..| 16 as k loop file_id[k.item] := (k.item - 1).to_natural_8 end
			
			-- Create Encryptor with debug params
			create enc.make ("userpass", "ownerpass", file_id)
			-- enc.set_permissions (False, False, False, False) 
			-- Uses default -4
			
			-- Expected U (Corrected after fixing padding bug - confirmed match)
			expected_u := <<
				0xBF, 0xCF, 0xED, 0x56, 0x0C, 0x42, 0x83, 0xAC, 
				0x42, 0xE9, 0x06, 0xC4, 0xEF, 0x22, 0x64, 0xB1,
				0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
				0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
			>>
			
			print ("  Expected U: " + bytes_to_hex(expected_u) + "%N")
			print ("  Actual Enc U: " + bytes_to_hex(enc.u_value) + "%N")
			
			-- Compute manually
			key := compute_encryption_key ("userpass", enc.o_value, enc.permissions, file_id, enc.revision, enc.key_length)
			u_cal := compute_u_value (key, file_id, enc.revision)
			
			print ("  Calc U: " + bytes_to_hex(u_cal) + "%N")
			
			assert ("Enc U matches Expected", arrays_equal_prefix (enc.u_value, expected_u, 16))
			assert ("Calc U matches Expected", arrays_equal_prefix (u_cal, expected_u, 16))
		end

	test_user_password_authentication
			-- Verify that the generated U value authenticates with the User Password.
			-- This implements Algorithm 3.6 (User Password Check).
		local
			enc: PDF_ENCRYPTOR
			file_id: ARRAY [NATURAL_8]
			pass: BOOLEAN
		do
			-- Setup
			create file_id.make_filled (0, 1, 16) -- Zero ID
			create enc.make ("user", "owner", file_id)
			last_encryptor := enc
			
			-- Verify User Password
			pass := authenticate_user_password (enc, "user", file_id)
			assert ("User password 'user' should authenticate", pass)
			
			-- Verify Wrong Password
			pass := authenticate_user_password (enc, "wrong", file_id)
			assert ("User password 'wrong' should NOT authenticate", not pass)
		end

	test_owner_password_authentication
			-- Verify that the generated O value authenticates with the Owner Password.
			-- This implements Algorithm 3.7 (Owner Password Check).
		local
			enc: PDF_ENCRYPTOR
			file_id: ARRAY [NATURAL_8]
			pass: BOOLEAN
		do
			-- Setup
			create file_id.make_filled (0, 1, 16)
			create enc.make ("user", "owner", file_id)
			last_encryptor := enc
			
			-- Verify Owner Password
			pass := authenticate_owner_password_and_check (enc, "owner", file_id)
			assert ("Owner password 'owner' should authenticate", pass)
			
			pass := authenticate_owner_password_and_check (enc, "wrong", file_id)
			assert ("Owner password 'wrong' should NOT authenticate", not pass)
		end
		
	test_permissions_check
			-- Verify permissions encoding.
		local
			enc: PDF_ENCRYPTOR
			file_id: ARRAY [NATURAL_8]
		do
			create file_id.make_filled (0, 1, 16)
			create enc.make ("u", "o", file_id)
			
			-- Default permissions (all false -> -4?)
			-- Wait, enc.make sets default_permissions = -4.
			assert ("Default permissions is -4", enc.permissions = -4) 
		end

feature {NONE} -- Implementation: Algorithms

	common_padding_string: ARRAY [NATURAL_8]
		do
			Result := <<
				0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41,
				0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08,
				0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80,
				0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A
			>>
		end

	pad_password (pwd: STRING_32): ARRAY [NATURAL_8]
		local
			s: STRING_8
			i: INTEGER
			pad: ARRAY [NATURAL_8]
		do
			pad := common_padding_string
			s := pwd.to_string_8
			if s.count > 32 then
				s := s.substring (1, 32)
			end
			
			create Result.make_filled (0, 1, 32)
			from i := 1 until i > s.count loop
				Result [i] := s.item (i).natural_32_code.to_natural_8
				i := i + 1
			end
			from until i > 32 loop
				Result [i] := pad [i - s.count]
				i := i + 1
			end
		end

	authenticate_user_password (enc: PDF_ENCRYPTOR; pwd_str: STRING; id: ARRAY [NATURAL_8]): BOOLEAN
			-- Check if `pwd_str' works as user password for `enc'.
		local
			key: ARRAY [NATURAL_8]
			u_prime: ARRAY [NATURAL_8]
		do
			key := compute_encryption_key (pwd_str, enc.o_value, enc.permissions, id, enc.revision, enc.key_length)
			u_prime := compute_u_value (key, id, enc.revision)
			
			Result := arrays_equal_prefix (u_prime, enc.u_value, 16)
			
			if not Result then
				print ("%N[Auth Failure Debug - Testing: '" + pwd_str + "']%N")
				print ("  Enc U: " + bytes_to_hex(enc.u_value) + "%N")
				print ("  Cal U: " + bytes_to_hex(u_prime) + "%N")
				print ("  FileKey: " + bytes_to_hex(key) + "%N")
				print ("  Perms: " + enc.permissions.out + "%N")
			end
		end
		
	bytes_to_hex (a_bytes: ARRAY [NATURAL_8]): STRING
		local
			i: INTEGER
			hex_chars: STRING
		do
			hex_chars := "0123456789ABCDEF"
			create Result.make (a_bytes.count * 2)
			from i := a_bytes.lower until i > a_bytes.upper loop
				Result.append_character (hex_chars.item (((a_bytes [i] |>> 4) & 0x0F).to_integer_32 + 1))
				Result.append_character (hex_chars.item ((a_bytes [i] & 0x0F).to_integer_32 + 1))
				i := i + 1
			end
		end

	authenticate_owner_password_and_check (enc: PDF_ENCRYPTOR; owner_pwd: STRING; id: ARRAY [NATURAL_8]): BOOLEAN
			-- Check if `owner_pwd` works as owner password.
			-- Implements reverse of Algorithm 3.3 to extract user password from O value.
		local
			key: ARRAY [NATURAL_8]
			u_prime: ARRAY [NATURAL_8]
			crypto: CRYPTO_WRAPPER
			padded_owner: ARRAY [NATURAL_8]
			hash: ARRAY [NATURAL_8]
			i, j: INTEGER
			temp_key: ARRAY [NATURAL_8]
			sbox: ARRAY [NATURAL_8]
			decrypted_o: ARRAY [NATURAL_8]
		do
			create crypto
			
			-- Step 1: Compute owner key (same as Algorithm 3.3 steps 1-4)
			padded_owner := pad_password (owner_pwd.to_string_32)
			hash := crypto.md5_hash (array_to_string (padded_owner))
			
			-- Step 2: For Revision 3, do 50 MD5 iterations
			if enc.revision = 3 then
				from i := 1 until i > 50 loop
					hash := crypto.md5_hash (array_to_string (hash))
					i := i + 1
				end
			end
			
			-- Step 3: Extract first key_length bytes as owner key
			create key.make_filled (0, 1, enc.key_length)
			from i := 1 until i > enc.key_length loop
				key [i] := hash [i]
				i := i + 1
			end
			
			-- Step 4: Decrypt O value to recover padded user password
			-- This reverses Algorithm 3.3 steps 6-7
			decrypted_o := enc.o_value.deep_twin
			
			if enc.revision = 3 then
				-- For Rev 3, undo 19 RC4 iterations (in reverse order: 19 down to 1)
				from i := 19 until i < 1 loop
					create temp_key.make_filled (0, 1, enc.key_length)
					from j := 1 until j > enc.key_length loop
						temp_key [j] := (key [j].to_integer_32.bit_xor (i)).to_natural_8
						j := j + 1
					end
					sbox := crypto.rc4_init (temp_key)
					decrypted_o := crypto.rc4_crypt (sbox, decrypted_o)
					i := i - 1
				end
			end
			
			-- Step 5: Decrypt with initial key (reverses step 6 of Algorithm 3.3)
			sbox := crypto.rc4_init (key)
			decrypted_o := crypto.rc4_crypt (sbox, decrypted_o)
			
			-- Step 6: Now decrypted_o contains the padded user password
			-- Use it to compute encryption key and verify against U value
			key := compute_encryption_key_from_padded (decrypted_o, enc.o_value, enc.permissions, id, enc.revision, enc.key_length)
			u_prime := compute_u_value (key, id, enc.revision)
			
			-- Step 7: Authentication succeeds if computed U matches stored U
			Result := arrays_equal_prefix (u_prime, enc.u_value, 16)
		end


	compute_encryption_key (pwd: STRING; o_val: ARRAY[NATURAL_8]; perms: INTEGER; id: ARRAY [NATURAL_8]; rev, klen: INTEGER): ARRAY [NATURAL_8]
		local
			padded: ARRAY [NATURAL_8]
		do
			padded := pad_password (pwd.to_string_32)
			Result := compute_encryption_key_from_padded (padded, o_val, perms, id, rev, klen)
		end
		
	compute_encryption_key_from_padded (padded_user: ARRAY [NATURAL_8]; o_val: ARRAY[NATURAL_8]; perms: INTEGER; id: ARRAY [NATURAL_8]; rev, klen: INTEGER): ARRAY [NATURAL_8]
		local
			hash_input: ARRAY [NATURAL_8]
			hash: ARRAY [NATURAL_8]
			crypto: CRYPTO_WRAPPER
			i, idx, len: INTEGER
		do
			create crypto
			len := 32 + 4 + 16
			if rev >= 3 then len := len + 32 end
			
			create hash_input.make_filled (0, 1, len)
			idx := 1
			-- Padded User
			from i := 1 until i > 32 loop
				hash_input[idx] := padded_user[i]
				idx := idx + 1; i := i + 1
			end
			
			-- O Value
			if rev >= 3 then
				from i := 1 until i > 32 loop
					hash_input[idx] := o_val[i]
					idx := idx + 1; i := i + 1
				end
			end
			
			-- Perms (Little Endian)
			hash_input[idx] := (perms & 0xFF).to_natural_8
			hash_input[idx+1] := ((perms |>> 8) & 0xFF).to_natural_8
			hash_input[idx+2] := ((perms |>> 16) & 0xFF).to_natural_8
			hash_input[idx+3] := ((perms |>> 24) & 0xFF).to_natural_8
			idx := idx + 4
			
			-- File ID
			from i := 1 until i > 16 loop
				hash_input[idx] := id[i]
				idx := idx + 1; i := i + 1
			end
			
			-- Hash
			hash := crypto.md5_hash (array_to_string (hash_input))
			
			if rev >= 3 then
				from i := 1 until i > 50 loop
					hash := crypto.md5_hash (array_to_string (hash))
					i := i + 1
				end
			end
			
			create Result.make_filled (0, 1, klen)
			from i := 1 until i > klen loop
				Result[i] := hash[i]
				i := i + 1
			end
		end

	compute_u_value (enc_key: ARRAY[NATURAL_8]; id: ARRAY [NATURAL_8]; rev: INTEGER): ARRAY [NATURAL_8]
		local
			crypto: CRYPTO_WRAPPER
			hash_input, hash, pad: ARRAY [NATURAL_8]
			sbox, temp_key, final_u: ARRAY [NATURAL_8]
			i, j, idx: INTEGER
		do
			create crypto
			pad := common_padding_string
			
			if rev = 2 then
				sbox := crypto.rc4_init (enc_key)
				Result := crypto.rc4_crypt (sbox, pad)
			else
				create hash_input.make_filled (0, 1, 32 + 16)
				idx := 1
				from i := 1 until i > 32 loop
					hash_input[idx] := pad[i]
					idx := idx + 1; i := i + 1
				end
				from i := 1 until i > 16 loop
					hash_input[idx] := id[i]
					idx := idx + 1; i := i + 1
				end
				
				hash := crypto.md5_hash (array_to_string (hash_input))
				
				sbox := crypto.rc4_init (enc_key)
				hash := crypto.rc4_crypt (sbox, hash)
				
				from i := 1 until i > 19 loop
					create temp_key.make_filled (0, 1, enc_key.count)
					from j := 1 until j > enc_key.count loop
						temp_key[j] := (enc_key[j].to_integer_32.bit_xor (i)).to_natural_8
						j := j + 1
					end
					sbox := crypto.rc4_init (temp_key)
					hash := crypto.rc4_crypt (sbox, hash)
					i := i + 1
				end
				
				create Result.make_filled (0, 1, 32)
				from i := 1 until i > 16 loop
					Result[i] := hash[i]
					i := i + 1
				end
				-- Pad with zeros (implied 0 init) ? Spec says "arbitrary", we use 0.
			end
		end

	array_to_string (a: ARRAY [NATURAL_8]): STRING_8
		local i: INTEGER
		do
			create Result.make (a.count)
			from i := a.lower until i > a.upper loop
				Result.append_character (a[i].to_character_8)
				i := i + 1
			end
		end

	equal_arrays (a, b: ARRAY [NATURAL_8]): BOOLEAN
		local i: INTEGER
		do
			if a.count /= b.count then
				Result := False
			else
				Result := True
				from i := 1 until i > a.count loop
					if a[i] /= b[i] then Result := False end
					i := i + 1
				end
			end
		end
		
	arrays_equal_prefix (a, b: ARRAY [NATURAL_8]; len: INTEGER): BOOLEAN
		local i: INTEGER
		do
			Result := True
			from i := 1 until i > len loop
				if a[i] /= b[i] then Result := False end
				i := i + 1
			end
		end

end

note
	description: "PDF encryption orchestrator using Standard Security Handler (PDF 1.7)."
	date: "2025-12-09"

class
	PDF_ENCRYPTOR

create
	make

feature -- Initialization

	make (a_user_password, a_owner_password: READABLE_STRING_GENERAL; a_file_id: ARRAY [NATURAL_8])
			-- Initialize encryptor with passwords and file ID.
			-- Note: Empty a_user_password creates a PDF that opens without password prompt.
		require
			owner_not_empty: not a_owner_password.is_empty
			valid_file_id: a_file_id.count = 16
		do
			user_password := a_user_password.to_string_32
			owner_password := a_owner_password.to_string_32
			file_id := a_file_id
			permissions := Default_permissions
			revision := 3  -- Rev 3 = 128-bit
			key_length := 16  -- 128 bits = 16 bytes
			
			create crypto
			
			-- Order is critical:
			-- 1. Compute O (depends only on passwords)
			-- 2. Compute Key (depends on O, P, ID)
			-- 3. Compute U (depends on Key, ID)
			compute_o_value
			compute_encryption_key
			compute_u_value
		ensure
			passwords_set: user_password /= Void and owner_password /= Void
			file_id_set: file_id = a_file_id
			key_computed: encryption_key /= Void
		end

feature -- Access

	o_value: ARRAY [NATURAL_8]
			-- Owner password value (32 bytes).

	u_value: ARRAY [NATURAL_8]
			-- User password value (32 bytes).

	permissions: INTEGER
			-- Permission flags (P value).

	revision: INTEGER
			-- Security handler revision (2 or 3).

	key_length: INTEGER
			-- Encryption key length in bytes (5 for Rev 2, 16 for Rev 3).

feature -- Element Change

	set_permissions (allow_print, allow_modify, allow_copy, allow_annotate: BOOLEAN)
			-- Set document permissions.
		local
			p: INTEGER
		do
			p := 0
			if allow_print then
				p := p | 0x0004  -- Bit 3
			end
			if allow_modify then
				p := p | 0x0008  -- Bit 4
			end
			if allow_copy then
				p := p | 0x0010  -- Bit 5
			end
			if allow_annotate then
				p := p | 0x0020  -- Bit 6
			end
			
			-- Set high-order bits (required by PDF spec)
			p := p | 0xFFFFF0C0
			
			permissions := p
			
			-- Recompute encryption values
			compute_encryption_key
			compute_u_value
		ensure
			permissions_set: permissions /= 0
		end

	set_permissions_from_object (p: PDF_PERMISSIONS)
			-- Set permissions from PDF_PERMISSIONS object.
		require
			p_attached: attached p
		do
			permissions := p.p_value
			
			-- Recompute encryption values
			compute_encryption_key
			compute_u_value
		ensure
			permissions_set: permissions = p.p_value
		end

feature -- Encryption

	encrypt_string (obj_num, gen_num: INTEGER; a_string: STRING_8): STRING_8
			-- Encrypt string for object `obj_num' generation `gen_num'.
		require
			valid_object: obj_num > 0
			valid_generation: gen_num >= 0
		local
			obj_key: ARRAY [NATURAL_8]
			encrypted: ARRAY [NATURAL_8]
			input: ARRAY [NATURAL_8]
			sbox: ARRAY [NATURAL_8]
			i: INTEGER
		do
			-- Derive object-specific key
			obj_key := derive_object_key (obj_num, gen_num)
			
			-- Convert string to byte array
			create input.make_filled (0, 1, a_string.count)
			from
				i := 1
			until
				i > a_string.count
			loop
				input [i] := a_string.item (i).natural_32_code.to_natural_8
				i := i + 1
			end
			
			-- Encrypt with RC4
			sbox := crypto.rc4_init (obj_key)
			encrypted := crypto.rc4_crypt (sbox, input)
			
			-- Convert to hex string
			Result := bytes_to_hex (encrypted)
		ensure
			not_empty: not Result.is_empty
		end

	encrypt_stream (obj_num, gen_num: INTEGER; a_data: ARRAY [NATURAL_8]): ARRAY [NATURAL_8]
			-- Encrypt stream data for object `obj_num' generation `gen_num'.
		require
			valid_object: obj_num > 0
			valid_generation: gen_num >= 0
			valid_data: a_data.count > 0
		local
			obj_key: ARRAY [NATURAL_8]
			sbox: ARRAY [NATURAL_8]
		do
			-- Derive object-specific key
			obj_key := derive_object_key (obj_num, gen_num)
			
			-- Encrypt with RC4
			sbox := crypto.rc4_init (obj_key)
			Result := crypto.rc4_crypt (sbox, a_data)
		ensure
			same_size: Result.count = a_data.count
		end

feature {NONE} -- Implementation: Key Derivation

	compute_encryption_key
			-- Compute file encryption key (Algorithm 3.2 from PDF spec).
		local
			padded_user: ARRAY [NATURAL_8]
			hash_input: ARRAY [NATURAL_8]
			hash: ARRAY [NATURAL_8]
			i, idx: INTEGER
			input_len: INTEGER
		do
			-- Step 1: Pad user password
			padded_user := pad_password (user_password)
			
			-- Calculate hash input length
			-- 32 bytes (password) + 4 bytes (permissions) + 16 bytes (file id) = 52 bytes
			input_len := 32 + 4 + 16
			
			-- Add 32 bytes for O value if Revision 3
			if revision >= 3 then
				input_len := input_len + 32
			end
			
			-- Step 2: Initialize hash input
			create hash_input.make_filled (0, 1, input_len)
			idx := 1
			
			-- Copy padded password
			from
				i := 1
			until
				i > 32
			loop
				hash_input [idx] := padded_user [i]
				idx := idx + 1
				i := i + 1
			end
			
			-- Step 3: Append O value (Revision 3 or greater ONLY)
			if revision >= 3 then
				from
					i := 1
				until
					i > 32
				loop
					hash_input [idx] := o_value [i]
					idx := idx + 1
					i := i + 1
				end
			end
			
			-- Step 4: Append permissions (low-order byte first)
			hash_input [idx] := (permissions & 0xFF).to_natural_8
			hash_input [idx + 1] := ((permissions |>> 8) & 0xFF).to_natural_8
			hash_input [idx + 2] := ((permissions |>> 16) & 0xFF).to_natural_8
			hash_input [idx + 3] := ((permissions |>> 24) & 0xFF).to_natural_8
			idx := idx + 4
			
			-- Step 5: Append file ID
			from
				i := 1
			until
				i > 16
			loop
				hash_input [idx] := file_id [i]
				idx := idx + 1
				i := i + 1
			end
			
			-- Step 6: Compute MD5 hash
			hash := crypto.md5_hash (array_to_string (hash_input))
			
			-- Step 7: For Rev 3, do 50 iterations
			if revision = 3 then
				from
					i := 1
				until
					i > 50
				loop
					hash := crypto.md5_hash (array_to_string (hash))
					i := i + 1
				end
			end
			
			-- Step 8: Take first key_length bytes
			create encryption_key.make_filled (0, 1, key_length)
			from
				i := 1
			until
				i > key_length
			loop
				encryption_key [i] := hash [i]
				i := i + 1
			end
		ensure
			key_created: encryption_key /= Void
			valid_length: encryption_key.count = key_length
		end

	compute_o_value
			-- Compute owner password value (Algorithm 3.3 from PDF spec).
		local
			padded_owner: ARRAY [NATURAL_8]
			hash: ARRAY [NATURAL_8]
			key: ARRAY [NATURAL_8]
			padded_user: ARRAY [NATURAL_8]
			sbox: ARRAY [NATURAL_8]
			i, j: INTEGER
			temp_key: ARRAY [NATURAL_8]
		do
			-- Step 1: Pad owner password
			padded_owner := pad_password (owner_password)
			
			-- Step 2: Compute MD5 hash
			hash := crypto.md5_hash (array_to_string (padded_owner))
			
			-- Step 3: For Rev 3, do 50 iterations
			if revision = 3 then
				from
					i := 1
				until
					i > 50
				loop
					hash := crypto.md5_hash (array_to_string (hash))
					i := i + 1
				end
			end
			
			-- Step 4: Take first key_length bytes as key
			create key.make_filled (0, 1, key_length)
			from
				i := 1
			until
				i > key_length
			loop
				key [i] := hash [i]
				i := i + 1
			end
			
			-- Step 5: Pad user password
			padded_user := pad_password (user_password)
			
			-- Step 6: Encrypt padded user password with key
			sbox := crypto.rc4_init (key)
			o_value := crypto.rc4_crypt (sbox, padded_user)
			
			-- Step 7: For Rev 3, do 19 iterations with modified key
			if revision = 3 then
				from
					i := 1
				until
					i > 19
				loop
					-- XOR each byte of key with iteration number
					create temp_key.make_filled (0, 1, key_length)
					from
						j := 1
					until
						j > key_length
					loop
						temp_key [j] := (key [j].to_integer_32.bit_xor (i)).to_natural_8
						j := j + 1
					end
					
					-- Encrypt with modified key
					sbox := crypto.rc4_init (temp_key)
					o_value := crypto.rc4_crypt (sbox, o_value)
					
					i := i + 1
				end
			end
		ensure
			o_value_created: o_value /= Void
			valid_length: o_value.count = 32
		end

	compute_u_value
			-- Compute user password value (Algorithm 3.4/3.5 from PDF spec).
		local
			hash_input: ARRAY [NATURAL_8]
			hash: ARRAY [NATURAL_8]
			sbox: ARRAY [NATURAL_8]
			i, j, idx: INTEGER
			temp_key: ARRAY [NATURAL_8]
			final_u: ARRAY [NATURAL_8]
		do
			if revision = 2 then
				-- Rev 2: Encrypt padding string
				sbox := crypto.rc4_init (encryption_key)
				u_value := crypto.rc4_crypt (sbox, Padding_string)
			else
				-- Rev 3: More complex algorithm
				-- Step 1: Create hash input (padding + file ID)
				create hash_input.make_filled (0, 1, 32 + 16)
				idx := 1
				
				from
					i := 1
				until
					i > 32
				loop
					hash_input [idx] := Padding_string [i]
					idx := idx + 1
					i := i + 1
				end
				
				from
					i := 1
				until
					i > 16
				loop
					hash_input [idx] := file_id [i]
					idx := idx + 1
					i := i + 1
				end
				
				-- Step 2: Compute MD5 hash
				hash := crypto.md5_hash (array_to_string (hash_input))
				
				-- Step 3: Encrypt hash with encryption key
				sbox := crypto.rc4_init (encryption_key)
				hash := crypto.rc4_crypt (sbox, hash)
				
				-- Step 4: Do 19 iterations with modified key
				from
					i := 1
				until
					i > 19
				loop
					-- XOR each byte of key with iteration number
					create temp_key.make_filled (0, 1, key_length)
					from
						j := 1
					until
						j > key_length
					loop
						temp_key [j] := (encryption_key [j].to_integer_32.bit_xor (i)).to_natural_8
						j := j + 1
					end
					
					-- Encrypt with modified key
					sbox := crypto.rc4_init (temp_key)
					hash := crypto.rc4_crypt (sbox, hash)
					
					i := i + 1
				end
				
				-- Step 5: Pad to 32 bytes (hash is 16 bytes, pad with arbitrary bytes)
				create final_u.make_filled (0, 1, 32)
				from
					i := 1
				until
					i > 16
				loop
					final_u [i] := hash [i]
					i := i + 1
				end
				-- Remaining 16 bytes stay as zeros (arbitrary padding)
				
				u_value := final_u
			end
		ensure
			u_value_created: u_value /= Void
			valid_length: u_value.count = 32
		end

	derive_object_key (obj_num, gen_num: INTEGER): ARRAY [NATURAL_8]
			-- Derive encryption key for specific object.
		local
			extended_key: ARRAY [NATURAL_8]
			hash: ARRAY [NATURAL_8]
			i: INTEGER
		do
			-- Create extended key: encryption_key + obj_num (3 bytes) + gen_num (2 bytes)
			create extended_key.make_filled (0, 1, key_length + 5)
			
			-- Copy encryption key
			from
				i := 1
			until
				i > key_length
			loop
				extended_key [i] := encryption_key [i]
				i := i + 1
			end
			
			-- Append object number (low-order byte first)
			extended_key [key_length + 1] := (obj_num & 0xFF).to_natural_8
			extended_key [key_length + 2] := ((obj_num |>> 8) & 0xFF).to_natural_8
			extended_key [key_length + 3] := ((obj_num |>> 16) & 0xFF).to_natural_8
			
			-- Append generation number (low-order byte first)
			extended_key [key_length + 4] := (gen_num & 0xFF).to_natural_8
			extended_key [key_length + 5] := ((gen_num |>> 8) & 0xFF).to_natural_8
			
			-- Hash the extended key
			hash := crypto.md5_hash (array_to_string (extended_key))
			
			-- Take first (key_length + 5) bytes, max 16
			create Result.make_filled (0, 1, (key_length + 5).min (16))
			from
				i := 1
			until
				i > Result.count
			loop
				Result [i] := hash [i]
				i := i + 1
			end
		ensure
			valid_key: Result /= Void and Result.count > 0
		end

feature {NONE} -- Implementation: Helpers

	pad_password (a_password: STRING_32): ARRAY [NATURAL_8]
			-- Pad password to 32 bytes using standard padding.
		local
			result_str: STRING_8
			i: INTEGER
			input_len: INTEGER
		do
			result_str := a_password.to_string_8
			
			-- Truncate or pad to 32 bytes
			if result_str.count > 32 then
				result_str := result_str.substring (1, 32)
			else
				input_len := result_str.count
				from
					i := input_len + 1
				until
					i > 32
				loop
					result_str.append_character (Padding_string [i - input_len].to_character_8)
					i := i + 1
				end
			end
			
			-- Convert to byte array
			create Result.make_filled (0, 1, 32)
			from
				i := 1
			until
				i > 32
			loop
				Result [i] := result_str.item (i).natural_32_code.to_natural_8
				i := i + 1
			end
		ensure
			valid_length: Result.count = 32
		end

	array_to_string (a_array: ARRAY [NATURAL_8]): STRING_8
			-- Convert byte array to STRING_8.
		local
			i: INTEGER
		do
			create Result.make (a_array.count)
			from
				i := a_array.lower
			until
				i > a_array.upper
			loop
				Result.append_character (a_array [i].to_character_8)
				i := i + 1
			end
		ensure
			same_length: Result.count = a_array.count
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
		ensure
			valid_length: Result.count = a_bytes.count * 2
		end

feature {NONE} -- Implementation: Attributes

	user_password: STRING_32
			-- User password.

	owner_password: STRING_32
			-- Owner password.

	file_id: ARRAY [NATURAL_8]
			-- File identifier (16 bytes).

	encryption_key: ARRAY [NATURAL_8]
			-- File encryption key.

	crypto: CRYPTO_WRAPPER
			-- Cryptographic operations wrapper.

feature {NONE} -- Constants

	Padding_string: ARRAY [NATURAL_8]
			-- Standard PDF password padding string.
		once
			Result := <<
				0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41,
				0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08,
				0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80,
				0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A
			>>
		end

	Default_permissions: INTEGER = -4
			-- Default permissions (all allowed).

invariant
	valid_revision: revision = 2 or revision = 3
	valid_key_length: (revision = 2 implies key_length = 5) and (revision = 3 implies key_length = 16)

end

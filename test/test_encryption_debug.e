note
	description: "Debug encryption values to diagnose Adobe Reader issues."
	date: "2025-12-11"

class
	TEST_ENCRYPTION_DEBUG

create
	make

feature -- Initialization

	make
		local
			file_id: ARRAY [NATURAL_8]
			enc: PDF_ENCRYPTOR
			crypto: CRYPTO_WRAPPER
		do
			print ("=== Encryption Debug ===%N%N")
			
			-- Create a simple file ID
			create file_id.make_filled (0, 1, 16)
			across 1 |..| 16 as i loop
				file_id [i.item] := (i.item - 1).to_natural_8
			end
			
			print ("File ID: ")
			print (bytes_to_hex (file_id))
			print ("%N%N")
			
			-- Create encryptor with simple passwords
			create enc.make ("userpass", "ownerpass", file_id)
			
			print ("Encryption Parameters:%N")
			print ("  Revision: " + enc.revision.out + "%N")
			print ("  Key Length: " + enc.key_length.out + " bytes%N")
			print ("  Permissions: " + enc.permissions.out + "%N")
			print ("%N")
			
			print ("O Value (32 bytes):%N  ")
			print (bytes_to_hex (enc.o_value))
			print ("%N%N")
			
			print ("U Value (32 bytes):%N  ")
			print (bytes_to_hex (enc.u_value))
			print ("%N%N")
			
			-- Test MD5
			create crypto
			print ("MD5 Test:%N")
			print ("  MD5('') = ")
			print (bytes_to_hex (crypto.md5_hash ("")))
			print ("%N")
			print ("  Expected: D41D8CD98F00B204E9800998ECF8427E%N%N")
			
			-- Test RC4
			print ("RC4 Test:%N")
			print ("  Key='Key', Plain='Plaintext'%N")
			print ("  Encrypted = ")
			print (bytes_to_hex (crypto.rc4_crypt (
				crypto.rc4_init (string_to_bytes ("Key")),
				string_to_bytes ("Plaintext")
			)))
			print ("%N")
			print ("  Expected: BBF316E8D940AF0AD3%N")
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

	bytes_to_hex (a_bytes: ARRAY [NATURAL_8]): STRING_8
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

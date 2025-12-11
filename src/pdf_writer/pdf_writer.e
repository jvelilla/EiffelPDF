note
	description: "Handles low-level PDF file generation and object serialization."

class
	PDF_WRITER

create
	make

feature -- Initialization

	make
			-- Initialize writer.
		do
			create buffer.make_empty
			create xrefs.make(0)
			object_count := 0
			write_header
		end

feature -- Access

	buffer: STRING_8
			-- The PDF file content being built.

	object_count: INTEGER
			-- Current number of objects written.

feature -- Element Change

	set_encryptor (enc: PDF_ENCRYPTOR)
			-- Set encryptor for this write session.
		require
			valid_encryptor: attached enc
		do
			encryptor := enc
		ensure
			encryptor_set: encryptor = enc
		end

feature -- Basic Operations

	add_object (content: READABLE_STRING_GENERAL): INTEGER
			-- Write an object to the buffer and return its ID.
		require
			content_attached: attached content
		local
			id: INTEGER
			content_s8: STRING_8
			encrypted_content: STRING_8
		do
			id := object_count + 1
			object_count := object_count + 1
			
			-- Convert content to STRING_8
			content_s8 := content.to_string_8
			
			-- Encrypt content if encryptor is set
			if attached encryptor as enc then
				encrypted_content := encrypt_object_content (enc, id, 0, content_s8)
			else
				encrypted_content := content_s8
			end
			
			-- Record offset (byte position from start of file)
			xrefs.extend (buffer.count)
			
			buffer.append (id.out + " 0 obj%N")
			buffer.append (encrypted_content)
			if not encrypted_content.ends_with ("%N") then
				buffer.append ("%N")
			end
			buffer.append ("endobj%N")
			
			Result := id
		ensure
			object_added: object_count = old object_count + 1
		end

	write_to_file (file_path: READABLE_STRING_GENERAL)
			-- Save the PDF buffer to a file.
			-- Supports Unicode file paths.
		require
			path_attached: attached file_path
		local
			f: RAW_FILE
		do
			create f.make_create_read_write (file_path)
			f.put_string (buffer)
			f.close
		end

	finish (root_id: INTEGER)
			-- Write Xref table and Trailer, concluding the PDF.
		local
			start_xref: INTEGER
			i: INTEGER
		do
			start_xref := buffer.count
			
			buffer.append ("xref%N")
			buffer.append ("0 " + (object_count + 1).out + "%N")
			buffer.append ("0000000000 65535 f %N") -- Object 0
			
			from
				i := 1
			until
				i > object_count
			loop
				buffer.append (formatted_offset(xrefs[i]) + " 00000 n %N")
				i := i + 1
			end
			
			buffer.append ("trailer%N")
			buffer.append ("<< /Size " + (object_count + 1).out + "%N")
			buffer.append ("   /Root " + root_id.out + " 0 R%N")
			buffer.append (">>%N")
			buffer.append ("startxref%N")
			buffer.append (start_xref.out + "%N")
			buffer.append ("%%EOF%N")
		end

	finish_with_id (root_id: INTEGER; a_file_id: ARRAY [NATURAL_8])
			-- Write Xref table and Trailer with file ID and encryption.
		require
			valid_file_id: a_file_id.count = 16
		local
			start_xref: INTEGER
			i: INTEGER
			encrypt_obj_id: INTEGER
		do
			-- If encryption is enabled, write encryption dictionary as an object
			if attached encryptor as enc then
				encrypt_obj_id := add_object (build_encrypt_dict (enc))
			end
			
			start_xref := buffer.count
			
			buffer.append ("xref%N")
			buffer.append ("0 " + (object_count + 1).out + "%N")
			buffer.append ("0000000000 65535 f %N") -- Object 0
			
			from
				i := 1
			until
				i > object_count
			loop
				buffer.append (formatted_offset(xrefs[i]) + " 00000 n %N")
				i := i + 1
			end
			
			buffer.append ("trailer%N")
			buffer.append ("<< /Size " + (object_count + 1).out + "%N")
			buffer.append ("   /Root " + root_id.out + " 0 R%N")
			
			-- Add file ID
			buffer.append ("   /ID [<")
			buffer.append (bytes_to_hex (a_file_id))
			buffer.append ("> <")
			buffer.append (bytes_to_hex (a_file_id))
			buffer.append (">]%N")
			
			-- Add encryption reference if enabled
			if encrypt_obj_id > 0 then
				buffer.append ("   /Encrypt " + encrypt_obj_id.out + " 0 R%N")
			end
			
			buffer.append (">>%N")
			buffer.append ("startxref%N")
			buffer.append (start_xref.out + "%N")
			buffer.append ("%%EOF%N")
		end

feature {NONE} -- Implementation

	xrefs: ARRAYED_LIST [INTEGER]
			-- Stores byte offsets of objects.

	encryptor: detachable PDF_ENCRYPTOR
			-- PDF encryptor if encryption is enabled.

	write_header
			-- Write PDF header.
		do
			buffer.append ("%%PDF-1.4%N")
		end

	escape_pdf_text_string (s: READABLE_STRING_GENERAL): STRING_8
			-- Convert string to PDF text string format.
			-- Returns: (text) for ASCII or <FEFF...> for Unicode.
			-- Uses UTF-16BE encoding with BOM for Unicode strings.
		require
			text_attached: attached s
		local
			is_ascii: BOOLEAN
			code: NATURAL_32
			hex: STRING_8
			s32: STRING_32
		do
			-- Convert to STRING_32 for iteration
			s32 := s.to_string_32
			
			-- Check if ASCII-only
			is_ascii := True
			across s32 as c loop
				if c.item.natural_32_code > 127 then
					is_ascii := False
				end
			end
			
			if is_ascii then
				-- Use literal string format: (text)
				create Result.make (s32.count + 2)
				Result.append_character ('(')
				-- Escape special characters
				across s32 as c loop
					if c.item = '(' or c.item = ')' or c.item = '\' then
						Result.append_character ('\')
					end
					Result.append_character (c.item.to_character_8)
				end
				Result.append_character (')')
			else
				-- Use hex string format: <FEFF...> (UTF-16BE with BOM)
				create Result.make (s32.count * 4 + 6)
				Result.append_character ('<')
				Result.append ("FEFF")  -- BOM for UTF-16BE
				
				-- Convert to UTF-16BE (simplified - handles BMP only)
				across s32 as c loop
					code := c.item.natural_32_code
					if code <= 0xFFFF then
						-- Basic Multilingual Plane - single 16-bit value
						hex := code.to_hex_string
						-- Pad to 4 hex digits
						from
						until
							hex.count >= 4
						loop
							hex.prepend ("0")
						end
						Result.append (hex)
					else
						-- Surrogate pair needed (for emoji, etc.)
						-- High surrogate: 0xD800 + ((code - 0x10000) >> 10)
						-- Low surrogate: 0xDC00 + ((code - 0x10000) & 0x3FF)
						code := code - 0x10000
						hex := (0xD800 + (code |>> 10)).to_hex_string
						from until hex.count >= 4 loop hex.prepend ("0") end
						Result.append (hex)
						hex := (0xDC00 + (code & 0x3FF)).to_hex_string
						from until hex.count >= 4 loop hex.prepend ("0") end
						Result.append (hex)
					end
				end
				
				Result.append_character ('>')
			end
		ensure
			not_empty: attached Result and then not Result.is_empty
		end

	formatted_offset (offset: INTEGER): STRING_8
			-- Format offset as 10-digit string.
		do
			Result := offset.out
			from
			until
				Result.count >= 10
			loop
				Result.prepend ("0")
			end
		ensure
			length_ten: Result.count = 10
		end

	build_encrypt_dict (enc: PDF_ENCRYPTOR): STRING_8
			-- Build encryption dictionary.
		require
			valid_encryptor: attached enc
		local
			v_value: INTEGER
		do
			-- Determine V (encryption algorithm version) based on R (revision)
			-- R=2 (40-bit) -> V=1
			-- R=3 (128-bit) -> V=2
			if enc.revision = 3 then
				v_value := 2
			else
				v_value := 1
			end
			
			create Result.make (200)
			Result.append ("<< /Filter /Standard%N")
			Result.append ("   /V " + v_value.out + "%N")
			Result.append ("   /R " + enc.revision.out + "%N")
			Result.append ("   /Length " + (enc.key_length * 8).out + "%N")
			Result.append ("   /O <" + bytes_to_hex (enc.o_value) + ">%N")
			Result.append ("   /U <" + bytes_to_hex (enc.u_value) + ">%N")
			Result.append ("   /P " + enc.permissions.out + "%N")
			Result.append (">>")
		ensure
			not_empty: not Result.is_empty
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

	encrypt_object_content (enc: PDF_ENCRYPTOR; obj_num, gen_num: INTEGER; content: STRING_8): STRING_8
			-- Encrypt strings and streams in PDF object content.
		require
			valid_encryptor: attached enc
			valid_object: obj_num > 0
			valid_generation: gen_num >= 0
		local
			stream_pos, stream_end_pos: INTEGER
			before_stream, stream_content, after_stream: STRING_8
			stream_bytes: ARRAY [NATURAL_8]
			encrypted_bytes: ARRAY [NATURAL_8]
			i: INTEGER
		do
			-- Check if this is the Encrypt dictionary itself - don't encrypt it
			if content.has_substring ("/Filter /Standard") then
				Result := content
			-- Check if content has a stream
			elseif content.has_substring ("stream") and content.has_substring ("endstream") then
				stream_pos := content.substring_index ("stream", 1)
				stream_end_pos := content.substring_index ("endstream", stream_pos)
				
				if stream_pos > 0 and stream_end_pos > stream_pos then
					-- Extract parts
					before_stream := content.substring (1, stream_pos + 5)  -- Include "stream"
					
					-- Find actual stream data start (after newline)
					stream_pos := stream_pos + 6
					if stream_pos <= content.count and then content.item (stream_pos) = '%N' then
						stream_pos := stream_pos + 1
					elseif stream_pos + 1 <= content.count and then 
						   content.item (stream_pos) = '%R' and then 
						   content.item (stream_pos + 1) = '%N' then
						stream_pos := stream_pos + 2
					end
					
					-- Find stream data end (before newline before "endstream")
					stream_end_pos := stream_end_pos - 1
					if stream_end_pos > 0 and then content.item (stream_end_pos) = '%N' then
						stream_end_pos := stream_end_pos - 1
					end
					if stream_end_pos > 0 and then content.item (stream_end_pos) = '%R' then
						stream_end_pos := stream_end_pos - 1
					end
					
					stream_content := content.substring (stream_pos, stream_end_pos)
					after_stream := content.substring (content.substring_index ("endstream", 1), content.count)
					
					-- Convert stream to bytes
					create stream_bytes.make_filled (0, 1, stream_content.count)
					from
						i := 1
					until
						i > stream_content.count
					loop
						stream_bytes [i] := stream_content.item (i).natural_32_code.to_natural_8
						i := i + 1
					end
					
					-- Encrypt
					encrypted_bytes := enc.encrypt_stream (obj_num, gen_num, stream_bytes)
					
					-- Rebuild content
					create Result.make (before_stream.count + encrypted_bytes.count + after_stream.count + 2)
					Result.append (before_stream)
					Result.append ("%N")
					from
						i := 1
					until
						i > encrypted_bytes.count
					loop
						Result.append_character (encrypted_bytes [i].to_character_8)
						i := i + 1
					end
					Result.append ("%N")
					Result.append (after_stream)
				else
					Result := content
				end
			else
				-- No stream, return as-is
				Result := content
			end
		ensure
			not_empty: not Result.is_empty
		end

invariant
	buffer_attached: attached buffer

end

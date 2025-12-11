note
	description: "Basic PDF Reader for extracted metadata and permissions."

class
	PDF_READER

create
	make

feature -- Initialization

	make
		do
			header_version := "1.7"
		end

feature -- Access

	permissions: detachable PDF_PERMISSIONS
			-- Permissions extracted from the last read file.

	is_encrypted: BOOLEAN
			-- Was the last file encrypted?
            
    header_version: STRING
            -- PDF Version

feature -- Processing

	read_from_file (file_path: READABLE_STRING_GENERAL)
			-- Read PDF structure from file.
		local
			f: RAW_FILE
			content: STRING_8
			p_index, val_start: INTEGER
			p_val: INTEGER
			val_str: STRING_8
            perms_index: INTEGER
		do
			permissions := Void
			is_encrypted := False
			
			create f.make_with_name (file_path)
			if f.exists and f.is_readable then
				f.open_read
				f.read_stream (f.count)
				content := f.last_string
				f.close -- Close explicitly
				
				-- 1. Check Encryption
				if content.substring_index ("/Encrypt", 1) > 0 then
					is_encrypted := True
					
					-- 2. Find /P value
					-- Search for "/P " (P followed by space or delimiter)
					p_index := content.substring_index ("/P ", 1)
                    if p_index = 0 then
                        p_index := content.substring_index ("/P%N", 1)
                    end
                    if p_index = 0 then
                        p_index := content.substring_index ("/P%R", 1)
                    end
                    
					if p_index > 0 then
						-- Read integer after "/P"
                        -- skip "/P" (2 chars) + at least 1 separator
                        val_start := p_index + 2
                        -- skip whitespace
                        from 
                        until val_start > content.count or else not is_whitespace (content.item (val_start))
                        loop
                            val_start := val_start + 1
                        end
                        
						val_str := read_token (content, val_start)
						if val_str.is_integer then
							p_val := val_str.to_integer
							create permissions.make_from_value (p_val)
						end
					end
				end
				
				-- 3. Check for /Perms (Lock without encryption)
				if not is_encrypted then
                    perms_index := content.substring_index ("/Perms", 1)
                    if perms_index > 0 then
                        -- For now, if /Perms exists, we assume we wanted to lock it.
                        -- But we don't know exact flags without parsing the dict.
                        -- Since we only put empty << >>, we can't really reconstruct flags.
                        -- But maybe for testing we assume a default restricted set?
                        -- Or maybe we just flag it?
                        -- Let's leave permissions Void but maybe have `has_perms_dict`?
                    end
                end
			end
		end

feature {NONE} -- Implementation

	read_token (s: STRING_8; start: INTEGER): STRING_8
			-- Read token starting at `start`.
		local
			i: INTEGER
			c: CHARACTER
            done: BOOLEAN
		do
			create Result.make_empty
			from
				i := start
			until
				i > s.count or done
			loop
				c := s.item (i)
				if is_delimiter (c) or is_whitespace (c) then
                    if Result.is_empty and c = '-' then
                        -- Negative number start
                        Result.append_character (c)
                    elseif Result.is_empty and (is_whitespace (c)) then
                         -- Skip leading whitespace (should be handled by caller though)
                    elseif not Result.is_empty then
                        done := True
                    else
                         -- Delimiter at start? return it as token? 
                         -- Integer parsing: stop at delimiter
                         done := True
                    end
				else
					Result.append_character (c)
				end
                if not done then
				    i := i + 1
                end
			end
		end

	is_whitespace (c: CHARACTER): BOOLEAN
		do
			Result := c = ' ' or c = '%T' or c = '%R' or c = '%N'
		end

	is_delimiter (c: CHARACTER): BOOLEAN
		do
			Result := c = '(' or c = ')' or c = '<' or c = '>' or c = '[' or c = ']' or c = '{' or c = '}' or c = '/' or c = '%%'
		end

end

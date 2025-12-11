note
	description: "Represents a single page in a PDF document."

class
	PDF_PAGE

create
	make

feature -- Initialization

	make
			-- Initialize a new page with default size (A4).
		do
			create content.make_empty
			create images.make
			set_size_a4
		ensure
			content_is_empty: content.is_empty
			no_images: images.is_empty
		end


feature -- Access

	content: STRING_8
			-- The raw PDF stream content for this page.

	width: INTEGER
			-- Width in points.

	height: INTEGER
			-- Height in points.

	images: LINKED_LIST [PDF_IMAGE]
			-- Images to be embedded on this page.

feature -- Element Change

	set_size (w, h: INTEGER)
			-- Set custom page size.
		require
			positive_width: w > 0
			positive_height: h > 0
		do
			width := w
			height := h
		ensure
			width_set: width = w
			height_set: height = h
		end

	set_size_a4
			-- Set size to A4 (595 x 842 points).
		do
			set_size (595, 842)
		end

	add_text (text: READABLE_STRING_GENERAL; x, y: INTEGER)
			-- Add text at coordinates (x, y).
			-- Supports Unicode text.
		require
			text_attached: attached text
		local
			pdf_text: STRING_8
		do
			-- Convert text to PDF format (handles Unicode)
			pdf_text := escape_pdf_text_string (text)
			-- Basic text object: BT /F1 12 Tf x y Td <text> Tj ET
			content.append ("BT /F1 12 Tf " + x.out + " " + y.out + " Td " + pdf_text + " Tj ET%N")
		end

	set_footer (footer_text: READABLE_STRING_GENERAL)
			-- Set footer text to be rendered at bottom of page.
			-- Supports Unicode text.
		require
			footer_attached: attached footer_text
		do
			footer := footer_text
			add_footer_to_content
		ensure
			footer_set: footer = footer_text
		end

	add_image (img: PDF_IMAGE; x, y, display_width, display_height: INTEGER; image_name: READABLE_STRING_GENERAL)
			-- Add image to page at position (x, y) with specified display dimensions.
			-- `image_name` is the XObject name (e.g., "Im1"). Must be ASCII-only.
		require
			image_valid: attached img and then img.is_valid
			name_valid: attached image_name and then not image_name.is_empty
			positive_dimensions: display_width > 0 and display_height > 0
		local
			name_s8: STRING_8
		do
			images.extend (img)
			-- Convert image_name to STRING_8
			name_s8 := image_name.to_string_8
			-- Add image XObject reference to content stream
			-- q = save graphics state, cm = concat matrix, Do = paint XObject, Q = restore
			content.append ("q " + display_width.out + " 0 0 " + display_height.out + " " + 
				x.out + " " + y.out + " cm /" + name_s8 + " Do Q%N")
		ensure
			image_added: images.count = old images.count + 1
		end

feature {NONE} -- Implementation

	footer: detachable READABLE_STRING_GENERAL
			-- Optional footer text.

	add_footer_to_content
			-- Add footer to content stream at bottom of page.
		require
			has_footer: attached footer
		local
			footer_y: INTEGER
			pdf_text: STRING_8
		do
			-- Position footer 30 points from bottom, centered-ish at x=50
			footer_y := 30
			if attached footer as f then
				pdf_text := escape_pdf_text_string (f)
				content.append ("BT /F1 8 Tf 50 " + footer_y.out + " Td " + pdf_text + " Tj ET%N")
			end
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

invariant
	positive_dimensions: width > 0 and height > 0
	content_attached: attached content

end

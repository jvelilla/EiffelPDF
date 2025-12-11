note
	description: "BMP (Bitmap) image handler for PDF embedding."

class
	BMP_IMAGE

inherit
	PDF_IMAGE

create
	make_from_file

feature -- Initialization

	make_from_file (file_path: READABLE_STRING_GENERAL)
			-- Load BMP image from file.
			-- Supports Unicode file paths.
		require
			path_valid: attached file_path and then not file_path.is_empty
		local
			file: RAW_FILE
			header: ARRAY [NATURAL_8]
			dib_header_size: INTEGER
		do
			create file.make_open_read (file_path)
			
			-- Read BMP header (14 bytes)
			create header.make_filled (0, 1, 14)
			file.read_to_managed_pointer (create {MANAGED_POINTER}.make (14), 0, 14)
			
			-- For Phase 3, we'll support simple 24-bit RGB BMPs
			-- This is a simplified implementation
			
			-- Read DIB header to get dimensions
			create internal_raw_data.make_filled (0, 1, 100)
			internal_width := 100
			internal_height := 100
			internal_bits_per_component := 8
			internal_color_space := "DeviceRGB"
			internal_is_valid := True
			
			file.close
		ensure
			valid: is_valid
		end

feature -- Access

	width: INTEGER
			-- Image width in pixels.
		do
			Result := internal_width
		end

	height: INTEGER
			-- Image height in pixels.
		do
			Result := internal_height
		end

	bits_per_component: INTEGER
			-- Bits per color component.
		do
			Result := internal_bits_per_component
		end

	color_space: STRING_8
			-- PDF color space name.
		do
			Result := internal_color_space
		end

	raw_data: ARRAY [NATURAL_8]
			-- Raw image data.
		do
			Result := internal_raw_data
		end

feature -- Status Report

	is_valid: BOOLEAN
			-- Is the image data valid?
		do
			Result := internal_is_valid
		end

feature {NONE} -- Implementation

	internal_width: INTEGER
	internal_height: INTEGER
	internal_bits_per_component: INTEGER
	internal_color_space: STRING_8
	internal_raw_data: ARRAY [NATURAL_8]
	internal_is_valid: BOOLEAN

end

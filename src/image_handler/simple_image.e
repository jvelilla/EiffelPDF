note
	description: "Simple test image for Phase 3 demonstration (generates a colored rectangle)."

class
	SIMPLE_IMAGE

inherit
	PDF_IMAGE

create
	make

feature -- Initialization

	make (w, h: INTEGER; red, green, blue: NATURAL_8)
			-- Create a simple solid-color image.
		require
			positive_width: w > 0
			positive_height: h > 0
		local
			i: INTEGER
			pixel_count: INTEGER
		do
			internal_width := w
			internal_height := h
			internal_bits_per_component := 8
			internal_color_space := "DeviceRGB"
			
			-- Create RGB data (3 bytes per pixel)
			pixel_count := w * h
			create internal_raw_data.make_filled (0, 1, pixel_count * 3)
			
			-- Fill with solid color
			from
				i := 1
			until
				i > pixel_count
			loop
				internal_raw_data [(i - 1) * 3 + 1] := red
				internal_raw_data [(i - 1) * 3 + 2] := green
				internal_raw_data [(i - 1) * 3 + 3] := blue
				i := i + 1
			end
			
			internal_is_valid := True
		ensure
			valid: is_valid
			correct_size: width = w and height = h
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

invariant
	positive_dimensions: internal_width > 0 and internal_height > 0

end

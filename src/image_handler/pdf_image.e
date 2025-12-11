note
	description: "Abstract representation of an image to be embedded in a PDF."

deferred class
	PDF_IMAGE

feature -- Access

	width: INTEGER
			-- Image width in pixels.
		deferred
		ensure
			positive: Result > 0
		end

	height: INTEGER
			-- Image height in pixels.
		deferred
		ensure
			positive: Result > 0
		end

	bits_per_component: INTEGER
			-- Bits per color component (typically 8).
		deferred
		ensure
			valid: Result > 0
		end

	color_space: STRING_8
			-- PDF color space name (e.g., "DeviceRGB", "DeviceGray").
		deferred
		ensure
			not_empty: attached Result and then not Result.is_empty
		end

	raw_data: ARRAY [NATURAL_8]
			-- Raw image data (uncompressed).
		deferred
		ensure
			has_data: attached Result and then Result.count > 0
		end

feature -- Status Report

	is_valid: BOOLEAN
			-- Is the image data valid?
		deferred
		end

invariant
	valid_image: is_valid

end

note
	description: "Represents PDF permissions flags for Standard Security Handler (Revision 2/3)."
	author: "EiffelPDF Team"
	date: "$Date$"
	revision: "$Revision$"

class
	PDF_PERMISSIONS

create
	make,
	make_none,
	make_all,
	make_from_value

feature {NONE} -- Initialization

	make
			-- Create with default permissions (all allowed).
		do
			make_all
		end

	make_from_value (a_value: INTEGER_32)
			-- Create permissions from P-value.
		do
			-- Reset all first
			make_none
			
			-- Bit 3: Print (4)
			if (a_value.bit_and (4)) /= 0 then can_print := True end
			
			-- Bit 4: Modify (8)
			if (a_value.bit_and (8)) /= 0 then can_modify := True end
			
			-- Bit 5: Copy (16)
			if (a_value.bit_and (16)) /= 0 then can_copy := True end
			
			-- Bit 6: Annotate (32)
			if (a_value.bit_and (32)) /= 0 then can_annotate := True end
			
			-- Bit 9: Fill forms (256)
			if (a_value.bit_and (256)) /= 0 then can_fill_forms := True end
			
			-- Bit 10: Extract Access (512)
			if (a_value.bit_and (512)) /= 0 then can_extract_accessibility := True end
			
			-- Bit 11: Assemble (1024)
			if (a_value.bit_and (1024)) /= 0 then can_assemble := True end
			
			-- Bit 12: Print High Quality (2048)
			if (a_value.bit_and (2048)) /= 0 then can_print_high_quality := True end
		end

	make_none
			-- Create with no permissions (restricted).
		do
			can_print := False
			can_modify := False
			can_copy := False
			can_annotate := False
			can_fill_forms := False
			can_extract_accessibility := False
			can_assemble := False
			can_print_high_quality := False
		end

	make_all
			-- Create with all permissions allowed.
		do
			can_print := True
			can_modify := True
			can_copy := True
			can_annotate := True
			can_fill_forms := True
			can_extract_accessibility := True
			can_assemble := True
			can_print_high_quality := True
		end

feature -- Access

	can_print: BOOLEAN
			-- (Bit 3) Print the document.

	can_modify: BOOLEAN
			-- (Bit 4) Modify the contents of the document.

	can_copy: BOOLEAN
			-- (Bit 5) Copy or otherwise extract text and graphics.

	can_annotate: BOOLEAN
			-- (Bit 6) Add or modify text annotations, fill in interactive form fields,
			-- and, if Bit 4 is clear, create or modify interactive form fields (including signature fields).

	can_fill_forms: BOOLEAN
			-- (Bit 9) Fill in existing interactive form fields (including signature fields),
			-- even if Bit 6 is clear.

	can_extract_accessibility: BOOLEAN
			-- (Bit 10) Extract text and graphics (in support of accessibility).

	can_assemble: BOOLEAN
			-- (Bit 11) Assemble the document (insert, rotate, or delete pages and create bookmarks
			-- or thumbnail images), even if Bit 4 is clear.

	can_print_high_quality: BOOLEAN
			-- (Bit 12) Print the document to a representation from which a faithful digital copy
			-- of the PDF content could be generated. When this bit is clear (and bit 3 is set),
			-- printing is limited to a low-level representation of the appearance, possibly of degraded quality.

	p_value: INTEGER_32
			-- Compute P-value for encryption dictionary.
		local
			l_result: INTEGER_32
		do
			-- Start with -64 (0xFFFFFFC0).
			-- This sets all reserved bits (7, 8, 13-32) to 1, and bits 1-6 to 0.
			l_result := -64 

			if can_print then
				l_result := l_result.bit_or (4) -- Bit 3
			end
			if can_modify then
				l_result := l_result.bit_or (8) -- Bit 4
			end
			if can_copy then
				l_result := l_result.bit_or (16) -- Bit 5
			end
			if can_annotate then
				l_result := l_result.bit_or (32) -- Bit 6
			end
			if can_fill_forms then
				l_result := l_result.bit_or (256) -- Bit 9
			end
			if can_extract_accessibility then
				l_result := l_result.bit_or (512) -- Bit 10
			end
			if can_assemble then
				l_result := l_result.bit_or (1024) -- Bit 11
			end
			if can_print_high_quality then
				l_result := l_result.bit_or (2048) -- Bit 12
			end
			
			Result := l_result
		end

feature -- Element Change

	allow_printing
		do can_print := True end
	
	forbid_printing
		do can_print := False end

	allow_modification
		do can_modify := True end
		
	forbid_modification
		do can_modify := False end

	allow_copying
		do can_copy := True end
		
	forbid_copying
		do can_copy := False end

	allow_annotations
		do can_annotate := True end
		
	forbid_annotations
		do can_annotate := False end

	allow_form_filling
		do can_fill_forms := True end
		
	forbid_form_filling
		do can_fill_forms := False end

	allow_accessibility
		do can_extract_accessibility := True end
		
	forbid_accessibility
		do can_extract_accessibility := False end

	allow_assembly
		do can_assemble := True end
		
	forbid_assembly
		do can_assemble := False end

	allow_high_quality_printing
		do can_print_high_quality := True end
		
	forbid_high_quality_printing
		do can_print_high_quality := False end

end

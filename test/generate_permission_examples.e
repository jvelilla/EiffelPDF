note
	description: "Generate example PDFs demonstrating all permission combinations."
	testing: "type/manual"

class
	GENERATE_PERMISSION_EXAMPLES

create
	make

feature -- Initialization

	make
			-- Generate all permission example PDFs.
		do
			print ("%N=== Generating Permission Example PDFs ===%N%N")
			
			-- Example 1: No restrictions (all allowed)
			generate_all_allowed
			
			-- Example 2: No printing
			generate_no_printing
			
			-- Example 3: No modification
			generate_no_modification
			
			-- Example 4: No copying
			generate_no_copying
			
			-- Example 5: No printing or modification
			generate_no_print_no_modify
			
			-- Example 6: Read-only (no print, no modify, no copy)
			generate_read_only
			
			-- Example 7: No annotations
			generate_no_annotations
			
			-- Example 8: No form filling
			generate_no_form_filling
			
			-- Example 9: No assembly
			generate_no_assembly
			
			-- Example 10: Low quality printing only
			generate_low_quality_print_only
			
			print ("%N=== All Examples Generated Successfully ===%N")
			print ("%NGenerated Files:%N")
			print ("  1. example_all_allowed.pdf - No restrictions%N")
			print ("  2. example_no_printing.pdf - Printing FORBIDDEN%N")
			print ("  3. example_no_modification.pdf - Modification FORBIDDEN%N")
			print ("  4. example_no_copying.pdf - Copying/Extracting FORBIDDEN%N")
			print ("  5. example_no_print_no_modify.pdf - Printing & Modification FORBIDDEN%N")
			print ("  6. example_read_only.pdf - Print, Modify, Copy ALL FORBIDDEN%N")
			print ("  7. example_no_annotations.pdf - Annotations FORBIDDEN%N")
			print ("  8. example_no_form_filling.pdf - Form Filling FORBIDDEN%N")
			print ("  9. example_no_assembly.pdf - Page Assembly FORBIDDEN%N")
			print (" 10. example_low_quality_print.pdf - High Quality Printing FORBIDDEN%N")
			print ("%NAll PDFs open WITHOUT password prompt but have restrictions enforced.%N")
		end

feature {NONE} -- Implementation

	generate_all_allowed
			-- Generate PDF with all permissions allowed.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
		do
			print ("Generating: example_all_allowed.pdf... ")
			
			create doc.make
			create page.make
			page.add_text ("ALL PERMISSIONS ALLOWED", 100, 750)
			page.add_text ("You can:", 100, 700)
			page.add_text ("  - Print this document", 120, 670)
			page.add_text ("  - Modify content", 120, 640)
			page.add_text ("  - Copy text and graphics", 120, 610)
			page.add_text ("  - Add annotations", 120, 580)
			page.add_text ("  - Fill forms", 120, 550)
			page.add_text ("  - Assemble pages", 120, 520)
			doc.add_page (page)
			
			create perms.make_all
			doc.set_access_permissions (perms)
			doc.encrypt_with ("", "owner")
			doc.write_to ("example_all_allowed.pdf")
			
			print ("OK%N")
		end

	generate_no_printing
			-- Generate PDF with printing forbidden.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
		do
			print ("Generating: example_no_printing.pdf... ")
			
			create doc.make
			create page.make
			page.add_text ("PRINTING FORBIDDEN", 100, 750)
			page.add_text ("This document cannot be printed.", 100, 700)
			page.add_text ("Try File > Print - it should be disabled or blocked.", 100, 670)
			page.add_text ("All other permissions are allowed.", 100, 640)
			doc.add_page (page)
			
			create perms.make_all
			perms.forbid_printing
			doc.set_access_permissions (perms)
			doc.encrypt_with ("", "owner")
			doc.write_to ("example_no_printing.pdf")
			
			print ("OK%N")
		end

	generate_no_modification
			-- Generate PDF with modification forbidden.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
		do
			print ("Generating: example_no_modification.pdf... ")
			
			create doc.make
			create page.make
			page.add_text ("MODIFICATION FORBIDDEN", 100, 750)
			page.add_text ("This document cannot be modified.", 100, 700)
			page.add_text ("You cannot:", 100, 670)
			page.add_text ("  - Edit text or content", 120, 640)
			page.add_text ("  - Insert or delete pages", 120, 610)
			page.add_text ("  - Modify document structure", 120, 580)
			page.add_text ("You CAN still print and copy text.", 100, 540)
			doc.add_page (page)
			
			create perms.make_all
			perms.forbid_modification
			doc.set_access_permissions (perms)
			doc.encrypt_with ("", "owner")
			doc.write_to ("example_no_modification.pdf")
			
			print ("OK%N")
		end

	generate_no_copying
			-- Generate PDF with copying/extracting forbidden.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
		do
			print ("Generating: example_no_copying.pdf... ")
			
			create doc.make
			create page.make
			page.add_text ("COPYING FORBIDDEN", 100, 750)
			page.add_text ("This document's content cannot be copied.", 100, 700)
			page.add_text ("Try selecting and copying this text - it should be blocked.", 100, 670)
			page.add_text ("Text extraction and content copying are disabled.", 100, 640)
			page.add_text ("You CAN still print and view the document.", 100, 610)
			doc.add_page (page)
			
			create perms.make_all
			perms.forbid_copying
			doc.set_access_permissions (perms)
			doc.encrypt_with ("", "owner")
			doc.write_to ("example_no_copying.pdf")
			
			print ("OK%N")
		end

	generate_no_print_no_modify
			-- Generate PDF with printing and modification forbidden.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
		do
			print ("Generating: example_no_print_no_modify.pdf... ")
			
			create doc.make
			create page.make
			page.add_text ("PRINTING & MODIFICATION FORBIDDEN", 100, 750)
			page.add_text ("This document is view-only with copy allowed.", 100, 700)
			page.add_text ("Forbidden:", 100, 670)
			page.add_text ("  - Printing", 120, 640)
			page.add_text ("  - Modifying content", 120, 610)
			page.add_text ("Allowed:", 100, 570)
			page.add_text ("  - Viewing", 120, 540)
			page.add_text ("  - Copying text", 120, 510)
			doc.add_page (page)
			
			create perms.make_all
			perms.forbid_printing
			perms.forbid_modification
			doc.set_access_permissions (perms)
			doc.encrypt_with ("", "owner")
			doc.write_to ("example_no_print_no_modify.pdf")
			
			print ("OK%N")
		end

	generate_read_only
			-- Generate PDF with all major actions forbidden (true read-only).
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
		do
			print ("Generating: example_read_only.pdf... ")
			
			create doc.make
			create page.make
			page.add_text ("READ-ONLY DOCUMENT", 100, 750)
			page.add_text ("This document is completely locked.", 100, 700)
			page.add_text ("ALL actions are forbidden:", 100, 670)
			page.add_text ("  - NO Printing", 120, 640)
			page.add_text ("  - NO Modification", 120, 610)
			page.add_text ("  - NO Copying", 120, 580)
			page.add_text ("You can only VIEW this document.", 100, 540)
			page.add_text ("This is the most restrictive setting.", 100, 510)
			doc.add_page (page)
			
			create perms.make_all
			perms.forbid_printing
			perms.forbid_modification
			perms.forbid_copying
			doc.set_access_permissions (perms)
			doc.encrypt_with ("", "owner")
			doc.write_to ("example_read_only.pdf")
			
			print ("OK%N")
		end

	generate_no_annotations
			-- Generate PDF with annotations forbidden.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
		do
			print ("Generating: example_no_annotations.pdf... ")
			
			create doc.make
			create page.make
			page.add_text ("ANNOTATIONS FORBIDDEN", 100, 750)
			page.add_text ("This document does not allow annotations.", 100, 700)
			page.add_text ("You cannot:", 100, 670)
			page.add_text ("  - Add comments or notes", 120, 640)
			page.add_text ("  - Highlight text", 120, 610)
			page.add_text ("  - Add sticky notes", 120, 580)
			page.add_text ("All other actions (print, copy, etc.) are allowed.", 100, 540)
			doc.add_page (page)
			
			create perms.make_all
			perms.forbid_annotations
			doc.set_access_permissions (perms)
			doc.encrypt_with ("", "owner")
			doc.write_to ("example_no_annotations.pdf")
			
			print ("OK%N")
		end

	generate_no_form_filling
			-- Generate PDF with form filling forbidden.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
		do
			print ("Generating: example_no_form_filling.pdf... ")
			
			create doc.make
			create page.make
			page.add_text ("FORM FILLING FORBIDDEN", 100, 750)
			page.add_text ("This document does not allow form filling.", 100, 700)
			page.add_text ("If this were a form, you could not:", 100, 670)
			page.add_text ("  - Fill in text fields", 120, 640)
			page.add_text ("  - Check boxes", 120, 610)
			page.add_text ("  - Sign signature fields", 120, 580)
			page.add_text ("All other actions are allowed.", 100, 540)
			doc.add_page (page)
			
			create perms.make_all
			perms.forbid_form_filling
			doc.set_access_permissions (perms)
			doc.encrypt_with ("", "owner")
			doc.write_to ("example_no_form_filling.pdf")
			
			print ("OK%N")
		end

	generate_no_assembly
			-- Generate PDF with page assembly forbidden.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
		do
			print ("Generating: example_no_assembly.pdf... ")
			
			create doc.make
			create page.make
			page.add_text ("PAGE ASSEMBLY FORBIDDEN", 100, 750)
			page.add_text ("This document does not allow page assembly.", 100, 700)
			page.add_text ("You cannot:", 100, 670)
			page.add_text ("  - Insert new pages", 120, 640)
			page.add_text ("  - Delete pages", 120, 610)
			page.add_text ("  - Rotate pages", 120, 580)
			page.add_text ("  - Reorder pages", 120, 550)
			page.add_text ("All other actions are allowed.", 100, 510)
			doc.add_page (page)
			
			create perms.make_all
			perms.forbid_assembly
			doc.set_access_permissions (perms)
			doc.encrypt_with ("", "owner")
			doc.write_to ("example_no_assembly.pdf")
			
			print ("OK%N")
		end

	generate_low_quality_print_only
			-- Generate PDF allowing only low-quality printing.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
		do
			print ("Generating: example_low_quality_print.pdf... ")
			
			create doc.make
			create page.make
			page.add_text ("LOW QUALITY PRINTING ONLY", 100, 750)
			page.add_text ("This document allows printing, but only at low quality.", 100, 700)
			page.add_text ("High-resolution/faithful printing is forbidden.", 100, 670)
			page.add_text ("You can print, but the output may be:", 100, 640)
			page.add_text ("  - Lower resolution", 120, 610)
			page.add_text ("  - Degraded quality", 120, 580)
			page.add_text ("  - Watermarked (viewer-dependent)", 120, 550)
			page.add_text ("All other actions are allowed.", 100, 510)
			doc.add_page (page)
			
			create perms.make_all
			perms.forbid_high_quality_printing
			doc.set_access_permissions (perms)
			doc.encrypt_with ("", "owner")
			doc.write_to ("example_low_quality_print.pdf")
			
			print ("OK%N")
		end

end

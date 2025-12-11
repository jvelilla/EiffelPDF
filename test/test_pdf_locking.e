note
	description: "Tests for PDF Locking Facilities (Phase 5.5)."
	testing: "type/manual"

class
	TEST_PDF_LOCKING

inherit
	EQA_TEST_SET

feature -- Test routines

	test_lock_with_encryption
			-- Test locking capabilities combined with encryption.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
			reader: PDF_READER
			l_perms: PDF_PERMISSIONS
		do
			create doc.make
			create page.make
			page.add_text ("Locked content", 100, 700)
			doc.add_page (page)
			
			-- Create permissions: Forbid printing
			create perms.make
			perms.forbid_printing
			doc.set_access_permissions (perms)
			
			-- Encrypt
			doc.encrypt_with ("user", "owner")
			
			-- Write
			doc.write_to ("test_locked.pdf")
			
			-- Verify
			create reader.make
			reader.read_from_file ("test_locked.pdf")
			
			assert ("is_encrypted", reader.is_encrypted)
			assert ("permissions_detected", attached reader.permissions)
			
			if attached reader.permissions as rp then
				assert ("printing_forbidden", not rp.can_print)
				assert ("modifying allowed (default)", rp.can_modify) -- We didn't forbid modify
			end
		end

	test_lock_owner_password_only
			-- Test permissions with owner password only (no user password).
			-- This should open WITHOUT password prompt but still enforce restrictions.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
			reader: PDF_READER
		do
			create doc.make
			create page.make
			page.add_text ("Restricted: No printing allowed", 100, 700)
			doc.add_page (page)
			
			-- Create permissions: Forbid printing and modification
			create perms.make
			perms.forbid_printing
			perms.forbid_modification
			doc.set_access_permissions (perms)
			
			-- Encrypt with EMPTY user password (opens without prompt)
			-- but with owner password (allows changing permissions)
			doc.encrypt_with ("", "ownerpass")
			
			-- Write
			doc.write_to ("test_no_user_password.pdf")
			
			-- Verify
			create reader.make
			reader.read_from_file ("test_no_user_password.pdf")
			
			assert ("is_encrypted", reader.is_encrypted)
			assert ("permissions_detected", attached reader.permissions)
			
			if attached reader.permissions as rp then
				assert ("printing_forbidden", not rp.can_print)
				assert ("modification_forbidden", not rp.can_modify)
				assert ("copying_allowed (default)", rp.can_copy)
			end
		end

	test_lock_without_encryption
			-- Test locking structure without encryption.
			-- NOTE: Most PDF viewers do NOT enforce permissions without encryption.
			-- This test verifies the structure is present, not enforcement.
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
			perms: PDF_PERMISSIONS
			f: RAW_FILE
			content: STRING_8
		do
			create doc.make
			create page.make
			page.add_text ("Locked but not encrypted", 100, 700)
			doc.add_page (page)
			
			create perms.make
			perms.forbid_printing
			doc.set_access_permissions (perms)
			
			-- No encryption call
			
			-- Write
			doc.write_to ("test_locked_plain.pdf")
			
			-- Verify structure manually since reader is basic
			create f.make_with_name ("test_locked_plain.pdf")
			f.open_read
			f.read_stream (f.count)
			content := f.last_string
			f.close
			
			assert ("has_perms_dict", content.has_substring ("/Perms"))
			assert ("not_encrypted", not content.has_substring ("/Encrypt"))
		end

end

note
	description: "Integration tests for PDF encryption."
	date: "2025-12-09"

class
	TEST_ENCRYPTION

create
	make

feature -- Initialization

	make
		local
			doc: PDF_DOCUMENT
			page: PDF_PAGE
		do
			print ("Running Encryption Integration Tests...%N")
			
			create doc.make
			
			-- Test 1: Basic Encryption Setup
			print ("1. Setting up encryption with user/owner passwords... ")
			doc.encrypt_with ("userpass", "ownerpass")
			check is_encrypted: doc.is_encrypted end
			print ("OK%N")
			
			-- Test 2: Permissions
			print ("2. Configuring permissions... ")
			doc.set_permissions (False, False, False, False) -- Restrict all
			print ("OK%N")
			
			-- Test 3: Generate Encrypted PDF
			print ("3. Generating 'encrypted_demo.pdf'... ")
			create page.make
			page.set_size_a4
			page.add_text ("This is an encrypted PDF document.", 100, 700)
			page.add_text ("User Password: userpass", 100, 680)
			page.add_text ("Owner Password: ownerpass", 100, 660)
			doc.add_page (page)
			
			doc.write_to ("encrypted_demo.pdf")
			print ("OK%N")
			
			print ("Encryption Tests Completed.%N")
			print ("Note: Please verify 'encrypted_demo.pdf' manually with Adobe Reader.%N")
		end

end

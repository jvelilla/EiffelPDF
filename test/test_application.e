note
	description: "Test application for PDF Library - Encryption Integration Test."

class
	TEST_APPLICATION

create
	make

feature -- Initialization

	make
		local
			test_enc: TEST_ENCRYPTION
			test_suite: TEST_PDF_SECURITY_HANDLER
			test_locking: TEST_PDF_LOCKING
			run_unit_tests: BOOLEAN
			generate_examples: BOOLEAN
			example_gen: GENERATE_PERMISSION_EXAMPLES
		do
			run_unit_tests := False  -- Set to True to run unit tests
			generate_examples := True  -- Set to True to generate permission examples
			
			if run_unit_tests then
				-- Comprehensive Security Unit Tests (for validation)
				print ("%N=== Running Comprehensive Security Tests (EQA_TEST_SET) ===%N")
				create test_suite
				
				print ("0. Testing Debug Vector... ")
				test_suite.test_debug_vector
				print ("OK%N")
				
				print ("1. Testing Padding String... ")
				test_suite.test_padding_string
				print ("OK%N")
				
				print ("2. Testing User Password Authentication (Algo 3.6)... ")
				test_suite.test_user_password_authentication
				print ("OK%N")
				
				print ("3. Testing Owner Password Authentication (Algo 3.7)... ")
				test_suite.test_owner_password_authentication
				print ("OK%N")
				
				print ("4. Testing Permissions Encoding... ")
				test_suite.test_permissions_check
				print ("OK%N")
				
				print ("5. Testing Locking Facilities (Phase 5.5)... ")
				create test_locking
				test_locking.test_lock_with_encryption
				test_locking.test_lock_owner_password_only
				test_locking.test_lock_without_encryption
				print ("OK%N")
				
				print ("=== Security Tests Completed Successfully ===%N")
			elseif generate_examples then
				-- Generate Permission Examples
				create example_gen.make
			else
				-- Integration Test: Generate encrypted PDF for Adobe Reader
				print ("%N=== PDF Encryption Integration Test ===%N")
				print ("Generating encrypted PDF for Adobe Reader verification...%N%N")
				
				create test_enc.make
				
				print ("%N=== Test Complete ===%N")
				print ("PDF File: encrypted_demo.pdf%N")
				print ("User Password: userpass%N")
				print ("Owner Password: ownerpass%N")
				print ("%NPlease test with Adobe Reader to verify encryption.%N")
			end
		end

end

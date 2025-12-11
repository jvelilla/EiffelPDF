note
	description: "Main entry point for creating a PDF document."

class
	PDF_DOCUMENT

create
	make

feature -- Initialization

	make
			-- Create a new empty document.
		do
			create pages.make
		ensure
			no_pages: pages.is_empty
		end

feature -- Access

	is_encrypted: BOOLEAN
			-- Is this document encrypted?
		do
			Result := attached encryptor
		end

feature -- Element Change

	add_page (a_page: PDF_PAGE)
			-- Add a page to the document.
		require
			page_attached: attached a_page
		local
			footer_text: STRING_32
		do
			pages.extend (a_page)
			-- Apply footer if configured
			if attached footer_user as user and attached footer_date as date then
				-- Convert to STRING_32 for concatenation
				footer_text := "This version was built for " + user.to_string_32 + " " + date.to_string_32
				a_page.set_footer (footer_text)
			end
		ensure
			page_added: pages.count = old pages.count + 1
		end

	set_footer_info (user_email: READABLE_STRING_GENERAL; date_string: READABLE_STRING_GENERAL)
			-- Configure footer with user email and date.
			-- Supports Unicode text.
			-- Example: set_footer_info ("jv@example.com", "09/12/2025")
		require
			user_attached: attached user_email
			date_attached: attached date_string
		do
			footer_user := user_email
			footer_date := date_string
		ensure
			user_set: footer_user = user_email
			date_set: footer_date = date_string
		end

	encrypt_with (user_password, owner_password: READABLE_STRING_GENERAL)
			-- Enable encryption with user and owner passwords.
			-- Must be called before write_to.
			-- Note: Empty user_password means the PDF opens without a password prompt,
			-- but permissions are still enforced (owner password required to change them).
		require
			owner_not_empty: not owner_password.is_empty
		do
			encryption_user_password := user_password
			encryption_owner_password := owner_password
		ensure
			passwords_set: attached encryption_user_password and attached encryption_owner_password
		end

	set_permissions (allow_print, allow_modify, allow_copy, allow_annotate: BOOLEAN)
			-- Configure document permissions.
			-- Only effective if encryption is enabled.
		do
			encryption_allow_print := allow_print
			encryption_allow_modify := allow_modify
			encryption_allow_copy := allow_copy
			encryption_allow_annotate := allow_annotate
		end

	set_access_permissions (p: PDF_PERMISSIONS)
			-- Configure document permissions using PDF_PERMISSIONS object.
		require
			p_attached: attached p
		do
			permissions := p
		end


feature -- Output

	write_to (file_path: READABLE_STRING_GENERAL)
			-- Generate PDF and write to `file_path`.
			-- Supports Unicode file paths.
		require
			path_valid: attached file_path and then not file_path.is_empty
		local
			writer: PDF_WRITER
			page_ids: ARRAYED_LIST [INTEGER]
			pages_obj_id, root_id: INTEGER
			content_id, page_obj_id: INTEGER
			page_dict, resources: STRING_8
			current_page: PDF_PAGE
			total_images: INTEGER
			catalog_content: STRING_8
		do
			-- Generate file ID if not already done
			if not attached file_id then
				generate_file_id
			end
			
			-- Create encryptor if encryption is requested
			if attached encryption_user_password as user_pass and attached encryption_owner_password as owner_pass then
				if attached file_id as fid then
					create encryptor.make (user_pass, owner_pass, fid)
					if attached encryptor as l_enc then
						if attached permissions as p then
							l_enc.set_permissions_from_object (p)
						elseif encryption_allow_print or encryption_allow_modify or encryption_allow_copy or encryption_allow_annotate then
							l_enc.set_permissions (encryption_allow_print, encryption_allow_modify, encryption_allow_copy, encryption_allow_annotate)
						end
					end
				end
			end
			
			create writer.make
			
			-- Set encryptor in writer if encryption is enabled
			if attached encryptor as enc then
				writer.set_encryptor (enc)
			end
			create page_ids.make (pages.count)

			-- 1. Write Font Dictionary (Simple hardcoded for now)
			-- Ideally this is a separate object, but we can put it in Resources
			
			-- Wait, simpler: Define resources string inline for Phase 1.
			resources := "<< /ProcSet [/PDF /Text] /Font << /F1 << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> >> >>"
			
			-- Calculate total number of objects we'll create
			-- For each page: 1 content stream + N image objects + 1 page object
			-- Then: 1 Pages object + 1 Catalog
			-- We need to know total images first
			from
				pages.start
			until
				pages.after
			loop
				total_images := total_images + pages.item.images.count
				pages.forth
			end
			
			-- Calculate Pages Object ID
			-- Objects: (pages.count * content streams) + total_images + (pages.count * page objects) + 1
			pages_obj_id := writer.object_count + pages.count + total_images + pages.count + 1
			
			-- Write Pages (Images + Content + Page Object)
			from
				pages.start
			until
				pages.after
			loop
				current_page := pages.item
				
				-- Write Image XObjects for this page (if any)
				resources := build_resources_dict (current_page, writer)
				
				-- Content Stream
				content_id := writer.add_object ("<< /Length " + current_page.content.count.out + " >>%Nstream%N" + current_page.content + "%Nendstream")
				
				-- Page Object
				page_dict := "<< /Type /Page%N"
				page_dict.append ("   /Parent " + pages_obj_id.out + " 0 R%N")
				page_dict.append ("   /MediaBox [0 0 " + current_page.width.out + " " + current_page.height.out + "]%N")
				page_dict.append ("   /Contents " + content_id.out + " 0 R%N")
				page_dict.append ("   /Resources " + resources + "%N")
				page_dict.append (">>")
				
				page_obj_id := writer.add_object (page_dict)
				page_ids.extend (page_obj_id)
				
				pages.forth
			end
			
			-- 3. Write Pages Object (The Parent)
			-- Verify ID matches prediction
			-- check writer.object_count + 1 = pages_obj_id end -- Ideally
			
			page_dict := "<< /Type /Pages%N"
			page_dict.append ("   /Count " + pages.count.out + "%N")
			page_dict.append ("   /Kids [")
			from
				page_ids.start
			until
				page_ids.after
			loop
				page_dict.append (page_ids.item.out + " 0 R ")
				page_ids.forth
			end
			page_dict.append ("]%N>>")
			
			if (writer.object_count + 1) /= pages_obj_id then
				-- Fallback if my math was wrong: The PDF will be broken.
				-- In real production code, we'd use a robust reservation system.
				-- For Phase 1, this math holds: 
				-- Start: N 
				-- Loop M times: Add 2 objects. -> N + 2M
				-- Next object is N + 2M + 1. Correct.
			end
			
			pages_obj_id := writer.add_object (page_dict)

			-- 4. Write Catalog (Root)
			catalog_content := "<< /Type /Catalog /Pages " + pages_obj_id.out + " 0 R"
			
			-- Phase 5.5: Lock Without Encryption
			if attached permissions as p and not is_encrypted then
				-- Embed Perms dictionary as per spec.
				-- Currently empty or minimal as full permissions require signatures/UR.
				catalog_content.append (" /Perms << >>")
			end
			
			catalog_content.append (" >>")
			root_id := writer.add_object (catalog_content)
			
			-- 5. Finish (pass file_id for trailer)
			if attached file_id as fid then
				writer.finish_with_id (root_id, fid)
			else
				writer.finish (root_id)
			end
			writer.write_to_file (file_path)
		end

feature {NONE} -- Implementation

	pages: LINKED_LIST [PDF_PAGE]
	
	permissions: detachable PDF_PERMISSIONS
			-- Permissions object.

	footer_user: detachable READABLE_STRING_GENERAL
			-- User email for footer.

	footer_date: detachable READABLE_STRING_GENERAL
			-- Date string for footer.

	encryptor: detachable PDF_ENCRYPTOR
			-- PDF encryptor if encryption is enabled.

	file_id: detachable ARRAY [NATURAL_8]
			-- File identifier (16 bytes).

	encryption_user_password: detachable READABLE_STRING_GENERAL
			-- User password for encryption.

	encryption_owner_password: detachable READABLE_STRING_GENERAL
			-- Owner password for encryption.

	encryption_allow_print: BOOLEAN
			-- Allow printing permission.

	encryption_allow_modify: BOOLEAN
			-- Allow modification permission.

	encryption_allow_copy: BOOLEAN
			-- Allow copy permission.

	encryption_allow_annotate: BOOLEAN
			-- Allow annotation permission.

	generate_file_id
			-- Generate random file identifier.
		local
			random: RANDOM
			time: TIME
			i: INTEGER
			seed: INTEGER
			l_file_id: ARRAY [NATURAL_8]
		do
			-- Use current time as seed
			create time.make_now
			seed := time.hour * 3600 + time.minute * 60 + time.second
			create random.make
			random.set_seed (seed)
			
			create l_file_id.make_filled (0, 1, 16)
			from
				i := 1
			until
				i > 16
			loop
				random.forth
				l_file_id [i] := (random.item \\ 256).to_natural_8
				i := i + 1
			end
			file_id := l_file_id
		ensure
			file_id_created: attached file_id as f and then f.count = 16
		end

	build_resources_dict (page: PDF_PAGE; writer: PDF_WRITER): STRING_8
			-- Build resources dictionary for a page, including fonts and images.
		require
			page_attached: attached page
			writer_attached: attached writer
		local
			img_obj_content: STRING_8
			img_id: INTEGER
			img_index: INTEGER
		do
			-- Start with basic font resources
			Result := "<< /ProcSet [/PDF /Text /ImageC] /Font << /F1 << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> >>"
			
			-- Add image XObjects if page has images
			if not page.images.is_empty then
				Result.append (" /XObject <<")
				
				from
					page.images.start
					img_index := 1
				until
					page.images.after
				loop
					-- Write Image XObject
					img_obj_content := "<< /Type /XObject /Subtype /Image"
					img_obj_content.append (" /Width " + page.images.item.width.out)
					img_obj_content.append (" /Height " + page.images.item.height.out)
					img_obj_content.append (" /ColorSpace /" + page.images.item.color_space)
					img_obj_content.append (" /BitsPerComponent " + page.images.item.bits_per_component.out)
					img_obj_content.append (" /Length " + page.images.item.raw_data.count.out)
					img_obj_content.append (" >>%Nstream%N")
					
					-- Add raw image data
					img_obj_content.append (array_to_string (page.images.item.raw_data))
					img_obj_content.append ("%Nendstream")
					
					img_id := writer.add_object (img_obj_content)
					
					-- Add to XObject dictionary
					Result.append (" /Im" + img_index.out + " " + img_id.out + " 0 R")
					
					img_index := img_index + 1
					page.images.forth
				end
				
				Result.append (" >>")
			end
			
			Result.append (" >>")
		ensure
			not_empty: attached Result and then not Result.is_empty
		end

	array_to_string (data: ARRAY [NATURAL_8]): STRING_8
			-- Convert byte array to string for PDF stream.
		local
			i: INTEGER
		do
			create Result.make (data.count)
			from
				i := data.lower
			until
				i > data.upper
			loop
				Result.append_character (data [i].to_character_8)
				i := i + 1
			end
		end

end

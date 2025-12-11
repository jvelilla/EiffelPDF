# EiffelPDF

A pure Eiffel library for generating and reading PDF documents, following the PDF 1.7 specification (ISO 32000-1).

## Overview

EiffelPDF is designed to provide comprehensive PDF functionality with a focus on:
- **Design by Contract**: Full preconditions, postconditions, and invariants
- **Security**: Standard Security Handler with RC4 encryption (inline C for performance)
- **Simplicity**: Clean, idiomatic Eiffel code following best practices

## Current Status

### Phase 1: Core PDF Skeleton ✅ COMPLETE

The basic PDF generation functionality is working:
- `PDF_DOCUMENT`: Main entry point for creating PDFs
- `PDF_PAGE`: Page representation with text support
- `PDF_WRITER`: Low-level PDF object serialization
- Basic text rendering with Helvetica font

### Phase 2: Footer Watermarks ✅ COMPLETE

Dynamic footer support across multi-page documents:
- `set_footer_info`: Configure user email and date
- Automatic footer application to all pages
- Format: "This version was built for {user} {date}"

### Phase 3: Basic Content Handling ✅ COMPLETE

Image embedding support:
- `PDF_IMAGE`: Deferred base class for images
- `SIMPLE_IMAGE`: Programmatic image generation (colored rectangles)
- `add_image`: Embed images with positioning and scaling
- XObject support in PDF structure

**Test**: Run `.\EIFGENs\test\W_code\pdf_lib.exe` to generate `phase3_demo.pdf` (2 pages with colored images)

## Building

### Requirements
- EiffelStudio 22.x or later
- Windows (currently tested on Windows)

### Compile
```bash
ec -config pdf_lib.ecf -target test -freeze -c_compile
```

### Run Tests
```bash
.\EIFGENs\test\W_code\pdf_lib.exe
```

## Roadmap

See [doc/Roadmap.md](doc/Roadmap.md) for the complete development plan.

### Upcoming Phases

- **Phase 2**: Footer watermarks with dynamic content (date/user)
- **Phase 3**: Image embedding (PNG/BMP)
- **Phase 4**: PDF encryption with Standard Security Handler (inline C)
- **Phase 5**: Integration, testing, and polish

## Usage Example

```eiffel
local
    doc: PDF_DOCUMENT
    page: PDF_PAGE
do
    create doc.make
    
    -- Phase 2: Configure footer (optional)
    doc.set_footer_info ("jv@example.com", "09/12/2025")
    
    create page.make
    page.set_size_a4
    page.add_text ("Hello World from Eiffel!", 100, 700)
    
    doc.add_page (page)
    doc.write_to ("output.pdf")
end
```

## Architecture

```
EiffelPDF/
├── src/
│   ├── pdf_core/       # Core classes (PDF_DOCUMENT, PDF_PAGE)
│   └── pdf_writer/     # Low-level serialization (PDF_WRITER)
├── test/               # Test applications
├── doc/                # Documentation
└── pdf_lib.ecf         # Eiffel Configuration File
```

## License

MIT License (to be added)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) (to be created)

import base64
import binascii
import io
from fastapi import HTTPException

MAX_FILE_BYTES = 5 * 1024 * 1024
MAX_EXTRACTED_CHARS = 24000

def extract_file_text(data_url: str | None, file_name: str | None) -> str | None:
    if not data_url:
        return None
    if not file_name:
        raise HTTPException(status_code=400, detail="A file name is required.")
    try:
        _, encoded = data_url.split(",", 1)
        raw = base64.b64decode(encoded, validate=True)
    except (ValueError, binascii.Error):
        raise HTTPException(status_code=400, detail="Invalid file data.")
    if len(raw) > MAX_FILE_BYTES:
        raise HTTPException(status_code=413, detail="File is larger than 5 MB.")
    name = file_name.lower()
    try:
        if name.endswith((".txt", ".md", ".csv", ".json", ".xml")):
            text = raw.decode("utf-8-sig")
        elif name.endswith(".pdf"):
            from pypdf import PdfReader
            reader = PdfReader(io.BytesIO(raw))
            text = "\n".join(page.extract_text() or "" for page in reader.pages[:40])
        elif name.endswith(".docx"):
            from docx import Document
            document = Document(io.BytesIO(raw))
            text = "\n".join(p.text for p in document.paragraphs)
        elif name.endswith(".xlsx"):
            from openpyxl import load_workbook
            workbook = load_workbook(io.BytesIO(raw), read_only=True, data_only=True)
            rows = []
            for sheet in workbook.worksheets[:8]:
                rows.append(f"Sheet: {sheet.title}")
                for row in sheet.iter_rows(max_row=200, values_only=True):
                    values = [str(v) for v in row if v is not None]
                    if values:
                        rows.append(" | ".join(values))
            text = "\n".join(rows)
        else:
            raise HTTPException(status_code=415, detail="Supported files: TXT, MD, CSV, JSON, XML, PDF, DOCX and XLSX.")
    except HTTPException:
        raise
    except Exception:
        raise HTTPException(status_code=422, detail="The file could not be read. It may be damaged, encrypted, or unsupported.")
    text = text.strip()
    if not text:
        raise HTTPException(status_code=422, detail="No readable text was found in this file.")
    return text[:MAX_EXTRACTED_CHARS]

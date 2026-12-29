from pathlib import Path
import re

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Inches, Pt, RGBColor
from docx.oxml import OxmlElement
from docx.oxml.ns import qn


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "docs" / "HUONG_DAN_SU_DUNG_VI.md"
OUTPUT = ROOT / "docs" / "HUONG_DAN_SU_DUNG_VI.docx"


def set_cell_shading(cell, fill):
    props = cell._tc.get_or_add_tcPr()
    shading = OxmlElement("w:shd")
    shading.set(qn("w:fill"), fill)
    props.append(shading)


def add_page_number(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = paragraph.add_run()
    field = OxmlElement("w:fldSimple")
    field.set(qn("w:instr"), "PAGE")
    run._r.append(field)


def clean_inline(text):
    text = re.sub(r"!\[([^]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"\[([^]]+)\]\(([^)]+)\)", r"\1", text)
    text = text.replace("**", "").replace("`", "")
    return text


def add_rich_paragraph(doc, text, style=None):
    paragraph = doc.add_paragraph(style=style)
    pattern = re.compile(r"(\*\*[^*]+\*\*|`[^`]+`)")
    pos = 0
    for match in pattern.finditer(text):
        if match.start() > pos:
            paragraph.add_run(text[pos:match.start()])
        token = match.group(0)
        if token.startswith("**"):
            paragraph.add_run(token[2:-2]).bold = True
        else:
            run = paragraph.add_run(token[1:-1])
            run.font.name = "Cascadia Code"
            run.font.size = Pt(9)
        pos = match.end()
    if pos < len(text):
        paragraph.add_run(text[pos:])
    return paragraph


def main():
    doc = Document()
    section = doc.sections[0]
    section.top_margin = Inches(0.65)
    section.bottom_margin = Inches(0.65)
    section.left_margin = Inches(0.75)
    section.right_margin = Inches(0.75)

    normal = doc.styles["Normal"]
    normal.font.name = "Segoe UI"
    normal.font.size = Pt(10.5)
    for name, size, color in (("Heading 1", 17, "1F3864"), ("Heading 2", 14, "2F5597"), ("Heading 3", 11.5, "2F5597")):
        style = doc.styles[name]
        style.font.name = "Segoe UI"
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = RGBColor.from_string(color)

    if "Code" not in [s.name for s in doc.styles]:
        code = doc.styles.add_style("Code", WD_STYLE_TYPE.PARAGRAPH)
        code.font.name = "Cascadia Code"
        code.font.size = Pt(8.5)
    else:
        code = doc.styles["Code"]

    footer = section.footer.paragraphs[0]
    footer.text = "AutoInstaller — Hướng dẫn sử dụng tiếng Việt  |  Trang "
    add_page_number(footer)

    title = doc.add_heading("Hướng dẫn sử dụng AutoInstaller", 0)
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    subtitle = doc.add_paragraph("Chuẩn bị USB Ventoy, cài Windows và tự động cài ứng dụng")
    subtitle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    subtitle.runs[0].italic = True
    doc.add_paragraph()

    intro = doc.add_paragraph()
    intro.add_run("Tài liệu này mô tả toàn bộ quy trình từ lúc chuẩn bị USB Ventoy đến lúc Windows, ứng dụng, cấu hình và driver được xử lý sau lần đăng nhập đầu tiên.")
    doc.add_paragraph("Phiên bản tài liệu: 13/12/2026", style="Subtitle")
    doc.add_page_break()

    # Short contents page for easy navigation in Word.
    doc.add_heading("Mục lục nhanh", 1)
    for item in [
        "1. Mô hình hoạt động", "2. Chuẩn bị trước khi mở chương trình", "3. Các nút chung",
        "4. Trang Unattend", "5. Trang Apps", "6. Trang Configure", "7. Trang Drivers",
        "8. Trang Ventoy", "9. Trang Extract", "10. Trang Settings và Help",
        "11. Boot và cài vào Disk 1", "12. Kiểm tra kết quả và xử lý lỗi",
    ]:
        doc.add_paragraph(item, style="List Bullet")
    doc.add_page_break()

    lines = SOURCE.read_text(encoding="utf-8").splitlines()
    in_code = False
    code_lines = []
    for line in lines:
        if line.startswith("# Hướng dẫn sử dụng"):
            continue
        if line.startswith("```"):
            if in_code:
                p = doc.add_paragraph(style="Code")
                p.paragraph_format.left_indent = Inches(0.25)
                p.add_run("\n".join(code_lines))
                code_lines = []
                in_code = False
            else:
                in_code = True
            continue
        if in_code:
            code_lines.append(line)
            continue
        if not line.strip():
            continue
        image = re.match(r"!\[([^]]*)\]\(([^)]+)\)", line)
        if image:
            path = ROOT / "docs" / image.group(2).replace("guide/", "guide/")
            if path.exists():
                p = doc.add_paragraph()
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                p.add_run().add_picture(str(path), width=Inches(6.2))
                caption = doc.add_paragraph(image.group(1))
                caption.alignment = WD_ALIGN_PARAGRAPH.CENTER
                caption.runs[0].italic = True
            continue
        heading = re.match(r"^(#{2,3})\s+(.+)$", line)
        if heading:
            doc.add_heading(clean_inline(heading.group(2)), len(heading.group(1)) - 1)
            continue
        if line.startswith("- "):
            add_rich_paragraph(doc, clean_inline(line[2:]), style="List Bullet")
            continue
        numbered = re.match(r"^\d+\.\s+(.+)$", line)
        if numbered:
            add_rich_paragraph(doc, clean_inline(numbered.group(1)), style="List Number")
            continue
        add_rich_paragraph(doc, clean_inline(line))

    doc.core_properties.title = "Hướng dẫn sử dụng AutoInstaller"
    doc.core_properties.subject = "Hướng dẫn chuẩn bị USB Ventoy và cài Windows tự động"
    doc.core_properties.author = "AutoInstaller"
    doc.save(OUTPUT)
    print(OUTPUT)


if __name__ == "__main__":
    main()

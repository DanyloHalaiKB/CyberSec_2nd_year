"""Обгортає рядки змісту (стилі TOC1/TOC2) у поле TOC, щоб Word міг оновити зміст (ПКМ -> Оновити поле)."""
import re, sys, zipfile, shutil, os

src = sys.argv[1]
tmp = src + ".tmp"
with zipfile.ZipFile(src) as zin:
    items = {n: zin.read(n) for n in zin.namelist() if not n.endswith("/")}
doc = items["word/document.xml"].decode("utf8")
paras = list(re.finditer(r"<w:p>(?:(?!</w:p>).)*?<w:pStyle w:val=\"TOC[12]\"/>.*?</w:p>", doc, flags=re.S))
assert paras, "TOC paragraphs not found"
first, last = paras[0], paras[-1]
begin = ('<w:r><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:instrText xml:space="preserve"> TOC \\o "1-2" \\h \\z \\u </w:instrText></w:r>'
         '<w:r><w:fldChar w:fldCharType="separate"/></w:r>')
end = '<w:r><w:fldChar w:fldCharType="end"/></w:r>'
fp = first.group(0)
fp2 = re.sub(r"(</w:pPr>)", r"\1" + begin.replace("\\", "\\\\"), fp, count=1)
lp = last.group(0)
lp2 = lp[: -len("</w:p>")] + end + "</w:p>"
new = doc[: first.start()] + fp2 + doc[first.end():last.start()] + lp2 + doc[last.end():]
if first is last:
    new = doc[: first.start()] + fp2[: -len("</w:p>")] + end + "</w:p>" + doc[first.end():]
items["word/document.xml"] = new.encode("utf8")
with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
    for n, b in items.items():
        zout.writestr(n, b)
shutil.move(tmp, src)
print("toc field wrapped:", len(paras), "entries")

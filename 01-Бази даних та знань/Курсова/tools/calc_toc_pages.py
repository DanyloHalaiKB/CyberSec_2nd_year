"""Знаходить номери сторінок заголовків у PDF (рендер LibreOffice) і записує toc_pages.json + stats.json."""
import json, re, subprocess, sys
pdf = sys.argv[1]
root = "/home/claude/kr/tools/"
items = json.load(open(root + "toc_entries.json", encoding="utf8"))
n = int(re.search(r"Pages:\s+(\d+)", subprocess.run(["pdfinfo", pdf], capture_output=True, text=True).stdout).group(1))
pages = []
for i in range(1, n + 1):
    t = subprocess.run(["pdftotext", "-f", str(i), "-l", str(i), "-layout", pdf, "-"], capture_output=True, text=True).stdout
    pages.append(t)
norm = lambda x: re.sub(r"\s+", "", x).lower()
res = []; ptr = 2
for e in items:
    if e.get("fixed"):
        res.append(e["fixed"]); continue
    key = norm(e["text"]); found = None
    for pg in range(ptr, n + 1):
        t = pages[pg - 1]
        if "......" in t:   # сторінки змісту пропускаємо
            continue
        if key in norm(t):
            found = pg; break
    if not found:
        print("NOT FOUND:", e["text"]); found = ptr
    res.append(found); ptr = found
json.dump(res, open(root + "toc_pages.json", "w"))
c = json.load(open(root + "counters.json"))
refs = len(re.findall(r'^\s{2}"', open(root + "build_docx.js", encoding="utf8").read().split("const refs = [")[1].split("];")[0], flags=re.M))
json.dump({"pages": str(n), "figs": str(c["fig"]), "tbls": str(c["tbl"]), "apps": "2", "refs": str(refs)}, open(root + "stats.json", "w"))
print("pages", n, "toc", res[:6], "...", "refs", refs)

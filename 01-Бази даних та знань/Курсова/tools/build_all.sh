#!/bin/bash
# Повна збірка записки: node -> поле TOC -> PDF (LibreOffice) -> номери сторінок -> повтор до збіжності
set -e
cd /home/claude/kr/tools
for i in 1 2 3 4; do
  cp toc_pages.json toc_prev.json 2>/dev/null || echo "[]" > toc_prev.json
  node build_docx.js
  python3 postprocess_docx.py ../out/KR_Galai_KB205_v7.docx
  (cd ../out && soffice --headless --convert-to pdf KR_Galai_KB205_v7.docx >/dev/null 2>&1)
  python3 calc_toc_pages.py ../out/KR_Galai_KB205_v7.pdf
  if cmp -s toc_pages.json toc_prev.json; then echo "converged after $i passes"; break; fi
done

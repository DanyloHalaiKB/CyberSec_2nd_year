@echo off
chcp 65001 >nul
cd /d "%~dp0"
set "MYSQL=C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe"
echo Lab2 v3: vvedit parol root koly poprosyt (2 razy).
"%MYSQL%" -u root -p --default-character-set=utf8mb4 -t -vvv < 00_run_all.sql > Lab2_v3_output.txt 2>&1
"%MYSQL%" -u root -p --force --default-character-set=utf8mb4 -t -vvv < 05_integrity_demo.sql > Lab2_v3_integrity_output.txt 2>&1
echo Gotovo: Lab2_v3_output.txt i Lab2_v3_integrity_output.txt
pause

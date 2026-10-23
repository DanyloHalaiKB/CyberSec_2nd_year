@echo off
chcp 65001 >nul
cd /d "%~dp0"
set "MYSQL=C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe"
echo Lab3: vvedit parol root koly poprosyt (2 razy).
"%MYSQL%" -u root -p --default-character-set=utf8mb4 -t -vvv < 00_run_all.sql > Lab3_output.txt 2>&1
"%MYSQL%" -u root -p --force --default-character-set=utf8mb4 -t -vvv < 05_trigger_demo.sql > Lab3_trigger_output.txt 2>&1
echo Gotovo: Lab3_output.txt i Lab3_trigger_output.txt
pause

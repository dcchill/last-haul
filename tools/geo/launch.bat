@echo off
cd /d "%~dp0"
if not exist ".venv\Scripts\pythonw.exe" (
  echo First run: installing dependencies...
  call setup.bat || (pause & exit /b 1)
)
start "" ".venv\Scripts\pythonw.exe" -m geoworld gui

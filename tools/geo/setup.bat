@echo off
setlocal
cd /d "%~dp0"
echo === Last Haul GeoWorld setup ===
set "PY="
for %%V in (3.13 3.12 3.11 3.10) do (
  if not defined PY (
    py -%%V -c "import tkinter" >nul 2>&1 && set "PY=py -%%V"
  )
)
if not defined PY (
  echo Could not find Python 3.10-3.13 with Tkinter. Install Python from python.org ^(tick "tcl/tk"^) and run again.
  exit /b 1
)
if not exist ".venv\Scripts\python.exe" (
  echo Creating virtual environment...
  %PY% -m venv .venv || exit /b 1
)
".venv\Scripts\python.exe" -m pip install --upgrade pip >nul
".venv\Scripts\python.exe" -m pip install -r requirements.txt || (echo Dependency install failed. & exit /b 1)
".venv\Scripts\python.exe" -c "import rasterio, pyproj, shapely, osmium, scipy, PIL, tkinter; print('All dependencies OK')" || exit /b 1
echo Setup finished. Start the app with launch.bat

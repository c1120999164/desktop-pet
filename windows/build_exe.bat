@echo off
setlocal
cd /d "%~dp0"

where py >nul 2>nul
if %errorlevel%==0 (
  set PY=py -3
) else (
  set PY=python
)

%PY% -m pip install -r requirements.txt
if errorlevel 1 exit /b 1

%PY% -m PyInstaller --noconfirm --clean --windowed --onefile --name "桌面小宠物" --paths . --collect-all PySide6 --collect-all shiboken6 --collect-all sounddevice --hidden-import pet --hidden-import pet.overlay --hidden-import pet.renderer --hidden-import pet.model --hidden-import pet.engine --hidden-import pet.melody run_pet.py
if errorlevel 1 exit /b 1

echo.
echo Built: %~dp0dist\桌面小宠物.exe
endlocal

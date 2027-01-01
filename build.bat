@echo off
rem Builds paw_army41.dll (32-bit). Needs the Visual Studio Build Tools; change the path if yours is another version.
call "C:\Program Files (x86)\Microsoft Visual Studio\2019\BuildTools\VC\Auxiliary\Build\vcvars32.bat" >nul || exit /b 1
cd /d "%~dp0"
if not exist built mkdir built
cl /nologo /W4 /O2 /MT /GS /LD /Fobuilt\ paw_army41.c /Febuilt\paw_army41.dll

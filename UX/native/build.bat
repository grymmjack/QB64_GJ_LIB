@echo off
rem build.bat - build the UX native library on Windows, with nothing but QB64-PE.
rem
rem   native\build.bat C:\path\to\qb64pe     the folder qb64pe.exe is in
rem   native\build.bat                       QB64PE=that folder, or qb64pe.exe on the PATH
rem   native\build.bat clean                 remove what it built
rem
rem The first run compiles about 200 C++ files (a few minutes); after that only what changed.
rem It writes ux_link.a (the library) and ux_link.bi (where the library is - UX.BI includes
rem it), so run it again after moving this folder. build.sh does the same from Git Bash.
setlocal
cd /d "%~dp0"

if /i "%~1"=="clean" (
    if exist build rmdir /s /q build
    if exist ux_link.a del ux_link.a
    if exist ux_link.bi del ux_link.bi
    echo build.bat: clean
    exit /b 0
)
if not "%~1"=="" set "QB64PE=%~1"
if "%QB64PE%"=="" for /f "delims=" %%q in ('where qb64pe.exe 2^>nul') do if not defined QB64PE set "QB64PE=%%~dpq"
if "%QB64PE%"=="" (
    echo build.bat: where is QB64-PE?  native\build.bat C:\path\to\qb64pe
    exit /b 2
)
if "%QB64PE:~-1%"=="\" set "QB64PE=%QB64PE:~0,-1%"
set "BIN=%QB64PE%\internal\c\c_compiler\bin"
if not exist "%BIN%\mingw32-make.exe" (
    echo build.bat: no compiler in %BIN%
    echo            start QB64-PE once so it unpacks its compiler, then try again
    exit /b 2
)
set "PATH=%BIN%;%PATH%"
if not exist build\Windows mkdir build\Windows
"%BIN%\mingw32-make.exe" -f windows.mk -j%NUMBER_OF_PROCESSORS% "CXX=%BIN%\g++.exe" "AR=%BIN%\ar.exe"
if errorlevel 1 (
    echo build.bat: FAILED
    exit /b 1
)

rem ux_link.bi: the library by absolute path, / for \ as QB64-PE wants it
set "HERE=%CD:\=/%"
for %%u in ("%CD%\..") do set "HOME_=%%~fu"
set "HOME_=%HOME_:\=/%"
(
    echo ' Written by native/build.bat - do not edit, not in git. Links the UX native library.
    echo DECLARE LIBRARY "%HERE%/ux_link"
    echo     FUNCTION uxr_link_anchor^& ^(^)
    echo END DECLARE
    echo CONST UX_HOME = "%HOME_%" ' the UX folder ^(tools find BROWSER-KIT/ from it^)
) > ux_link.bi
echo build.bat: done - %HERE%/ux_link.a

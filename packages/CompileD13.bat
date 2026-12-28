@echo off
rem Builds the Delphi 13 package, which leaves the DCU files in Bin\<Platform>\<Debug|Release>.
setlocal EnableExtensions DisableDelayedExpansion
rem Without this, cmd prefers a program in the current folder to the one of Delphi.
set "NoDefaultCurrentDirectoryInExePath=1"

set "PackageProject=%~dp0D13\Collections4D.dproj"
for %%I in ("%~dp0..\Bin") do set "BinFolder=%%~fI"

set "TargetPlatform="
set "TargetConfig="

:ReadArgument
if [%1]==[] goto :ArgumentsRead
if "%~1"=="/?" goto :ShowHelp

set "PlatformArgument="
for %%P in (Win32 Win64 Linux64 All) do if /i "%~1"=="%%P" set "PlatformArgument=%%P"
set "ConfigArgument="
for %%C in (Debug Release) do if /i "%~1"=="%%C" set "ConfigArgument=%%C"

if not defined PlatformArgument if not defined ConfigArgument goto :WrongArgument
if defined PlatformArgument if defined TargetPlatform goto :WrongArgument
if defined ConfigArgument if defined TargetConfig goto :WrongArgument
if defined PlatformArgument set "TargetPlatform=%PlatformArgument%"
if defined ConfigArgument set "TargetConfig=%ConfigArgument%"

shift
goto :ReadArgument

:ArgumentsRead
if not defined TargetPlatform set "TargetPlatform=Win64"
if not defined TargetConfig set "TargetConfig=Release"

set "BdsKey=Software\Embarcadero\BDS\37.0"
set "DelphiFolder="
call :ReadDelphiFolder "HKCU\%BdsKey%"
call :ReadDelphiFolder "HKLM\%BdsKey%"
call :ReadDelphiFolder "HKLM\%BdsKey%" /reg:32

if not defined DelphiFolder goto :DelphiNotFound
if not exist "%DelphiFolder%\bin\rsvars.bat" goto :DelphiNotFound
call "%DelphiFolder%\bin\rsvars.bat"

set "Platforms=%TargetPlatform%"
set "OutputFolder=%BinFolder%\%TargetPlatform%\%TargetConfig%"
if "%TargetPlatform%"=="All" set "Platforms=Win32 Win64 Linux64"
if "%TargetPlatform%"=="All" set "OutputFolder=%BinFolder%\<Platform>\%TargetConfig%"

for %%P in (%Platforms%) do call :BuildPackage %%P || goto :BuildFailed

echo Output folder: "%OutputFolder%"
exit /b 0

:ReadDelphiFolder
if defined DelphiFolder exit /b 0
for /f "tokens=2,*" %%A in ('reg query %1 /v RootDir %2 2^>nul') do set "DelphiFolder=%%B"
exit /b 0

:BuildPackage
echo === Build %1 %TargetConfig% ===
msbuild "%PackageProject%" /t:Build /p:Config=%TargetConfig% /p:Platform=%1 /v:minimal /nologo /nr:false
exit /b %errorlevel%

:DelphiNotFound
echo Delphi 13 ^(BDS 37.0^) was not found.
exit /b 2

:BuildFailed
echo The build failed.
exit /b 1

:WrongArgument
echo Unknown or surplus argument: %1
call :ShowUsage
exit /b 1

:ShowHelp
call :ShowUsage
exit /b 0

:ShowUsage
echo Usage: CompileD13.bat [Win32^|Win64^|Linux64^|All] [Debug^|Release]
echo Builds the DCU files with Delphi 13. Default: Win64 Release.
echo Output: Bin\^<Platform^>\^<Debug^|Release^>
exit /b 0

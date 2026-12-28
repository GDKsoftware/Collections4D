# Builds and runs the tests. Any hint, warning, failed test or memory leak gives a non-zero exit code.
param(
    [ValidateSet('Win32', 'Win64', 'Linux64', 'All')]
    [string]$Platform = 'All',

    [ValidateSet('Debug', 'Release')]
    [string]$Config = 'Debug',

    # Run only these fixtures, comma separated, as Unit.Class. A name that matches no test fails the run.
    [string[]]$Fixtures
)

$ErrorActionPreference = 'Stop'

$RsVars = 'C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat'
$WslDistro = 'Ubuntu'
$Wsl = Join-Path $env:SystemRoot 'System32\wsl.exe'
$TimeoutMinutes = 5
$TestsFolder = Join-Path $PSScriptRoot 'tests'
$ProjectName = 'Collections4D.Tests'

$FixtureNames = @($Fixtures | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

function Invoke-Build([string]$TargetPlatform) {
    Write-Host "=== Build $TargetPlatform $Config ==="
    $project = Join-Path $TestsFolder "$ProjectName.dproj"
    # Without the variable cmd prefers a program in the current folder to the one of Delphi
    $command = "set ""NoDefaultCurrentDirectoryInExePath=1"" && call ""$RsVars"" && msbuild ""$project"" /t:Build /p:Config=$Config /p:Platform=$TargetPlatform /v:minimal /nr:false 2>&1"
    $output = & cmd /c $command
    $buildExitCode = $LASTEXITCODE
    $output | ForEach-Object { Write-Host $_ }

    if ($buildExitCode -ne 0) {
        throw "Build failed for $TargetPlatform (exit code $buildExitCode)"
    }

    # Hints inside the sources that come with Delphi are not ours to fix
    $problems = $output | Where-Object { $_ -match '(warning|hint) [WH]\d{4}' -and $_ -notmatch [regex]::Escape('\Studio\37.0\source\') }
    if ($problems) {
        throw "Build for $TargetPlatform reported hints or warnings"
    }
}

function Get-WslPath([string]$WindowsPath) {
    $linuxPath = (& $Wsl -d $WslDistro --exec wslpath -a ($WindowsPath -replace '\\', '/') | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $linuxPath) {
        throw "Cannot convert $WindowsPath to a WSL path"
    }
    return $linuxPath
}

# Runs a program in this console and stops it when it is still running after the time limit
function Invoke-TimedProgram([string]$FileName, [string]$Arguments, [string]$LinuxPath) {
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = $FileName
    $startInfo.Arguments = $Arguments
    $startInfo.UseShellExecute = $false

    $process = [System.Diagnostics.Process]::Start($startInfo)
    if (-not $process.WaitForExit($TimeoutMinutes * 60 * 1000)) {
        & taskkill /PID $process.Id /T /F | Out-Null
        if ($LinuxPath) {
            # Ending wsl.exe does not end the program inside the distribution
            & $Wsl -d $WslDistro --exec pkill -f ([regex]::Escape($LinuxPath)) | Out-Null
        }
        throw "The test program ran longer than $TimeoutMinutes minutes and was stopped"
    }
    return $process.ExitCode
}

function Invoke-Tests([string]$TargetPlatform) {
    Write-Host "=== Test $TargetPlatform $Config ==="
    $outputFolder = Join-Path $TestsFolder "$TargetPlatform\$Config"
    $arguments = if ($FixtureNames) { "-r:$($FixtureNames -join ',')" } else { '' }

    if ($TargetPlatform -eq 'Linux64') {
        $linuxBinary = Get-WslPath (Join-Path $outputFolder $ProjectName)
        & $Wsl -d $WslDistro --exec chmod +x $linuxBinary
        $exitCode = Invoke-TimedProgram $Wsl "-d $WslDistro --exec ""$linuxBinary"" $arguments" $linuxBinary
    }
    else {
        $exitCode = Invoke-TimedProgram (Join-Path $outputFolder "$ProjectName.exe") $arguments $null
    }

    if ($exitCode -ne 0) {
        throw "Tests failed for $TargetPlatform (exit code $exitCode; 1 = failed tests, 2 = memory leak)"
    }
}

$platforms = if ($Platform -eq 'All') { 'Win32', 'Win64', 'Linux64' } else { @($Platform) }
foreach ($targetPlatform in $platforms) {
    Invoke-Build $targetPlatform
    Invoke-Tests $targetPlatform
}

Write-Host "=== Succeeded: $($platforms -join ', ') $Config ==="
exit 0

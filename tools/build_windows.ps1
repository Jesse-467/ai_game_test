#requires -Version 7.0
[CmdletBinding()]
param(
    [string] $GodotPath = $env:GODOT_BIN,
    [switch] $Archive
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'godot'
$release = Join-Path $root 'release'
$destination = Join-Path $release 'Windows'
$licenses = Join-Path $destination 'licenses'
$binary = Join-Path $destination '汉末游侠传.exe'
$logs = Join-Path $release 'logs'

if ([string]::IsNullOrEmpty($GodotPath)) { $GodotPath = 'D:\GoDot\godot_console.exe' }
if ((Split-Path -Leaf $GodotPath) -eq 'godot.exe') {
    $console = Join-Path (Split-Path -Parent $GodotPath) 'godot_console.exe'
    if (Test-Path -LiteralPath $console -PathType Leaf) { $GodotPath = $console }
}
$editor = (Resolve-Path -LiteralPath $GodotPath).Path
$version = (& $editor --version | Out-String).Trim()
if ($version -notmatch '^4\.8(\.|$)') { throw "此工程使用 Godot 4.8。检测到 $version" }
New-Item -ItemType Directory -Force -Path $destination,$licenses,$logs | Out-Null

function Invoke-GodotBuildStep {
    param([string] $Step, [string[]] $Arguments)
    $log = Join-Path $logs "$Step.log"
    $output = & $editor --headless --path $project --log-file $log @Arguments 2>&1
    $exitCode = $LASTEXITCODE
    $problems = $output | Select-String -Pattern 'SCRIPT ERROR|ERROR:|Parse Error|Failed to load|Failed to export'
    if ($exitCode -ne 0 -or $problems) {
        $output | Select-Object -Last 30 | Write-Host
        throw "Godot $Step 失败。详见 $log"
    }
    $output | Select-String -Pattern 'WARNING:' | ForEach-Object { Write-Warning $_.Line }
    Write-Host "$Step 完成。日志位于 $log"
}

Write-Host "Godot $version"
Invoke-GodotBuildStep -Step 'import' -Arguments @('--import','res://main.tscn')
Invoke-GodotBuildStep -Step 'export' -Arguments @('--export-release','Windows Desktop',$binary)
Copy-Item -Path (Join-Path $project 'licenses/*.txt') -Destination $licenses -Force
Copy-Item -Path (Join-Path $project 'art/fonts/*-OFL.txt') -Destination $licenses -Force
$deliveries = @($binary)
if ($Archive) {
    $zip = Join-Path $release '汉末游侠传-Windows-x64.zip'
    Compress-Archive -LiteralPath $binary,$licenses -DestinationPath $zip -CompressionLevel Optimal -Force
    $deliveries += $zip
}
$digests = Get-FileHash -LiteralPath $deliveries -Algorithm SHA256
$digests | ForEach-Object {
    "$($_.Hash.ToLowerInvariant())  $([IO.Path]::GetRelativePath($release, $_.Path).Replace('\','/'))"
} | Set-Content -LiteralPath (Join-Path $release 'SHA256SUMS.txt') -Encoding utf8
Get-Item -LiteralPath $deliveries | Select-Object FullName,Length,LastWriteTime

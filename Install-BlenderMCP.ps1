#requires -Version 5.1
<#
.SYNOPSIS
    Blender + ChatGPT Desktop MCP Installer
.DESCRIPTION
    Installs a local Blender MCP adapter for ChatGPT Desktop on Windows.
    Creates an isolated Python environment, installs MCP SDK v1, writes
    the adapter, safely updates ~/.codex/config.toml, validates TOML, and
    checks the local Blender TCP bridge.
.VERSION
    1.0.0
#>

[CmdletBinding()]
param(
    [string]$InstallDirectory = (Join-Path $env:USERPROFILE "blender-mcp-adapter"),
    [int]$BlenderPort = 9876,
    [switch]$SkipBridgeCheck
)

$ErrorActionPreference = "Stop"
$Venv = Join-Path $InstallDirectory ".venv"
$Python = Join-Path $Venv "Scripts\python.exe"
$Adapter = Join-Path $InstallDirectory "blender_mcp_adapter.py"
$Config = Join-Path $env:USERPROFILE ".codex\config.toml"

function Write-Step([string]$Message) { Write-Host "`n==> $Message" -ForegroundColor Cyan }
function Write-OK([string]$Message) { Write-Host "[OK] $Message" -ForegroundColor Green }
function Write-Warn([string]$Message) { Write-Host "[WARNING] $Message" -ForegroundColor Yellow }

Write-Host "============================================" -ForegroundColor Magenta
Write-Host " BLENDER + CHATGPT MCP INSTALLER v1.0.0" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "User:    $env:USERNAME"
Write-Host "Install: $InstallDirectory"
Write-Host "Config:  $Config"

# 1. Require Python 3.12 (also provides tomllib).
Write-Step "Checking Python 3.12"
if (-not (Get-Command py.exe -ErrorAction SilentlyContinue)) {
    throw "Python Launcher not found. Install Python 3.12 and rerun."
}
& py -3.12 --version
if ($LASTEXITCODE -ne 0) { throw "Python 3.12 is required." }
Write-OK "Python 3.12 detected"

# 2. Create isolated virtual environment.
Write-Step "Creating Python virtual environment"
New-Item -ItemType Directory -Path $InstallDirectory -Force | Out-Null
if (-not (Test-Path $Python)) {
    & py -3.12 -m venv $Venv
    if ($LASTEXITCODE -ne 0) { throw "Could not create virtual environment." }
}
Write-OK "Virtual environment ready"

# 3. Install compatible MCP SDK v1.
Write-Step "Installing MCP SDK"
& $Python -m pip install --upgrade pip
if ($LASTEXITCODE -ne 0) { throw "pip upgrade failed." }
& $Python -m pip install "mcp[cli]<2"
if ($LASTEXITCODE -ne 0) { throw "MCP SDK installation failed." }
Write-OK "MCP SDK installed"

# 4. Write adapter. The Blender bridge must be running on loopback.
Write-Step "Generating Blender MCP adapter"
$AdapterCode = @'
import json
import socket
from mcp.server.fastmcp import FastMCP

HOST = "127.0.0.1"
PORT = __BLENDER_PORT__
MAX_RESPONSE_BYTES = 30 * 1024 * 1024

mcp = FastMCP("Blender Desktop")


def blender_request(code: str) -> str:
    """Send one null-terminated JSON request to the local Blender bridge."""
    request = {"type": "execute", "code": code, "strict_json": False}
    payload = json.dumps(request).encode("utf-8") + b"\0"

    with socket.create_connection((HOST, PORT), timeout=30) as sock:
        sock.settimeout(30)
        sock.sendall(payload)
        response = bytearray()

        while b"\0" not in response:
            chunk = sock.recv(65536)
            if not chunk:
                raise ConnectionError("Blender closed the connection before responding.")
            response.extend(chunk)
            if len(response) > MAX_RESPONSE_BYTES:
                raise ValueError("Blender response exceeded 30 MB.")

    raw_response = bytes(response).split(b"\0", 1)[0]
    result = json.loads(raw_response.decode("utf-8"))
    return json.dumps(result, indent=2)


@mcp.tool()
def blender_get_scene_info() -> str:
    """Inspect the active Blender scene, objects, transforms, and dimensions."""
    code = '''
import bpy
scene = bpy.context.scene
result = {
    "scene": scene.name,
    "frame": scene.frame_current,
    "object_count": len(scene.objects),
    "active_object": bpy.context.active_object.name if bpy.context.active_object else None,
    "objects": [
        {
            "name": obj.name,
            "type": obj.type,
            "location": [float(v) for v in obj.location],
            "rotation": [float(v) for v in obj.rotation_euler],
            "dimensions": [float(v) for v in obj.dimensions],
        }
        for obj in scene.objects
    ],
}
'''
    return blender_request(code)


@mcp.tool()
def blender_execute_python(code: str) -> str:
    """Execute Python inside Blender. Define a JSON-serializable variable named result."""
    if not code or not code.strip():
        raise ValueError("Python code cannot be empty.")
    wrapped_code = (
        "import bpy\n" + code +
        "\nif 'result' not in globals():\n    result = {}\n"
    )
    return blender_request(wrapped_code)


if __name__ == "__main__":
    mcp.run(transport="stdio")
'@
$AdapterCode = $AdapterCode.Replace("__BLENDER_PORT__", [string]$BlenderPort)
Set-Content -Path $Adapter -Value $AdapterCode -Encoding UTF8
Write-OK "Adapter generated"

# 5. Verify adapter imports and exposes expected tools.
Write-Step "Validating adapter"
$Validation = @'
import sys
sys.path.insert(0, sys.argv[1])
import blender_mcp_adapter as adapter
tools = [tool.name for tool in adapter.mcp._tool_manager.list_tools()]
print("Adapter loaded successfully")
print("Registered tools:", tools)
expected = {"blender_get_scene_info", "blender_execute_python"}
if not expected.issubset(set(tools)):
    raise SystemExit("Expected Blender MCP tools were not registered.")
'@
& $Python -c $Validation $InstallDirectory
if ($LASTEXITCODE -ne 0) { throw "Adapter validation failed." }
Write-OK "Both MCP tools registered"

# 6. Back up and update ChatGPT config without replacing other servers.
Write-Step "Configuring ChatGPT Desktop"
New-Item -ItemType Directory -Path (Split-Path $Config) -Force | Out-Null
if (Test-Path $Config) {
    $Backup = "$Config.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item -LiteralPath $Config -Destination $Backup
    Write-OK "Backup created: $Backup"
    $ConfigText = Get-Content -LiteralPath $Config -Raw
} else {
    $ConfigText = ""
}

$PythonConfigPath = $Python.Replace("\", "/")
$AdapterConfigPath = $Adapter.Replace("\", "/")
$BlenderSection = @"
[mcp_servers.blender]
command = "$PythonConfigPath"
args = ["$AdapterConfigPath"]
"@

if ($ConfigText -match '(?m)^\[mcp_servers\.blender\]\s*$') {
    # Replace only the Blender section; leave all other MCP sections intact.
    $Pattern = '(?ms)^\[mcp_servers\.blender\]\s*.*?(?=^\[|\z)'
    $ConfigText = [regex]::Replace($ConfigText, $Pattern, ($BlenderSection + "`r`n"), 1)
    Write-OK "Existing Blender MCP entry updated"
} else {
    $ConfigText = $ConfigText.TrimEnd() + "`r`n`r`n" + $BlenderSection + "`r`n"
    Write-OK "Blender MCP entry added"
}
$Utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
[System.IO.File]::WriteAllText($Config, $ConfigText, $Utf8NoBom)

# 7. Validate TOML and verify referenced paths.
Write-Step "Validating ChatGPT TOML configuration"
$TomlTest = @'
import pathlib, sys, tomllib
path = pathlib.Path(sys.argv[1])
data = tomllib.loads(path.read_text(encoding="utf-8-sig"))
entry = data["mcp_servers"]["blender"]
print("Blender MCP entry:", entry)
if not pathlib.Path(entry["command"]).is_file():
    raise SystemExit("Configured Python executable does not exist.")
if not pathlib.Path(entry["args"][0]).is_file():
    raise SystemExit("Configured adapter script does not exist.")
'@
& $Python -c $TomlTest $Config
if ($LASTEXITCODE -ne 0) { throw "TOML validation failed. Restore the timestamped backup if needed." }
Write-OK "TOML and configured paths validated"

# 8. Check the bridge, without attempting to start Blender.
if (-not $SkipBridgeCheck) {
    Write-Step "Checking Blender bridge on 127.0.0.1:$BlenderPort"
    $Bridge = Test-NetConnection -ComputerName 127.0.0.1 -Port $BlenderPort -WarningAction SilentlyContinue
    if ($Bridge.TcpTestSucceeded) {
        Write-OK "Blender TCP bridge is reachable"
    } else {
        Write-Warn "Blender bridge is not listening. Start the MCP Bridge Server in Blender."
    }
}

# 9. Locate bundled Codex executable where possible, then list MCP servers.
Write-Step "Checking ChatGPT Desktop MCP registration"
$CodexExe = $null
$Roots = @(
    (Join-Path $env:LOCALAPPDATA "Packages"),
    (Join-Path $env:ProgramFiles "WindowsApps")
) | Where-Object { $_ -and (Test-Path $_) }

foreach ($RootPath in $Roots) {
    $CodexExe = Get-ChildItem -Path $RootPath -Filter codex.exe -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match 'OpenAI\.Codex.*\\resources\\codex\.exe$' } |
        Select-Object -First 1 -ExpandProperty FullName
    if ($CodexExe) { break }
}
if ($CodexExe) {
    Write-OK "Found Codex executable: $CodexExe"
    & $CodexExe mcp list
} else {
    Write-Warn "Could not locate bundled codex.exe automatically; config is saved."
}

Write-Host "`n============================================" -ForegroundColor Magenta
Write-Host " INSTALLER CONFIGURATION COMPLETE" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "Install directory: $InstallDirectory"
Write-Host "Adapter:           $Adapter"
Write-Host "ChatGPT config:    $Config"
Write-Host "`nNext steps:"
Write-Host "1. Open Blender and enable its MCP extension."
Write-Host "2. Start the MCP Bridge Server in Blender."
Write-Host "3. Fully exit and reopen ChatGPT Desktop."
Write-Host "4. Confirm 'blender' is enabled with codex.exe mcp list."
Write-Host "5. Ask ChatGPT to call blender_get_scene_info."
Write-Host "`nSecurity: Adapter connects to 127.0.0.1 only."
Write-Host "WARNING: blender_execute_python executes Python inside Blender."

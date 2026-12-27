# Installation guide

This guide covers the full setup for Windows users.

## 1. Install prerequisites

- Install Python 3.12 from [python.org](https://www.python.org/downloads/). Ensure the Python Launcher is installed so `py -3.12` works.
- Install Blender.
- Install the Blender MCP extension compatible with your Blender release.
- Install ChatGPT Desktop with Codex MCP support.

## 2. Enable and start the Blender bridge

Open Blender and locate the MCP extension's preferences or panel. Enable the extension and start its MCP Bridge Server. The default bridge endpoint for this adapter is `127.0.0.1:9876`. The installer accepts `-BlenderPort` to configure a different port in the adapter; configure the Blender MCP extension to use the same port.

Keep Blender open while ChatGPT uses the tools.

## 3. Run the installer

Download `Install-BlenderMCP.ps1`, then in a normal PowerShell window run:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
& "$env:USERPROFILE\Downloads\Install-BlenderMCP.ps1"
```

The script:

1. Checks for Python 3.12.
2. Creates `%USERPROFILE%\blender-mcp-adapter\.venv`.
3. Installs `mcp[cli]<2`.
4. Writes `blender_mcp_adapter.py`.
5. Adds or updates `[mcp_servers.blender]` in `%USERPROFILE%\.codex\config.toml`.
6. Backs up an existing config before changing it.
7. Validates the adapter and TOML file.
8. Checks whether the local Blender bridge is reachable.

## 4. Restart ChatGPT Desktop

Completely exit ChatGPT Desktop and open it again. MCP configuration is loaded by the desktop application; a restart ensures it reads the updated file.

## 5. Test the connection

Ask ChatGPT Desktop:

```text
Use blender_get_scene_info to inspect my currently open Blender scene.
```

A successful response includes the active scene and object list.

## Custom install location

```powershell
.\Install-BlenderMCP.ps1 -InstallDirectory "D:\Tools\BlenderMCP"
```

The installer writes the actual Python and adapter paths into the ChatGPT TOML configuration, so the Windows username and installation directory do not need to be hardcoded.

## Re-running or repairing

Run the same installer again. It updates the Blender MCP section and retains other MCP sections. A timestamped backup of the existing config is created before each update.

If TOML validation fails, stop and inspect the error and backup before restarting ChatGPT.

# Blender + ChatGPT Desktop MCP Installer

A Windows PowerShell installer that connects **ChatGPT Desktop** to a locally running **Blender** instance through the Blender MCP extension and a small Python adapter.

The installer creates a virtual environment, installs the MCP Python SDK, generates the adapter, and registers it in ChatGPT Desktop's Codex MCP configuration.

> This project configures the ChatGPT-to-Blender connection. It does not install Blender itself or automatically install, enable, or start the Blender MCP extension.

## Features

- One-script setup for Windows 10/11 with Python 3.12.
- Isolated Python virtual environment.
- MCP SDK v1 installation.
- Local TCP adapter connecting to Blender at `127.0.0.1:9876`.
- ChatGPT Desktop configuration with dynamic Windows paths.
- Timestamped backup of an existing `config.toml`.
- Preserves other MCP server entries when adding/updating the Blender entry.
- Validates the adapter and TOML configuration.
- Checks whether Blender's local TCP bridge is reachable.

## Requirements

- Windows PowerShell 5.1 or later.
- Python 3.12 and the Python Launcher (`py.exe`).
- Blender 5.3 or a compatible version with the Blender MCP extension installed.
- ChatGPT Desktop with Codex MCP configuration support.
- The Blender MCP extension enabled and its bridge started when using the tools.

The installer currently assumes the Blender MCP extension uses the default TCP port **9876**. You can change the port passed to the installer, but the adapter's port constant must match.

## Quick install

1. Download [Install-BlenderMCP.ps1](Install-BlenderMCP.ps1) from this repository.
2. Install Python 3.12 if it is not already installed.
3. In Blender, install and enable the MCP extension, then start its MCP Bridge Server.
4. Open PowerShell as the normal Windows user (Administrator is not normally required).
5. Run:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
& "$env:USERPROFILE\Downloads\Install-BlenderMCP.ps1"
```

Change the path if you saved the script somewhere else.

The script installs the adapter by default at:

```text
%USERPROFILE%\blender-mcp-adapter
```

It updates:

```text
%USERPROFILE%\.codex\config.toml
```

6. Fully exit and restart ChatGPT Desktop so it reloads MCP configuration.
7. Check the MCP server list using the bundled Codex CLI if available, or inspect the app's MCP tools.
8. Test by asking ChatGPT: **“Use blender_get_scene_info to inspect my open Blender scene.”**

## Installer options

The installer supports optional parameters:

```powershell
# Install to a custom directory
.\Install-BlenderMCP.ps1 -InstallDirectory "D:\Tools\BlenderMCP"

# Skip the live TCP port check
.\Install-BlenderMCP.ps1 -SkipBridgeCheck

# Specify a different bridge port for the connection check
.\Install-BlenderMCP.ps1 -BlenderPort 9876
```

**Port note:** `-BlenderPort` changes the diagnostic port check only. If you use a non-default bridge port, update the `PORT` constant in the generated adapter to the same value before connecting.

## Tools provided

| MCP tool | Description |
|---|---|
| `blender_get_scene_info` | Returns the active scene name, frame, active object, and object details. |
| `blender_execute_python` | Executes supplied Python code inside the running Blender process. |

When using `blender_execute_python`, define a JSON-serializable variable named `result` to return useful output.

## Security warning

**`blender_execute_python` can execute arbitrary Python code inside Blender.** This is powerful and should only be used with trusted prompts, tools, and users.

- Keep the Blender bridge bound to `127.0.0.1`; do not expose port 9876 to your LAN or the public internet.
- Do not add a public firewall rule or router port-forward for the Blender bridge.
- Do not publish personal configuration files, credentials, access tokens, or virtual environments.
- Review the code before running it, especially on a workstation containing sensitive projects.
- The adapter's loopback connection is not an authorization boundary against other local processes.

This project is provided as-is, without warranty. See [LICENSE](LICENSE).

## Repository layout

```text
blender-chatgpt-mcp-installer/
├── Install-BlenderMCP.ps1
├── README.md
├── LICENSE
├── .gitignore
└── docs/
    ├── installation.md
    ├── troubleshooting.md
    └── architecture.md
```

## Contributing

Bug reports and pull requests are welcome. Please include your Windows version, PowerShell version, Python version, Blender version, and relevant error output. Remove usernames, private paths, tokens, and other sensitive information before posting logs.

## License

MIT. See [LICENSE](LICENSE).

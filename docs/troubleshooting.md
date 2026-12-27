# Troubleshooting

## Python 3.12 is not detected

Check:

```powershell
py -0p
py -3.12 --version
```

Install Python 3.12 and the Python Launcher if the requested runtime is missing.

## Blender bridge is not listening

Check:

```powershell
Test-NetConnection 127.0.0.1 -Port 9876
```

If `TcpTestSucceeded` is false:

1. Open Blender.
2. Confirm the MCP extension is installed and enabled.
3. Start the MCP Bridge Server from the extension UI.
4. Repeat the connection test.

The bridge is a local TCP protocol, not an HTTP website. Opening `http://localhost:9876/` in a browser or using curl as an HTTP client is not a valid protocol test.

## ChatGPT does not show the Blender MCP server

Check the configuration:

```powershell
Get-Content "$env:USERPROFILE\.codex\config.toml"
```

The Blender section should resemble:

```toml
[mcp_servers.blender]
command = "C:/Users/YOUR-USER/blender-mcp-adapter/.venv/Scripts/python.exe"
args = ["C:/Users/YOUR-USER/blender-mcp-adapter/blender_mcp_adapter.py"]
```

Then fully exit and restart ChatGPT Desktop.

If the bundled Codex CLI is available, run:

```powershell
codex mcp list
```

The exact executable location can vary by ChatGPT Desktop installation.

## Adapter imports fail

Run:

```powershell
& "$env:USERPROFILE\blender-mcp-adapter\.venv\Scripts\python.exe" -c "from mcp.server.fastmcp import FastMCP; print('MCP SDK ready')"
```

The installer uses the MCP SDK v1 series. If the environment was manually changed, reinstall with:

```powershell
& "$env:USERPROFILE\blender-mcp-adapter\.venv\Scripts\python.exe" -m pip install "mcp[cli]<2"
```

## ChatGPT can list tools but calls fail

Check that Blender is still open and the bridge is running on the same port configured in `blender_mcp_adapter.py`. Also check that the extension's server has not stopped after a Blender restart.

## Safety reminder

Do not expose the Blender TCP port to other computers. The Python execution tool can modify or delete scene data and execute Python code in Blender's process.

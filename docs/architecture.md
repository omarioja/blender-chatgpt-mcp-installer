# Architecture

## Components

1. **ChatGPT Desktop / Codex MCP client** loads the local server definition from `%USERPROFILE%\.codex\config.toml`.
2. **Python MCP adapter** runs as a local stdio MCP server using the MCP Python SDK.
3. **Blender MCP extension** listens on a local TCP socket, normally `127.0.0.1:9876`.
4. **Blender Python API** executes the code received from the extension inside the running Blender process.

## Request flow

```text
ChatGPT Desktop
      |
      | MCP over stdio
      v
blender_mcp_adapter.py
      |
      | JSON request, null terminated
      | TCP to 127.0.0.1:9876
      v
Blender MCP extension
      |
      v
Blender Python API (bpy)
      |
      v
JSON result returned to ChatGPT
```

## Exposed tools

### blender_get_scene_info

Runs a read-oriented Blender Python snippet and returns scene name, current frame, active object, object names/types, transforms, and dimensions.

### blender_execute_python

Accepts Python source code, wraps it with a `bpy` import, sends it to Blender, and returns the extension's JSON response. Callers should assign a JSON-serializable value to `result`.

## Network and trust boundary

The adapter connects to `127.0.0.1` only. It does not create a network listener of its own. The Blender extension is expected to be bound to loopback. The adapter does not authenticate requests to the Blender extension; local processes may be able to connect to the same port.

The Python execution tool is intentionally powerful and should be treated as code execution, not as a restricted modeling-only interface. Use it only with trusted clients and prompts.

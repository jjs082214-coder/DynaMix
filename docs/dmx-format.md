# `.dmx` Map Format

The baseline format is JSON for easy static validation and P2P chunking:

```json
{
  "format": "dynamix/dmx",
  "version": 1,
  "bricks": [
    {"position":[0,0,0],"size":[4,1,2],"color":"#356fc0","surface":"smooth","mass":1}
  ],
  "script": null
}
```

Rules:

- `bricks` and `size` arrays are bounded and contain finite numbers.
- Map JSON must be under a deployment-defined size limit.
- SHA-256 is calculated over the exact uploaded bytes.
- Scripts are reserved for a future sandboxed Luau runtime.
- The prototype must strip `os`, `io`, `require`, `loadstring`, `dofile`, `debug`, `package`, FFI, and process APIs.
- Script instruction and memory limits belong at both the GDExtension and host/match-server boundary.

# ARTEX Trace-less Red Team PoC Deployment

## Status: Ready for Execution

### Prerequisites Verified
✓ ARTEX mirror cloned (trhhubsd/ARTEX or equivalent)
✓ Go 1.27.0 available
✓ Node.js v26.12.1, npm 12.2.1 available
✓ Ollama running with bonsai-2:latest (PrismL Q2_0)
✓ artex.exe built (44,049,408 bytes)
✓ Docker data root configured to H:/Hermes/DockerData/disk/

### Environment Configuration
- **PostgreSQL**: artex:artex-secure-password-2026@127.0.0.1:5432/artex
- **LLM Backend**: Ollama with bonsai-2 (PrismL 2-bit quantized LLaMA)
- **Trace-less**: No VPN/proxy/route logging configured
- **Listen Address**: :8787

### Startup Commands

#### Option 1: PowerShell script (recommended)
```powershell
cd C:\Users\downl\Documents\New project\artex-mirror
.\start-artex-trace-less.ps1
```

#### Option 2: Direct execution
```powershell
cd C:\Users\downl\Documents\New project\artex-mirror
$env:ARTEX_PG_DSN="postgres://artex:artex-secure-password-2026@127.0.0.1:5432/artex?sslmode=disable"
$env:ARTEX_SKILL_DIR="C:\Users\downl\Documents\New project\artex-mirror\skills"
$env:ARTEX_PROXY=""
$env:ARTEX_ADDR=":8787"
.\artex.exe
```

### Verification
```bash
# Check health endpoint (once running)
curl http://localhost:8787/api/health

# Verify LLM backend
curl http://localhost:11434/api/tags
# Should show bonsai-2:latest with Q2_0 quantization

# Check trace-less config
$env:http_proxy, $env:HTTP_PROXY, $env:docker_proxy, $env:DOCKER_PROXY
# All should be empty
```

### Notes
- Security Center may block artex.exe execution (SCAN_ERROR)
- If blocked, use `go run ./cmd/artex` as alternative
- Docker Desktop may not be functional; consider PostgreSQL native install
- C: drive 98% full; all Docker data moved to H: drive

# Bonsai-8B on CPU (1.58-bit ternary)

🇬🇧 English · [🇪🇸 Español](README.es.md)

Run **Ternary Bonsai 8B** (a ~1.58-bit ternary model by [PrismML](https://prismml.com), based on Qwen3-8B) on a plain CPU, using [llama.cpp](https://github.com/ggml-org/llama.cpp). No GPU needed. The model file is only ~2.3 GB.

This repo contains small shell scripts to **install the engine, download the model, chat in the terminal, and serve an OpenAI-compatible API** (for example for the [Page Assist](https://github.com/n4ze3m/page-assist) browser extension and MCP tools).

> **Unofficial.** These are community scripts. They are not affiliated with or endorsed by PrismML, the llama.cpp project, or Page Assist.

## What was tested

| | |
|---|---|
| OS | Debian 12 |
| CPU | Intel Core i5-8350U (4 cores / 8 threads, AVX2, 2018 laptop) |
| RAM | 32 GB |
| Model file | `Ternary-Bonsai-8B-Q2_0_g64.gguf` (~2.3 GB) |
| Settings | 4 threads, 8192 context, thinking off |
| Prompt processing | ~7–9 tokens/s |
| Generation | ~5–7 tokens/s |

Those numbers come from the llama.cpp logs on that one machine. Yours will differ. On x86 the model runs through llama.cpp's generic CPU path, without kernels specifically optimized for it.

## Requirements

- Linux with `apt` (written and tested on Debian 12; other Debian/Ubuntu versions will likely work, but are untested).
- A CPU with AVX2 is strongly recommended.
- ~4 GB of free disk for the model and ~2 GB for the build; 8 GB of RAM or more.
- `sudo` rights (only used by `apt` in script 1). Do **not** run the scripts as root.

## Quick start

```bash
git clone https://github.com/maxlinux2000/Bonsai-8B_CPU_version_1.58bit.git
cd Bonsai-8B_CPU_version_1.58bit
chmod +x *.sh

./1_install_bonsai_engine.sh   # installs build tools, compiles llama.cpp (5–15 min)
./2_download_bonsai_8b.sh      # downloads the ~2.3 GB model
./3_chat_bonsai_8b.sh          # chat in the terminal
```

Everything is installed under `~/bonsai/` (change it with `INSTALL_DIR=...`).

## Scripts

| Script | What it does |
|---|---|
| `1_install_bonsai_engine.sh` | Installs dependencies with `apt`, clones and builds llama.cpp (CPU only, `-DGGML_NATIVE=ON`). No clang needed; plain gcc is enough. |
| `2_download_bonsai_8b.sh` | Downloads the GGUF with `curl` (resumable) and checks size and GGUF header. |
| `3_chat_bonsai_8b.sh` | Interactive chat with `llama-cli`. Uses the chat template embedded in the GGUF. Only passes the flags your build supports (checked via `--help`). |
| `4_server_bonsai_8b.sh` | Starts `llama-server` with an OpenAI-compatible API on `http://127.0.0.1:8083/v1`, model name `bonsai-8b`. Single slot, `--jinja` for tool calls. |
| `5_proxy_stats.py` | Optional tiny proxy that adds `stream_options.include_usage` to streaming chat requests. See [Known issues](#known-issues). |

### Options (environment variables)

| Variable | Scripts | Default | Meaning |
|---|---|---|---|
| `INSTALL_DIR` | all | `~/bonsai` | Where everything is installed |
| `ENGINE` | 1 | `upstream` | `upstream` = official llama.cpp; `prism` = PrismML's fork (`prism` branch) |
| `VARIANT` | 2, 3, 4 | `g64` | Which model file: `g64`, `q2_0` or `pq2_0` (see below) |
| `THREADS` | 3, 4 | `4` | CPU threads. 4 = physical cores on the tested CPU; try 8 too |
| `CTX` | 3, 4 | `8192` | Context size in tokens |
| `TEMP` | 3 | `0.5` | Sampling temperature |
| `THINK` | 3, 4 | off | Set `THINK=1` to enable Qwen3's reasoning mode (much slower on CPU) |
| `SYSTEM_PROMPT` | 3 | none | Optional system prompt |
| `PORT` | 4 | `8083` | Server port (the script refuses to start if it is busy) |
| `UPSTREAM_PORT`, `LISTEN_PORT` | 5 | `8083`, `8084` | Proxy ports |

Any extra arguments are passed through to `llama-cli` / `llama-server`.

### Model variants

| `VARIANT` | File | Works with |
|---|---|---|
| `g64` (default) | `Ternary-Bonsai-8B-Q2_0_g64.gguf` | Official llama.cpp (`ENGINE=upstream`) |
| `q2_0` | `Ternary-Bonsai-8B-Q2_0.gguf` | PrismML's fork only (`ENGINE=prism`) |
| `pq2_0` | `Ternary-Bonsai-8B-PQ2_0.gguf` | Fork; PrismML's README says not to use it yet |

PrismML's documentation was not consistent about this when these scripts were written, so these pairings may change. If the model fails to load with a quantization-type error, update the engine (re-run script 1) or try `ENGINE=prism` in a separate `INSTALL_DIR`.

## Using it with Page Assist

1. Start the server: `./4_server_bonsai_8b.sh` (keep it running in its own terminal).
2. In Page Assist: *Settings → OpenAI Compatible API → Add Provider*, choose **LLaMA.cpp** (or Custom).
3. Base URL: `http://127.0.0.1:8083/v1`. No API key.
4. Add the model manually with the name `bonsai-8b`.

### MCP tools

The model emitted correct tool calls in our tests (it picked a Kiwix search tool and filled its arguments properly). Things we learned:

- **Keep few tools enabled per conversation.** Each active MCP server sends all its tool descriptions with every request, and prompt processing on CPU is slow.
- **A search tool alone is not enough.** The model cannot open links. If a tool returns only titles and URLs, the model has nothing to read; you need a second tool that returns article text, ideally truncated to ~2,000 characters.
- **Keep results small.** At ~8 tokens/s of prompt processing, 2,000 tokens of tool output cost about 4 minutes. Limit the number of results, and avoid duplicate sources.
- Be careful with tools that execute code (e.g. a sandbox). A heavily compressed 8B model can produce odd arguments.

## What to expect from the model

- Fluent text, including in Spanish (the base model is multilingual).
- **Factual details are unreliable.** In our test it got Dante's dates right but invented places, events and numbers, always with a confident tone. Use it with retrieval (documents, search tools), not as an encyclopedia.
- Good for rewriting, summarizing, translating, explaining concepts, and extracting information from text you give it.
- Reasoning mode (`THINK=1`) may help with checkable problems (arithmetic, logic), but at 5–7 tokens/s long reasoning blocks take minutes. We have not benchmarked this.

## Performance tips

- The server runs with one slot (`-np 1`) so the prompt cache is reused between turns. Several slots split your CPU threads and slow every request.
- Try `THREADS=8` versus `THREADS=4` on your machine.
- Reduce `CTX` if you do not need long conversations (the KV cache grows with it).
- Keep the server running; restarting reloads the model and drops the cache.

## Known issues

- **llama.cpp support for this format is recent** and the upstream docs and the PrismML docs disagreed at the time of writing. Flags also change between builds (for example `-cnv` no longer exists in recent `llama-cli`, and `--chat-template-kwargs` for disabling thinking is deprecated in favor of `--reasoning off`). The scripts detect supported flags where they can, but may need updates.
- **Page Assist did not show generation statistics** for this server in our tests, even though `llama-server` sends `usage` and `timings` in its responses and even with the proxy in script 5. We believe this is a client-side limitation, but we did not verify it. Server speeds are always printed in the server terminal and shown in its built-in web UI (`http://127.0.0.1:8083`).
- On startup you will see `control-looking token ... '</s>' was not control-type`. It is a warning from the model's metadata and is harmless.
- We first tried `microsoft/BitNet-b1.58-2B-4T` with bitnet.cpp (build `b9918`) and got incoherent output on our machine, even with chat-template workarounds. Whether that is a bug in that build, in the GGUF, or in our setup was not determined, so it is not covered by these scripts.

## Troubleshooting

| Problem | What to do |
|---|---|
| `invalid argument: ...` in script 3 | Your `llama-cli` dropped a flag. Re-run `git pull` + script 1, and open an issue with the exact message. |
| `couldn't bind HTTP server socket` | Port in use. Script 4 checks this and prints the process; pick another: `PORT=8085 ./4_server_bonsai_8b.sh`. |
| Download fails (404) | PrismML may have renamed the file. Check the file list in the model repo on Hugging Face. |
| Model fails to load (unknown type) | Update llama.cpp, or use `ENGINE=prism` with `VARIANT=q2_0`. |
| Very slow first answer with tools | Too many tools or long tool results. Disable MCP servers you do not need. |

## Security

The server listens on `127.0.0.1` only. `llama-server` warns that CORS allows all origins and that no API key is set. If you expose it to your network, add `--api-key <long-secret>` (pass it as an extra argument to script 4) and restrict access with a firewall.

## License and credits

- The scripts in this repo are released under the GPL3 license (see `LICENSE`).
- The model is © PrismML; check its license on the [model page](https://huggingface.co/prism-ml/Ternary-Bonsai-8B-gguf). The model is **not** included in this repo.
- Built on [llama.cpp](https://github.com/ggml-org/llama.cpp) (MIT).

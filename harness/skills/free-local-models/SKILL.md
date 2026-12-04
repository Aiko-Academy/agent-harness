---
name: free-local-models
description: "Free the RAM held by models running locally (Ollama, Presenton, local image or video generators), measuring before and after. Use when freeing memory, unloading a model, stopping Ollama or Presenton, when the machine is slow from a loaded model, or after a deck generation session. (FR: liberer de la memoire, decharger un modele)"
---

# Free local models

A local model costs RAM only while it is LOADED. Ollama loads a model on demand and keeps it in memory for a while
(keep-alive, 5 min by default); Presenton and an image server (ComfyUI, Draw Things) hold their own footprint. This
skill returns memory at the right grain, from the lightest to the fullest, measuring before and after (layer 0: two
measurements are better than two reviews; target a process by its NAME, never kill at random).

## 1. Measure first

- Loaded Ollama models: `ollama ps` (SIZE column = RAM taken, UNTIL = keep-alive remaining). Empty = nothing
  loaded.
- Containers: `docker ps --format '{{.Names}}  {{.Status}}'` (look for `presenton`).
- Other local engines, if installed: `pgrep -fl "ComfyUI|comfyui|mflux|Draw Things|stable-diffusion"`.
- Machine memory pressure: `vm_stat` or `memory_pressure -Q` (starting witness).

## 2. Light level: unload models, keep services (the default)

Immediately returns the big RAM (the 9 GB model), without cutting services: the next generation restarts without
reinstalling or restarting.

- For each model listed by `ollama ps`, `ollama stop <modele>` (e.g. `ollama stop qwen2.5:14b`). An `ollama stop`
  on an already unloaded model breaks nothing; count the models processed against the list, do not read an empty
  output as a success.
- The Ollama service and the Presenton container stay up; Presenton at rest weighs little.
- To make Ollama unload faster in the future: `OLLAMA_KEEP_ALIVE` (service env) or `keep_alive: 0` in the request.
  This is a setting, not an immediate release.

## 3. Full level: stop services too

For when you won't use them for a while.

- Presenton: `docker compose -f ~/presenton/docker-compose.yml down` (or `stop` to keep the container ready to
  restart without re-pulling the image).
- Ollama: `brew services stop ollama` (service `sh.brew.ollama`). This also unloads any model.
- Local image generator: a server (ComfyUI, Draw Things) is QUIT (close the app, or kill the process targeted by
  its name); a CLI (mflux) releases control on its own, nothing to stop.

## 4. Verify (the witness)

- `ollama ps`: no model line (model RAM returned).
- Full level: `docker ps` without `presenton`, and `brew services list | grep ollama` showing `stopped`.
- `vm_stat` / `memory_pressure`: pressure has dropped compared to step 1.
- Do not confuse "daemon stopped" and "model unloaded": a cut service returns all its RAM, an `ollama stop` alone
  returns the model's RAM and leaves the daemon (light) up.

## 5. Restart

Restarting is immediate and lossless: `brew services start ollama` (the already pulled model stays on disk, it
reloads on the first request), `docker compose -f ~/presenton/docker-compose.yml up -d`. Nothing to reinstall.

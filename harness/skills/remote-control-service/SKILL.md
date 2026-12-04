---
name: remote-control-service
description: "Measure, fix or install the service that keeps an agent session open on a machine so that a phone can attach to it (remote driving). Use when enabling remote driving, driving a machine from a phone, a session no longer shown in the app, or such a service not holding comes up. (FR: pilotage a distance)"
---

# Remote control: keeping an attachable session

Pattern for a service (launchd on macOS, systemd elsewhere) that keeps an agent session open on a machine; the
phone app attaches to it. Nothing comes in: the service only makes outgoing HTTPS, no port, no VPN. Code, secrets
and execution stay on the machine.

## When to use

- Make a machine drivable from a phone.
- A session no longer appears in the app: diagnose.
- The service does not hold, loops, or exits with an error.

## The pattern

**One service per machine.** Same label on both sides, but one wrapper per machine, with a GUARD that refuses on
the other one SAYING SO: the repository is synchronized on both machines, and a service installed on the wrong side
would make two machines under the same name without anything signaling it.

**Measure first.** The service state, THEN the log:

```bash
launchctl list | grep <LABEL_SERVICE>
grep -oa "session_[A-Za-z0-9]\{16,\}" <JOURNAL> | tail -1
```

Two measurement traps that announce a failure that does not exist:

- **A living process does not prove a connected session.** A disconnected session keeps its process indefinitely.
  The verdict is in the LOG, not in the service state.
- **Search for the session ID, never the full URL.** The log is a TERMINAL stream: the URL is cut there by cursor
  positioning codes. A grep on the URL works one day out of two depending on display width.

## The causes, in the order they deceive

| what the measurement shows | cause | remedy |
|---|---|---|
| living process, silent log for hours | account or organization changed on the machine (the log says it) | reinstall the service |
| no process, empty log, error code | the manager does not reach the program (`+x` bit lost, wrong path) | `chmod +x` the wrapper and reinstall |
| error with a clear refusal in the log | the machine guard: wrapper installed on the wrong side | install the correct variant |
| log on « connectez-vous » or « activer ? » | interactive prerequisite never given on this machine | give it by hand once |

## Repair

Reinstall cleanly: `launchctl bootout` then `launchctl bootstrap` (not `kickstart -k`, which remained blocked
without restarting anything). The installer recognizes the machine, installs the correct variant, and READS THE LOG
to conclude: a looping service displays "running" for a fraction of a second half the time, so the state alone
proves nothing.

## Customization seams (locations)

- `<POSTE>`: each machine to make drivable (one wrapper variant per machine).
- `<LABEL_SERVICE>`: the service label (unique per machine).
- `<WRAPPER>`: the script per machine, with its machine guard.
- `<JOURNAL>`: the log file (terminal stream, to truncate, never rotated by the manager).
- `<INSTALLATEUR>`: the install script, which concludes via the log and names the cause in the exit code.

## Witness

- The log carries a recent session ID: the address to open follows from it.
- If the session is dead, the phone CANNOT restart it: it no longer has a session to launch anything. Recovery
  requires shell access to the machine. Hence the interest of an install guard that fails AT THE MOMENT of
  installation rather than in silence discovered remotely.

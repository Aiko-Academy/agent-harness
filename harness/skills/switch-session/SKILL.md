---
name: switch-session
description: "Move an agent session between two workstations and a phone, as a cloud session driven from mobile then resumed on either workstation (teleport), or as a local session pinned and driven remotely, with no sensitive data leaving. Use when moving a session between devices, driving from a phone, a cloud session, teleport, remote driving, or a terminal session missing from the app. (FR: basculer une session, piloter depuis un telephone, session cloud, teleport)"
---

# Switch a session between two machines and a phone

The use case: work sometimes on one machine, sometimes on the other (the two kept twins by `<COMPETENCE_SYNC>`),
drive from a phone while moving, then resume at the office or at home on the machine at hand.

Nothing moves on its own. A session is a process on ONE machine, or in the cloud; the phone executes nothing, it is
a thin client. Switching means choosing WHERE the session lives and from where one drives it. Two routes, depending
on whether one wants to change MACHINE or only SCREEN.

## When to use it

- Leave for a trip without leaving a machine on, and resume on return.
- Stay master of a specific machine (its files, its MCP servers) and drive it from elsewhere.
- Understand why a terminal session has no URL and does not appear in the app.

## The pattern

- First the guard for sensitive data: a session that opens a sensitive volume does not leave.
- Change MACHINE: route 1, cloud then teleport (no machine needs to stay on).
- Change only SCREEN: route 2, remote control of a local session that stayed master.
- Resuming on the other machine assumes the two machines kept twins beforehand.

## The guard for sensitive data, first of all

Cloud sessions and remote control make the CONVERSATION transit through a remote service (outgoing HTTPS).
Execution and files stay where the session runs, but what it READS, shows and writes leaves. A session that has a
sensitive volume open (`<VOLUME_SENSIBLE>`) therefore does not run in the cloud nor remotely: that would let this
data leave. The sensitive stays local, on a machine, by a dedicated skill (`<COMPETENCE_LOCAL_SENSIBLE>`, local
model, no network output).

## Route 1: cloud then teleport (the trip)

The session runs in the cloud, no machine needs to stay on, one resumes it on arrival.

- Launch: `claude --cloud "describe the task"`.
- Drive it from the phone: the app, Code tab.
- Bring it back locally on the present machine: `claude --teleport [<session>]`. Prerequisites verified by the
  teleport: clean git tree, same repo, pushed branch, same account. It only goes from the cloud to the local; to
  send back to the cloud, a new `claude --cloud`.

## Route 2: local session driven from elsewhere (remote control)

When one wants the file system and MCP servers of a specific machine, and it can stay on.

- On an open session: `/remote-control` (or `claude --remote-control` at launch). Without this action, a terminal
  session has no URL and appears nowhere for the phone.
- The session stays MASTER on its machine; from elsewhere one DRIVES it by the same URL, one does not work locally
  on it. Limits: the master machine must stay on (off, the session dies); from mobile, some commands and auto mode
  do not work.

## Seams to customize (placeholders)

- `<POSTE_A>`, `<POSTE_B>`: the two twin machines.
- `<MOBILE>`: the thin client phone.
- `<COMPETENCE_SYNC>`: the skill that keeps the two machines twins (launch before leaving).
- `<VOLUME_SENSIBLE>`, `<COMPETENCE_LOCAL_SENSIBLE>`: the volume never to let leave, and the skill that handles it
  locally.
- `<LABEL_SERVICE>`: the service that keeps a session resident on each machine (ready entry point).

## Witness

| One wants | Route |
|---|---|
| Leave without leaving a machine on, resume on the one at hand | 1 (cloud then teleport) |
| Stay master of a machine and drive it from the phone or the other machine | 2 (remote control) |
| Work a sensitive volume | neither: local only |

- A terminal session has a URL only after `/remote-control`: otherwise it is nowhere for the mobile.
- The teleport goes from the cloud to the local, never from terminal to terminal: the move from one machine to the
  other goes through the cloud.
- Resuming on the other machine assumes the twins aligned: launch `<COMPETENCE_SYNC>` before leaving.

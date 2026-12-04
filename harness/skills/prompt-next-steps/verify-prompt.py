#!/usr/bin/env python3
"""Checker of a next-steps prompt (skill prompt-next-steps): what a new session will not be able to recover.
Reads prompts written in English or in French.

FAIL (exit 1): an em dash; a cited commit found in NO local repo; a value that looks like a secret (only its kind is
printed, never a character of the value); a prompt without a steps section or without a section that says when the
work is done.
REVIEW (exit 0, listed): a commit found in a repo other than the given ones (name the repo next to it); a missing
path (an output to create is marked "(to create)" or "(a creer)" right after the path); an outgoing or destructive
action (is its gate written?); a 32-byte hash (public transaction, or a key?); a phrasing that assumes the
conversation or a relative date; an en dash; no measured-state section and no first-moves section; over 300 lines.

Usage: python3 verify-prompt.py <prompt.md> [--root <project folder>] [--repo <git repo>]...
  --root  folder against which relative paths resolve (default: the prompt's folder); a path not found there is
          also looked up under ~/Development (or $VERIFY_PROMPT_REPOS), a bare file name anywhere in the project
  --repo  repo where cited commits are looked up first (repeatable; default: the repo of --root); a commit missing
          from them is looked up in every git repo of ~/Development before concluding"""
import argparse, glob, os, re, subprocess, sys, unicodedata

ap = argparse.ArgumentParser()
ap.add_argument("prompt"); ap.add_argument("--root"); ap.add_argument("--repo", action="append", default=[])
a = ap.parse_args()
text = open(a.prompt, encoding="utf-8").read()
lines = text.splitlines()
root = os.path.abspath(os.path.expanduser(a.root or os.path.dirname(os.path.abspath(a.prompt))))
DEV = os.path.expanduser(os.environ.get("VERIFY_PROMPT_REPOS", "~/Development"))
repos = [os.path.abspath(os.path.expanduser(d)) for d in a.repo]
if not repos:
    r = subprocess.run(["git", "-C", root, "rev-parse", "--show-toplevel"], capture_output=True, text=True)
    if r.returncode == 0: repos = [r.stdout.strip()]
fails, review = [], []

def at(i): return "line %d" % (i + 1)
def plain(t): return unicodedata.normalize("NFD", t).encode("ascii", "ignore").decode().lower()
def has_commit(d, h): return subprocess.run(["git", "-C", d, "cat-file", "-e", h + "^{commit}"], capture_output=True).returncode == 0

# 1. dashes
for i, l in enumerate(lines):
    if chr(0x2014) in l: fails.append("%s: em dash" % at(i))
    if chr(0x2013) in l: review.append("%s: en dash" % at(i))

# 2. cited commits (7 to 12 hex characters, at least one digit and one letter; curve names excluded)
NOT_COMMIT = {"ed25519", "ed448", "x25519", "x448"}
seen = {}
for i, l in enumerate(lines):
    for h in re.findall(r"(?<![0-9A-Za-z#_./-])([0-9a-f]{7,12})(?![0-9A-Za-z_-])", l):
        if h not in NOT_COMMIT and re.search(r"[0-9]", h) and re.search(r"[a-f]", h): seen.setdefault(h, i)
ALL = None
for h, i in sorted(seen.items(), key=lambda x: x[1]):
    if any(has_commit(d, h) for d in repos): continue
    if ALL is None:
        ALL = sorted({os.path.dirname(g.rstrip("/")) for g in glob.glob(os.path.join(DEV, "*", ".git")) + glob.glob(os.path.join(DEV, "*", "*", ".git"))})
    elsewhere = [os.path.relpath(d, DEV) for d in ALL if has_commit(d, h)]
    if elsewhere: review.append("%s: commit %s found in %s, outside the given repos: name the repo next to the commit" % (at(i), h, ", ".join(elsewhere)))
    else: fails.append("%s: commit %s not found in any repo of ~/Development" % (at(i), h))

# 3. secrets: only the kind is printed
SECRETS = [(r"sk-(ant-)?[A-Za-z0-9_-]{20,}", "API key (sk-)"), (r"AIza[0-9A-Za-z_-]{30,}", "Google key"), (r"AKIA[0-9A-Z]{16}", "AWS key"),
           (r"gh[pousr]_[A-Za-z0-9]{30,}", "GitHub token"), (r"glpat-[A-Za-z0-9_-]{20,}", "GitLab token"), (r"npm_[A-Za-z0-9]{30,}", "npm token"),
           (r"xox[abpr]-[A-Za-z0-9-]{10,}", "Slack token"), (r"-----BEGIN [A-Z ]*PRIVATE KEY-----", "private key"),
           (r"(?i)(password|passwd|mot de passe|secret|api[_-]?key|token)\s*[=:]\s*['\"]?[A-Za-z0-9_\-+/]{12,}", "value assigned to a secret name")]
for i, l in enumerate(lines):
    for pattern, kind in SECRETS:
        if re.search(pattern, l): fails.append("%s: %s (value hidden)" % (at(i), kind))
    for m in re.finditer(r"(?<![0-9a-fA-F])(0x)?[0-9a-fA-F]{64}(?![0-9a-fA-F])", l):
        review.append("%s: 32-byte hash (public transaction, or a key?)" % at(i))

# 4. paths between backticks; a bare name (no /) is looked up in the whole project; "(to create)" marks an output
NAMES = set()
for d, subs, fs in os.walk(root):
    subs[:] = [x for x in subs if x not in (".git", "node_modules", "__pycache__")]
    NAMES.update(fs); NAMES.update(subs)
EXT = (".md", ".py", ".sh", ".js", ".mjs", ".ts", ".tsx", ".json", ".html", ".css", ".txt", ".tsv", ".yml", ".yaml", ".toml",
       ".webp", ".png", ".jpg", ".mp4", ".mp3", ".wav", ".pdf", ".docx", ".pptx", ".sol", ".env", ".local")
OUTPUT = re.compile(r"\s*\((to create|a creer|à créer|a créer)\)", re.I)
for i, l in enumerate(lines):
    for m in re.finditer(r"`([^`\s]+)`", l):
        tok = m.group(1)
        if OUTPUT.match(l[m.end():m.end() + 16]): continue
        t = tok.split("?")[0].rstrip(".,;:)")
        if re.search(r"[<>*${}\[\]|=]", t) or t.startswith(("http:", "https:", "-")) or "://" in t: continue
        if not ("/" in t or t.endswith(EXT)): continue
        if re.match(r"^#?[A-Za-z]+-?[A-Za-z]*\(", t): continue
        if "/" not in t and t in NAMES: continue
        p = os.path.expanduser(t)
        cands = [p] if os.path.isabs(p) else [os.path.join(root, p), os.path.join(DEV, p)]
        if not any(os.path.exists(c) for c in cands):
            review.append("%s: missing path `%s` (a missing input will make the session fail; an output is marked \"(to create)\")" % (at(i), tok))

# 5. outgoing or destructive actions: their gate must be written in the step
ACTIONS = [(r"\bgit\s+push\b", "git push"), (r"--force\b|\bpush\s+-f\b", "force"), (r"\brm\s+-[a-z]*r[a-z]*f|\brm\s+-[a-z]*f[a-z]*r", "rm -rf"),
           (r"\bsudo\b", "sudo"), (r"\bgh\s+pr\s+merge\b", "PR merge"), (r"\bnpm\s+publish\b", "npm publish"),
           (r"--broadcast\b|--diffuser\b", "on-chain broadcast"), (r"\bdeploy[a-z-]*\.sh\b|\bdeployer\b", "deployment"),
           (r"\bcurl\b[^\n]*-X\s*(POST|PUT|DELETE|PATCH)", "outgoing request")]
for i, l in enumerate(lines):
    for pattern, kind in ACTIONS:
        if re.search(pattern, l): review.append("%s: outgoing or destructive action (%s): is its gate written?" % (at(i), kind))

# 6. phrasings that assume the conversation, relative dates (English and French)
PHRASES = [r"(?i)\bas (agreed|discussed)\b", r"(?i)\bearlier in (this|the) (conversation|chat|session)\b", r"(?i)\byesterday\b",
           r"(?i)\btomorrow\b", r"(?i)\btoday\b", r"(?i)\bcomme convenu\b", r"(?i)\bplus haut dans (la|cette) (conversation|session)\b",
           r"(?i)\bhier\b", r"(?i)\bdemain\b", r"(?i)\baujourd'hui\b", r"(?i)\btout (a|à) l'heure\b"]
for i, l in enumerate(lines):
    for p in PHRASES:
        r = re.search(p, l)
        if r: review.append("%s: \"%s\" assumes the conversation or a relative date" % (at(i), r.group(0)))

# 7. required sections (English and French names, and the house synonyms)
titles = [plain(l) for l in lines if l.startswith("#")]
def titled(*words): return any(re.search(w, t) for t in titles for w in words)
if not titled(r"\bsteps?\b", r"\btasks?\b", r"work items", r"milestone", r"etape", r"tache", r"\blots?\b", r"mission", r"chantier", r"next steps", r"plan d"):
    fails.append("no steps section (title \"Steps\", \"Tasks\", or \"Etapes\", \"Taches\", \"Lots\", \"Missions\", \"Chantier\")")
if not titled(r"acceptance", r"definition of done", r"done when", r"deliverable", r"critere", r"acceptation", r"livrable", r"temoin", r"fait quand"):
    fails.append("no section that says when the work is done (\"Acceptance criteria\", \"Deliverables\", or \"Criteres d'acceptation\", \"Livrables et temoins\")")
if not titled(r"where we are", r"current state", r"\bstatus\b", r"\bcontext\b", r"measured", r"ou on en est", r"\betat\b", r"contexte", r"point de depart", r"mesure"):
    review.append("no measured-state section (\"Where we are\" or \"Ou on en est\")")
if not titled(r"first moves?", r"first steps?", r"pre-?flight", r"premiers? gestes?"):
    review.append("no \"First moves\" section (replay the state and the prerequisites before acting)")
if len(lines) > 300: review.append("%d lines: push reference material behind pointers?" % len(lines))

print("prompt: %s (%d lines); root: %s; repos: %s" % (a.prompt, len(lines), root, ", ".join(repos) or "none"))
print("commits cited: %d" % len(seen))
for e in fails: print("FAIL   " + e)
for v in review: print("REVIEW " + v)
print("verdict: %s (%d fail(s), %d to review)" % ("FAIL" if fails else "OK", len(fails), len(review)))
sys.exit(1 if fails else 0)

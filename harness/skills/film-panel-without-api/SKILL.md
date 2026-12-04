---
name: film-panel-without-api
description: "Review a rendered film with simulated readers and no paid video API: contact sheets and transcript read by the lead, personas on a local model, triage against the facts. Use when a cut needs clarity or credibility feedback. (FR: panel de lecteurs, avis sur la video)"
---

# Film panel without a video API

A paid video model sees motion; for clarity, credibility and rhythm of a film, still frames plus a transcript are enough. The lead
session looks, a local model plays the readers, a script extracts the scores, and the facts file judges every proposal.

## Steps

1. **Make the evidence.** Contact sheet: `ffmpeg -i film.mp4 -vf "fps=1/6.7,scale=480:-1,tile=4x5" -frames:v 1 sheet.png` (one sheet per
   two minutes). Word-timed transcript with whisper. Done when every sheet cell has its time and the transcript covers the whole film.
2. **Describe it objectively.** The lead session reads the sheets and writes, per sequence, what is on screen and when, with no
   judgement. Check each claim against what was built (storyboard, facts file, source frames): descriptions invent music, misread
   numbers and see motion where a light trail opens a panel. Done when every sequence has a checked description.
3. **Run the readers.** Eight roles (for example a supervisor, a bank, a founder, a particular investor), the SAME instruction in every
   arm, sent in parallel to a local OpenAI-compatible endpoint. Each returns 1 to 5 scores (clarity, relevance, credibility, visual
   seriousness, wish to go further), the best moment, the weakest moment and what to change. Done when every raw answer is saved to a file.
4. **Triage.** Extract the scores by script, never by eye. Eight of eight on one point is a signal even from a generous panel. Check every
   proposal against the facts file: about a third fall (invented figures, forbidden words, a wrong mechanism). State that the local model
   does not see images and judges the description, so its wow counts for less than a model that sees.
5. **Report.** Convergence, divergence, accepted and rejected proposals with the reason. Done when each rejection cites the fact it breaks.

## When to pay for a video model

Only when the motion itself is judged (a transition, a camera move). Say the estimated cost and wait for the owner's go before the first call.

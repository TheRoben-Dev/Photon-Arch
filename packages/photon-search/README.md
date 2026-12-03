# photon-search: search by meaning (D-43)

The launcher and KRunner (Alt+Space) find things by name. photon-search adds
matches by meaning: "make the screen warmer" finds Night Light, "pair my
headphones" finds Bluetooth, "lock the computer" locks it. Results show under
**Suggested**, next to the usual ones.

Everything runs on this computer. Nothing is sent anywhere, and there is no
neural network at run time: the model is WordLlama's word vectors (16 MB),
and a query costs a few milliseconds of CPU.

## How it works

- `photon_embed.py`: a sentence is tokenized (Llama 2's BPE, in Python), each
  token's 256-number vector is looked up, and the average is the sentence's
  vector. Two sentences that mean the same land close together.
- `photon-search`: builds the index and answers queries. Each entry has a few
  texts (name, generic name, comment, keywords, and phrases from
  `intents.json`, plus all of them together); an entry scores as its best
  text. A match must score at least 0.42 and be within 0.10 of the best;
  at most three are shown. Entries whose name already contains the query are
  left to the name runners, so nothing shows twice.
- What is indexed: installed apps (their `.desktop` files), Control Center's
  pages (`photon-control-center --list-json`), and `intents.json`: plain
  phrases for pages and apps (only used when that page or app is installed),
  and actions (Game Mode, lock, sleep, restart, shut down, log out, trash).
- The index is cached in `~/.cache/photon-search/` and rebuilt when an app,
  a settings page, the intents or the model change (checked at most every
  30 seconds while searching).
- KRunner: a D-Bus runner (`org.photon.search`, `/runner`, `org.kde.krunner1`),
  started by D-Bus on the first query and gone after 15 idle minutes.
  The launcher uses the same runners, so it gets the results too.

## Use it from a terminal

    photon-search make the screen warmer        # what search would suggest
    photon-search --all --json screen too blue  # every score, as JSON
    photon-search --rebuild                     # index everything again

## Tuning

`queries.json` holds questions and the entry each should find first, worded
differently from the phrases in `intents.json` on purpose. `test_search.py`
runs them against `fixture.json` (a Photon desktop in miniature) at package
build time and in CI; at least 90% must find the right entry first (38 of 39
do; "touch up a photo" misses: word vectors miss idioms). CI also checks our
tokenizer and vectors against the real `wordllama` package.

To teach search a new way of asking: add a phrase to `intents.json`, add a
differently worded question to `queries.json`, run

    ./test_search.py DIR --verbose

where `DIR` has `wordllama.safetensors` and `tokenizer.json` (on Photon:
`/usr/share/photon-search`).

## The model

WordLlama 0.4.0.post1 (https://github.com/dleemiller/WordLlama, MIT), the
256-dimension `l2_supercat` vectors and tokenizer, taken from its PyPI wheel
at build time. Pinned on purpose: a new model changes what search finds, so
an upgrade goes through the tests first.

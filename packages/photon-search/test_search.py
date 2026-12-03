#!/usr/bin/python3
"""Checks photon-search on a Photon desktop in miniature (fixture.json).

    ./test_search.py WORDLLAMA_DIR [--verbose]

WORDLLAMA_DIR holds wordllama.safetensors and tokenizer.json (the package's
data). Builds the fixture's apps and pages in a temporary home, then:
  - at least 90% of the questions in queries.json must put the expected
    entry first (word vectors miss some idioms; the misses are printed), and
    the 'none' ones must suggest nothing;
  - with the wordllama package importable (pip install wordllama), our
    tokenizer and embeddings must match it.
Exits non-zero on any failure.
"""
import json
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
PKG = HERE  # photon-search, photon_embed.py and intents.json sit beside this file


def main():
    data = os.path.abspath(sys.argv[1])
    verbose = "--verbose" in sys.argv
    fixture = json.load(open(os.path.join(HERE, "fixture.json")))
    queries = json.load(open(os.path.join(HERE, "queries.json")))
    tmp = tempfile.mkdtemp(prefix="photon-search-test.")
    apps = os.path.join(tmp, "share", "applications")
    bindir = os.path.join(tmp, "bin")
    os.makedirs(apps)
    os.makedirs(bindir)
    for did, e in fixture["apps"].items():
        with open(os.path.join(apps, did), "w") as f:
            f.write("[Desktop Entry]\nType=Application\nExec=true\nIcon=x\n")
            for k, v in e.items():
                if v:
                    f.write(f"{k}={v}\n")
    pages = os.path.join(tmp, "pages.json")
    json.dump(fixture["pages"], open(pages, "w"))
    stub = {"photon-control-center": f"#!/bin/sh\n[ \"$1\" = --list-json ] && cat '{pages}'\n"}
    for tool in ("photon-gamemode", "loginctl", "systemctl", "qdbus6", "xdg-open"):
        stub[tool] = "#!/bin/sh\nexit 0\n"
    for name, body in stub.items():
        p = os.path.join(bindir, name)
        open(p, "w").write(body)
        os.chmod(p, 0o755)
    # The intents file and the model come from the package's data directory.
    share = os.path.join(tmp, "data")
    os.makedirs(share)
    for n in ("wordllama.safetensors", "tokenizer.json"):
        os.symlink(os.path.join(data, n), os.path.join(share, n))
    os.symlink(os.path.join(PKG, "intents.json"), os.path.join(share, "intents.json"))
    env = dict(os.environ, PHOTON_SEARCH_LIB=PKG, PHOTON_SEARCH_DATA=share,
               XDG_DATA_HOME=os.path.join(tmp, "nothing"), XDG_DATA_DIRS=os.path.join(tmp, "share"),
               XDG_CACHE_HOME=os.path.join(tmp, "cache"), PATH=bindir + ":" + os.environ["PATH"], LANG="C")

    sys.argv = ["photon-search"]
    os.environ.update(env)
    sys.path.insert(0, PKG)
    import importlib.machinery
    import importlib.util
    loader = importlib.machinery.SourceFileLoader("photon_search", os.path.join(PKG, "photon-search"))
    spec = importlib.util.spec_from_loader("photon_search", loader)
    ps = importlib.util.module_from_spec(spec)
    loader.exec_module(ps)

    index = ps.Index()
    failures = 0
    passed = 0
    hits = 0
    for q, want in queries["first"].items():
        found = index.search(q)
        got = found[0][1]["id"] if found else None
        ok = got == want
        hits += ok
        if verbose or not ok:
            shown = "  ".join(f"{d['id']}:{s:.2f}" for s, d in index.search(q, everything=True)[:4])
            print(f"{'ok  ' if ok else 'miss'} {q!r}: want {want}; {shown}")
    total = len(queries["first"])
    if hits < 0.9 * total:
        print(f"FAIL only {hits} of {total} questions found the right entry first")
        failures += 1
    else:
        print(f"ok   {hits} of {total} questions found the right entry first")
        passed += 1
    for q in queries["none"]:
        found = index.search(q)
        ok = not found
        passed += ok
        failures += not ok
        if verbose or not ok:
            print(f"{'ok  ' if ok else 'FAIL'} {q!r}: want nothing; got {[d['id'] for _, d in found]}")
    # A second Index reads the cache instead of building.
    again = ps.Index()
    again.refresh()
    if len(again.docs) != len(index.docs):
        print("FAIL the cached index differs from the built one")
        failures += 1

    try:
        from wordllama import WordLlama  # noqa: F401
    except ImportError:
        print("(wordllama not installed: skipping the comparison with it)")
    else:
        failures += compare_with_wordllama(ps, index)

    print(f"{passed} of {passed + failures} checks passed")
    return 1 if failures else 0


def compare_with_wordllama(ps, index):
    import numpy as np
    from wordllama import WordLlama
    wl = WordLlama.load(dim=256)
    texts = ["make the screen warmer", "Hello  world", "  leading spaces", "Zürich café naïve",
             "日本語のテキスト", "emoji 🎮 games", "C++ / C# IDE", "KDE's System-Settings", "a"]
    bad = 0
    for t in texts:
        ref = wl.tokenizer.encode(t, add_special_tokens=False).ids
        ours = index.model().tok.encode(t)
        if ref != ours:
            print(f"FAIL tokens differ for {t!r}: {ref} vs {ours}")
            bad += 1
    a = wl.embed(texts, norm=True)
    b = index.model().embed(texts)
    worst = float(np.max(np.abs(a - b)))
    if worst > 1e-3:
        print(f"FAIL embeddings differ from wordllama's by up to {worst}")
        bad += 1
    else:
        print(f"ok   tokens and embeddings match wordllama (max difference {worst:.1e})")
    return bad


if __name__ == "__main__":
    sys.exit(main())

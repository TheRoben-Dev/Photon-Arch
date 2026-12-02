"""Sentence embeddings without a neural network at run time.

WordLlama (https://github.com/dleemiller/WordLlama, MIT) keeps one 256-number
vector per token of Llama 2's vocabulary, trained so that the average of a
sentence's token vectors lands near sentences that mean the same thing. So
embedding a sentence is: tokenize, look up, average, normalize. This file does
that with numpy and a small BPE tokenizer, with the same results as the
wordllama package (tests/test_embed.py checks them), so Photon needs neither
torch nor the tokenizers library.
"""
import json
import struct

import numpy as np


class Tokenizer:
    """Llama 2's byte-fallback BPE, as WordLlama's tokenizer config sets it up:
    "▁" before the text and in place of spaces, no pre-split, no BOS."""

    def __init__(self, config_path):
        cfg = json.load(open(config_path, encoding="utf-8"))
        model = cfg["model"]
        self.vocab = model["vocab"]
        merges = model["merges"]
        self.ranks = {}
        for rank, m in enumerate(merges):
            a, b = m.split(" ") if isinstance(m, str) else m
            self.ranks[(a, b)] = rank
        self.unk = self.vocab.get(model.get("unk_token") or "<unk>", 0)
        self.bytes = [self.vocab.get(f"<0x{b:02X}>", self.unk) for b in range(256)]
        self.cache = {}

    def _bpe(self, word):
        parts = list(word)
        while len(parts) > 1:
            best, at = None, -1
            for i in range(len(parts) - 1):
                r = self.ranks.get((parts[i], parts[i + 1]))
                if r is not None and (best is None or r < best):
                    best, at = r, i
            if best is None:
                break
            pair = (parts[at], parts[at + 1])
            merged, i = [], 0
            while i < len(parts):
                if i < len(parts) - 1 and (parts[i], parts[i + 1]) == pair:
                    merged.append(parts[i] + parts[i + 1])
                    i += 2
                else:
                    merged.append(parts[i])
                    i += 1
            parts = merged
        ids = []
        for p in parts:
            t = self.vocab.get(p)
            if t is not None:
                ids.append(t)
            else:
                ids.extend(self.bytes[b] for b in p.encode("utf-8"))
        return ids

    def encode(self, text):
        text = "▁" + text.replace(" ", "▁")
        ids = self.cache.get(text)
        if ids is None:
            # The whole text is one BPE word, but no token in the vocabulary
            # has "▁" after another character, so a merge never reaches across
            # the start of a run of "▁": cutting there changes nothing and
            # keeps each piece short.
            ids = []
            start = 0
            for i in range(1, len(text) + 1):
                if i == len(text) or (text[i] == "▁" and text[i - 1] != "▁"):
                    ids.extend(self._bpe(text[start:i]))
                    start = i
            if len(self.cache) < 20000:
                self.cache[text] = ids
        return ids


def load_safetensors_f16(path, name="embedding.weight"):
    with open(path, "rb") as f:
        n = struct.unpack("<Q", f.read(8))[0]
        header = json.loads(f.read(n))
        meta = header[name]
        if meta["dtype"] != "F16":
            raise ValueError(f"{name}: expected F16, got {meta['dtype']}")
        begin, end = meta["data_offsets"]
        f.seek(8 + n + begin)
        data = np.frombuffer(f.read(end - begin), dtype="<f2")
    return data.reshape(meta["shape"])


class Embedder:
    def __init__(self, weights, tokenizer):
        self.table = load_safetensors_f16(weights)
        self.tok = Tokenizer(tokenizer)
        self.dim = self.table.shape[1]

    def embed(self, texts):
        """Unit vectors, one row per text (float32)."""
        out = np.zeros((len(texts), self.dim), dtype=np.float32)
        top = self.table.shape[0] - 1
        for row, text in enumerate(texts):
            ids = self.tok.encode(text)
            if not ids:
                continue
            ids = np.clip(np.asarray(ids), 0, top)
            v = self.table[ids].astype(np.float32).mean(axis=0)
            n = np.linalg.norm(v)
            if n > 0:
                out[row] = v / n
        return out

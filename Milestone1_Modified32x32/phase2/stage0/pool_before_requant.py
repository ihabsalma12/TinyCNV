"""Stage 0 of the reconfigurable 32x32 test plan: is pooling raw accumulators before requantisation
bit-exact with the golden order (requantise, then 2x2 max pool)?

New order:   pooled_acc = max of the 2x2 window   (channels with dir = 0)
                          min of the 2x2 window   (channels with dir = 1)
             out        = requant(pooled_acc)      (15 thresholds, once per pooled value)
Golden:      out        = 2x2 max of requant(acc)  (int_ref.py)

Tests (all use only the exported integer files, through int_ref.py):
  1  golden   every conv layer of every golden image, from the stored accumulators
  2  stress   every real channel's thresholds, random 2x2 windows of accumulators drawn around
              each threshold (T-2..T+2, where ties and off-by-one errors would show) and across
              the layer's whole observed accumulator range
  3  dataset  (optional, --cifar DIR) the full CIFAR-10 test set through int_ref.forward, all three
              conv layers, every image (needs torchvision and the dataset on disk or downloadable)
  4  mutations, which must FAIL (they show the tests can see a wrong pooling rule):
              4a min and max swapped for every channel (always detectable)
              4b max for every channel, dir ignored (detectable only if the model has dir = 1
                 channels: the trained export has none, export_example_random has some)
    python pool_before_requant.py --export ../export [--cifar ~/data]
"""
import argparse
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
from int_ref import IntRef, read_mem  # noqa: E402

CONVS = [("conv1", 16, 32), ("conv2", 32, 16), ("conv3", 64, 8)]


def windows(a):
    """[..., M, H, W] -> [..., M, H/2, W/2, 4]: the four values of every 2x2 pooling window."""
    *lead, m, h, w = a.shape
    return a.reshape(*lead, m, h // 2, 2, w // 2, 2).swapaxes(-3, -2).reshape(*lead, m, h // 2, w // 2, 4)


def pool_acc(ref, name, acc, rule="dir"):
    """rule: 'dir' (max for dir 0, min for dir 1), 'swap' (the opposite), 'max' (max everywhere)."""
    win = windows(acc)
    mx, mn = win.max(-1), win.min(-1)
    if rule == "max":
        return mx
    d = ref.dirn[name].reshape((1,) * (acc.ndim - 3) + (-1, 1, 1))
    return np.where((d == 0) == (rule == "dir"), mx, mn)


def new_order(ref, name, acc, rule="dir"):
    return ref.requant(name, pool_acc(ref, name, acc, rule))


def golden_order(ref, name, acc):
    return ref.maxpool(ref.requant(name, acc))


def test_golden(ref, export):
    gdir = os.path.join(export, "golden")
    imgs = sorted(d for d in os.listdir(gdir) if d.startswith("img"))
    tot = bad = 0
    for im in imgs:
        for name, m, hw in CONVS:
            acc = read_mem(os.path.join(gdir, im, f"{name}_acc.mem"), 8, True).reshape(1, m, hw, hw).astype(np.int64)
            pool = read_mem(os.path.join(gdir, im, f"{name}_pool.mem"), 1, False).reshape(1, m, hw // 2, hw // 2)
            a = new_order(ref, name, acc)
            tot += a.size; bad += int((a != pool).sum())
            assert (golden_order(ref, name, acc) == pool).all(), "golden files and int_ref disagree"
    return len(imgs), tot, bad


def test_stress(ref, export, n_per_channel=20000, seed=0):
    rng = np.random.default_rng(seed)
    rep = json.load(open(os.path.join(export, "report.json")))
    tot = bad = 0
    for name, m, _ in CONVS:
        T = ref.thr[name]                                  # [M, 15]
        lim = int(rep["observed_max_abs_acc"][name])
        # per channel: half the samples within +-2 of a random threshold, half anywhere in +-1.5*lim
        k = rng.integers(0, 15, size=(m, n_per_channel, 4))
        near = T[np.arange(m)[:, None, None], k] + rng.integers(-2, 3, size=(m, n_per_channel, 4))
        wide = rng.integers(-int(1.5 * lim) - 1, int(1.5 * lim) + 2, size=(m, n_per_channel, 4))
        pick = rng.random((m, n_per_channel, 1)) < 0.5
        win = np.where(pick, near, wide).astype(np.int64)  # [M, n, 4] windows per channel
        # lay the windows out as 2x2 blocks so the same functions apply: [1, M, 2, 2n]
        acc = win.reshape(m, n_per_channel, 2, 2).transpose(0, 2, 1, 3).reshape(1, m, 2, 2 * n_per_channel)
        a = new_order(ref, name, acc)
        g = golden_order(ref, name, acc)
        tot += a.size; bad += int((a != g).sum())
    return tot, bad


def test_mutation(ref, export, rule):
    """A wrong pooling rule must disagree with the golden pooled values."""
    gdir = os.path.join(export, "golden")
    imgs = sorted(d for d in os.listdir(gdir) if d.startswith("img"))
    bad = 0
    for im in imgs:
        for name, m, hw in CONVS:
            acc = read_mem(os.path.join(gdir, im, f"{name}_acc.mem"), 8, True).reshape(1, m, hw, hw).astype(np.int64)
            pool = read_mem(os.path.join(gdir, im, f"{name}_pool.mem"), 1, False).reshape(1, m, hw // 2, hw // 2)
            bad += int((new_order(ref, name, acc, rule) != pool).sum())
    return bad


def test_dataset(ref, root, batch=500):
    import torch
    import torchvision
    ds = torchvision.datasets.CIFAR10(root=root, train=False, download=True)
    x_all = np.asarray(ds.data).transpose(0, 3, 1, 2).astype(np.int64)    # [10000, 3, 32, 32] uint8 codes
    tot = bad = 0
    for i in range(0, len(x_all), batch):
        x = x_all[i:i + batch]
        for name, _, _ in CONVS:
            acc = ref.conv_acc(x, ref.w[name])
            a = new_order(ref, name, acc)
            g = golden_order(ref, name, acc)
            tot += a.size; bad += int((a != g).sum())
            x = g                                          # next layer's input (golden path)
    return len(x_all), tot, bad


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--export", default=os.path.join(HERE, "..", "export"))
    ap.add_argument("--cifar", default=None, help="CIFAR-10 root for the full test set (optional)")
    a = ap.parse_args()
    ref = IntRef(a.export)
    for name, _, _ in CONVS:
        print(f"{name}: {int(ref.dirn[name].sum())} of {len(ref.dirn[name])} channels have dir = 1")
    n, tot, bad = test_golden(ref, a.export)
    print(f"TEST 1 golden : {n} images, {tot:,} pooled values, {bad} mismatches")
    tot2, bad2 = test_stress(ref, a.export)
    print(f"TEST 2 stress : {tot2:,} random windows on the real thresholds, {bad2} mismatches")
    ma = test_mutation(ref, a.export, "swap")
    print(f"TEST 4a mutation, min/max swapped: {ma} mismatches ({'caught' if ma > 0 else 'NOT caught'})")
    n1 = sum(int(ref.dirn[n].sum()) for n, _, _ in CONVS)
    mb = test_mutation(ref, a.export, "max")
    if n1:
        print(f"TEST 4b mutation, max for every channel: {mb} mismatches ({'caught' if mb > 0 else 'NOT caught'})")
    else:
        print("TEST 4b mutation, max for every channel: not applicable (this model has no dir = 1 channel)")
    ok = bad == 0 and bad2 == 0 and ma > 0 and (mb > 0 or n1 == 0)
    if a.cifar:
        n3, tot3, bad3 = test_dataset(ref, a.cifar)
        print(f"TEST 3 dataset: {n3:,} CIFAR-10 test images, {tot3:,} pooled values, {bad3} mismatches")
        ok = ok and bad3 == 0
    print("STAGE 0", "PASS" if ok else "FAIL")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()

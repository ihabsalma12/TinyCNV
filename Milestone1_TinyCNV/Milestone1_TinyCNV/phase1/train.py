"""Train TinyCNV on CIFAR-10: FP32 baseline or W4A4 QAT (Brevitas).

    python train.py --quant fp32 --epochs 60
    python train.py --quant w4a4 --epochs 60 --init ckpt/fp32.pt   # QAT from FP32 weights

Inputs are x/255 in [0,1] with no mean/std normalisation (keeps the 8-bit input exact for
RTL/FINN). Augmentation: random crop (pad 4) + horizontal flip. SGD + cosine schedule.
The spec target is >= 78-82% top-1 for the W4A4 model.
"""
import argparse
import os

import torch
import torch.nn as nn
import torch.nn.functional as F

from tinycnv import build_model


def loaders(root, bs):
    import torchvision
    import torchvision.transforms as T
    tr = T.Compose([T.RandomCrop(32, padding=4), T.RandomHorizontalFlip(), T.ToTensor()])
    te = T.ToTensor()
    a = torchvision.datasets.CIFAR10(root, train=True, download=True, transform=tr)
    b = torchvision.datasets.CIFAR10(root, train=False, download=True, transform=te)
    return (torch.utils.data.DataLoader(a, bs, shuffle=True, num_workers=2, pin_memory=True, drop_last=True),
            torch.utils.data.DataLoader(b, 500, shuffle=False, num_workers=2, pin_memory=True))


@torch.no_grad()
def evaluate(model, dl, dev):
    model.eval()
    ok = n = 0
    for x, y in dl:
        x, y = x.to(dev), y.to(dev)
        ok += (model(x).argmax(1) == y).sum().item()
        n += len(y)
    return 100.0 * ok / n


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--quant", choices=["fp32", "w4a4"], default="fp32")
    ap.add_argument("--epochs", type=int, default=60)
    ap.add_argument("--bs", type=int, default=128)
    ap.add_argument("--lr", type=float, default=0.05)
    ap.add_argument("--wd", type=float, default=5e-4)
    ap.add_argument("--init", default=None, help="FP32 checkpoint to start QAT from")
    ap.add_argument("--data", default="./data")
    ap.add_argument("--out", default=None)
    args = ap.parse_args()
    dev = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    model = build_model(args.quant)
    if args.init:
        missing, unexpected = model.load_state_dict(torch.load(args.init, map_location="cpu"), strict=False)
        print(f"init from {args.init}: {len(missing)} missing (quantiser scales), {len(unexpected)} unexpected")
    model.to(dev)
    tr, te = loaders(args.data, args.bs)
    opt = torch.optim.SGD(model.parameters(), lr=args.lr, momentum=0.9, weight_decay=args.wd, nesterov=True)
    sched = torch.optim.lr_scheduler.CosineAnnealingLR(opt, T_max=args.epochs * len(tr))
    out = args.out or f"ckpt/{args.quant}.pt"
    os.makedirs(os.path.dirname(out), exist_ok=True)
    best = 0.0
    for ep in range(args.epochs):
        model.train()
        for x, y in tr:
            x, y = x.to(dev, non_blocking=True), y.to(dev, non_blocking=True)
            loss = F.cross_entropy(model(x), y)
            opt.zero_grad(set_to_none=True)
            loss.backward()
            opt.step()
            sched.step()
        acc = evaluate(model, te, dev)
        if acc > best:
            best = acc
            torch.save(model.state_dict(), out)
        print(f"epoch {ep+1:3d}/{args.epochs} loss {loss.item():.3f} test {acc:.2f}% (best {best:.2f}%)")
    print(f"saved best checkpoint ({best:.2f}%) to {out}")


if __name__ == "__main__":
    main()

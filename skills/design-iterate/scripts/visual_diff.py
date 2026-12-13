#!/usr/bin/env python
# visual_diff.py — 两图像素 diff：输出差异区域数、差异像素比，并保存 diff 图。
# 依赖 Pillow（DSH runtime 自带）。用法:
#   python visual_diff.py reference.png current.png [--out diff.png] [--threshold 30] [--json]
import sys, os, json, argparse
for s in (sys.stdout, sys.stderr):
    try: s.reconfigure(encoding="utf-8", errors="replace")
    except Exception: pass
try:
    from PIL import Image, ImageChops
except ImportError:
    print("Pillow not available in this interpreter"); sys.exit(2)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("reference"); ap.add_argument("current")
    ap.add_argument("--out", default="diff.png")
    ap.add_argument("--threshold", type=int, default=30, help="单通道差异>此值算差异像素")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()

    ref = Image.open(a.reference).convert("RGB")
    cur = Image.open(a.current).convert("RGB")
    if ref.size != cur.size:
        cur = cur.resize(ref.size)
    diff = ImageChops.difference(ref, cur)
    diff_img = diff.convert("L").point(lambda p: 255 if p > a.threshold else 0)

    hist = diff_img.histogram()
    changed = sum(hist[a.threshold+1:]) if len(hist) > a.threshold+1 else 0
    total = ref.size[0] * ref.size[1]
    ratio = changed / total if total else 0

    # 差异区域连通块数（粗略：按行扫描投影分段）
    import itertools
    rows_changed = []
    px = diff_img.load()
    w, h = diff_img.size
    step = max(1, h // 400)  # 采样行
    for y in range(0, h, step):
        rows_changed.append(any(px[x, y] > 0 for x in range(0, w, max(1, w//200))))
    regions = sum(1 for k, g in itertools.groupby(rows_changed) if k)

    diff.save(a.out)
    result = {"regions": regions, "diff_percent": round(ratio*100, 2),
              "size": f"{ref.size[0]}x{ref.size[1]}", "diff_image": a.out,
              "converged": ratio < 0.02}
    if a.json:
        print(json.dumps(result, ensure_ascii=False))
    else:
        print(f"regions={regions} diff={ratio*100:.2f}% size={result['size']} "
              f"{'CONVERGED(<2%)' if result['converged'] else 'NOT-CONVERGED'} -> {a.out}")

if __name__ == "__main__":
    main()

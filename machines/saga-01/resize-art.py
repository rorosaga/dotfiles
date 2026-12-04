import re, sys
src, out, W = sys.argv[1], sys.argv[2], int(sys.argv[3])
cell = re.compile(r'\x1b\[38;2;(\d+);(\d+);(\d+)m\x1b\[48;2;(\d+);(\d+);(\d+)m(.)')
rows = []
for line in open(src, encoding='utf-8').read().split('\n'):
    cs = cell.findall(line)
    if not cs: continue
    top, bot = [], []
    for r,g,b,R,G,B,ch in cs:
        fg, bg = (int(r),int(g),int(b)), (int(R),int(G),int(B))
        if ch == '▀': top.append(fg); bot.append(bg)      # upper half block
        elif ch == '▄': top.append(bg); bot.append(fg)    # lower half block
        elif ch == '█': top.append(fg); bot.append(fg)
        else: top.append(bg); bot.append(bg)
    rows += [top, bot]
H0, W0 = len(rows), len(rows[0])
assert all(len(r) == W0 for r in rows), 'ragged'
H = round(H0 * W / W0); H += H % 2
def area(y, x):
    y0, y1, x0, x1 = y*H0/H, (y+1)*H0/H, x*W0/W, (x+1)*W0/W
    acc = [0.0,0.0,0.0]; tot = 0.0
    for yy in range(int(y0), min(H0, int(y1)+1)):
        wy = min(y1, yy+1) - max(y0, yy)
        if wy <= 0: continue
        for xx in range(int(x0), min(W0, int(x1)+1)):
            wx = min(x1, xx+1) - max(x0, xx)
            if wx <= 0: continue
            p = rows[yy][xx]; w = wx*wy; tot += w
            for i in range(3): acc[i] += p[i]*w
    return tuple(round(a/tot) for a in acc)
px = [[area(y,x) for x in range(W)] for y in range(H)]
with open(out, 'w', encoding='utf-8') as f:
    for y in range(0, H, 2):
        f.write(''.join('\x1b[38;2;%d;%d;%dm\x1b[48;2;%d;%d;%dm▀' % (*px[y][x], *px[y+1][x]) for x in range(W)) + '\x1b[0m\n')
print(src, f'{W0}x{H0}px ->', out, f'{W}x{H}px', f'{H//2} lines')

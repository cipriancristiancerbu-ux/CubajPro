import re, sys, html
def conv(md):
    out=[]; inlist=False
    for line in md.splitlines():
        t=line.rstrip()
        def inline(s):
            s=html.escape(s)
            s=re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', s)
            s=re.sub(r'(https?://[^\s<)]+)', r'<a href="\1">\1</a>', s)
            return s
        if t.startswith('- '):
            if not inlist: out.append('<ul>'); inlist=True
            out.append('<li>'+inline(t[2:])+'</li>'); continue
        if inlist: out.append('</ul>'); inlist=False
        if t.startswith('# '): out.append('<h1>'+inline(t[2:])+'</h1>')
        elif t.startswith('## '): out.append('<h2>'+inline(t[3:])+'</h2>')
        elif t: out.append('<p>'+inline(t)+'</p>')
    if inlist: out.append('</ul>')
    return '\n'.join(out)
src, dst, title = sys.argv[1:4]
body=conv(open(src,encoding='utf-8').read())
page=f'''<!doctype html><html lang="ro"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title} · CubajPro</title><style>body{{font-family:-apple-system,Roboto,Segoe UI,sans-serif;max-width:760px;margin:0 auto;padding:24px 16px 60px;line-height:1.6;color:#1b2a22;background:#f7f8f6}}
h1{{color:#123A2C;font-size:26px}}h2{{font-size:18px;margin-top:26px}}a{{color:#123A2C}}nav a{{margin-right:14px}}</style></head>
<body><nav><a href="index.html">CubajPro</a><a href="privacy.html">Confidențialitate</a><a href="terms.html">Termeni</a></nav>
{body}</body></html>'''
open(dst,'w',encoding='utf-8').write(page)

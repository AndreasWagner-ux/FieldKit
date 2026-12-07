"""Minimal parser for the CMaNGOS MySQL dump: returns rows of chosen tables as dicts."""
import re
def load(path, tables):
    s = open(path, encoding='utf-8', errors='replace').read()
    out = {}
    for t in tables:
        m = re.search(r'CREATE TABLE `%s` \((.*?)\n\) ENGINE' % t, s, re.S)
        cols = re.findall(r'^\s+`(\w+)`', m.group(1), re.M)
        rows = []
        for im in re.finditer(r'INSERT INTO `%s`(?: \([^)]*\))? VALUES ' % t, s):
            i = im.end(); n = len(s)
            while i < n:
                if s[i] == '(':
                    i += 1; vals = []; cur = []; inq = False
                    while True:
                        c = s[i]
                        if inq:
                            if c == '\\': cur.append(s[i+1]); i += 2; continue
                            if c == "'":
                                if s[i+1] == "'": cur.append("'"); i += 2; continue
                                inq = False; i += 1; continue
                            cur.append(c); i += 1; continue
                        if c == "'": inq = True; cur.append('\0'); i += 1; continue
                        if c == ',' or c == ')':
                            v = ''.join(cur)
                            if v.startswith('\0'): vals.append(v[1:])
                            else:
                                v = v.strip()
                                if v == 'NULL': vals.append(None)
                                else:
                                    try: vals.append(int(v))
                                    except ValueError:
                                        try: vals.append(float(v))
                                        except ValueError: vals.append(v)
                            cur = []; i += 1
                            if c == ')': break
                            continue
                        cur.append(c); i += 1
                    rows.append(dict(zip(cols, vals)))
                    while i < n and s[i] in ' \n\r\t': i += 1
                    if s[i] == ',': i += 1; continue
                    if s[i] == ';': break
                else:
                    i += 1
        out[t] = rows
    return out

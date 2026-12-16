"""Promedios por configuración y por consulta a partir de results.jsonl."""
import json, sys
sys.stdout.reconfigure(encoding='utf-8')
rows = [json.loads(l) for l in open(sys.argv[1] if len(sys.argv) > 1 else 'results.jsonl', encoding='utf-8')]
keys = ['cost_usd', 'context_tokens', 'output_tokens', 'turns', 'tool_result_chars']
def avg(rs): return {k: sum(r[k] for r in rs) / len(rs) for k in keys}
print('config  consulta  ' + '  '.join(keys))
for q in sorted({r['q'] for r in rows}) + ['todas']:
    for c in ('MCP', 'SKILL'):
        rs = [r for r in rows if r['cfg'] == c and (q == 'todas' or r['q'] == q)]
        if rs:
            a = avg(rs)
            print(f"{c:6}  {q:8}  " + '  '.join(f"{a[k]:.3f}" if k == 'cost_usd' else f"{a[k]:.0f}" for k in keys))

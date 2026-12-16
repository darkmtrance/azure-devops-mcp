"""Extrae métricas de un registro `claude -p --output-format stream-json --verbose`.
Uso: python metrics.py <registro.jsonl> <config> <consulta> <ejecución>  → una línea JSON."""
import json, sys
sys.stdout.reconfigure(encoding='utf-8')
calls, tool_chars, result = [], 0, None
for line in open(sys.argv[1], encoding='utf-8'):
    try:
        e = json.loads(line)
    except ValueError:
        continue
    if e.get('type') == 'assistant':
        calls += [c['name'].replace('mcp__ado__', '') for c in e['message'].get('content', []) if c.get('type') == 'tool_use']
    elif e.get('type') == 'user':
        for c in e.get('message', {}).get('content') or []:
            if isinstance(c, dict) and c.get('type') == 'tool_result':
                body = c.get('content')
                tool_chars += len(body if isinstance(body, str) else ''.join(x.get('text', '') for x in body or [] if isinstance(x, dict)))
    elif e.get('type') == 'result':
        result = e
u = result['usage']
print(json.dumps({'cfg': sys.argv[2], 'q': sys.argv[3], 'run': sys.argv[4],
                  'context_tokens': u.get('input_tokens', 0) + u.get('cache_creation_input_tokens', 0) + u.get('cache_read_input_tokens', 0),
                  'output_tokens': u.get('output_tokens', 0), 'cost_usd': result.get('total_cost_usd'),
                  'turns': result.get('num_turns'), 'tool_result_chars': tool_chars, 'tools': calls,
                  'ok': not result.get('is_error')}, ensure_ascii=False))

"""ado-board: consultas compactas de solo lectura a Azure Boards (API REST 7.1).

Organización (la primera que exista):
  1. --org mi-org
  2. variable de entorno ADO_ORG
  3. valor por defecto de Azure CLI: az devops configure --defaults organization=https://dev.azure.com/mi-org
Autenticación:
  ADO_PAT (scope "Work Items: Read") si existe; si no, el token de la sesión de Azure CLI (`az login`).
"""
import argparse, base64, html, json, os, re, shutil, subprocess, sys, urllib.error, urllib.parse, urllib.request

sys.stdout.reconfigure(encoding='utf-8')
ADO_RESOURCE = '499b84ac-1321-427f-aa17-267ca6975798'  # ID de recurso de Azure DevOps en Entra ID
_auth_header = None
_org = None
_org_arg = None


def fail(msg):
    print(f'ERROR: {msg}')
    sys.exit(1)


def az_cli():
    return shutil.which('az') or shutil.which('az.cmd')


def org_from_az_defaults():
    az = az_cli()
    if not az:
        return ''
    r = subprocess.run([az, 'devops', 'configure', '--list'], capture_output=True, text=True)
    m = re.search(r'^\s*organization\s*=\s*(\S+)', r.stdout or '', re.M)
    return m.group(1) if m else ''


def org_url():
    global _org
    if not _org:
        org = (_org_arg or os.environ.get('ADO_ORG', '') or org_from_az_defaults()).strip().strip('/')
        if not org:
            fail('no sé qué organización usar. Pasa --org <nombre>, define ADO_ORG, o ejecuta una vez: '
                 'az devops configure --defaults organization=https://dev.azure.com/<nombre>')
        _org = org.rsplit('/', 1)[-1]
    return f'https://dev.azure.com/{_org}'


def auth_header():
    global _auth_header
    if _auth_header:
        return _auth_header
    if os.environ.get('ADO_PAT'):
        _auth_header = 'Basic ' + base64.b64encode(f":{os.environ['ADO_PAT']}".encode()).decode()
        return _auth_header
    az = az_cli()
    if not az:
        fail('no hay ADO_PAT ni Azure CLI instalada. Define ADO_PAT o instala Azure CLI y ejecuta `az login`.')
    r = subprocess.run([az, 'account', 'get-access-token', '--resource', ADO_RESOURCE, '--query', 'accessToken', '-o', 'tsv'],
                       capture_output=True, text=True)
    if r.returncode != 0 or not r.stdout.strip():
        fail('la sesión de Azure CLI no es válida o caducó. Ejecuta `az login --allow-no-subscriptions` (o define ADO_PAT).')
    _auth_header = 'Bearer ' + r.stdout.strip()
    return _auth_header


def api(path, body=None):
    req = urllib.request.Request(org_url() + path, data=json.dumps(body).encode() if body else None,
                                 headers={'Authorization': auth_header(), 'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            if 'json' not in resp.headers.get('Content-Type', ''):
                fail('Azure DevOps no devolvió JSON (¿credenciales sin acceso a esta organización?).')
            return json.load(resp)
    except urllib.error.HTTPError as e:
        try:
            detail = json.load(e).get('message', '')
        except Exception:
            detail = ''
        hint = {401: 'credenciales inválidas o caducadas', 403: 'sin permisos', 404: 'organización, proyecto o equipo no encontrado'}.get(e.code, '')
        fail(f'HTTP {e.code} {hint}. {detail}'.strip())
    except urllib.error.URLError as e:
        fail(f'no se pudo conectar con {org_url()}: {e.reason}')


def q(s):
    return urllib.parse.quote(s, safe='')


def wiql(project, query):
    return [w['id'] for w in api(f'/{q(project)}/_apis/wit/wiql?api-version=7.1', {'query': query}).get('workItems', [])]


def items(ids, relations=False):
    out = []
    for i in range(0, len(ids), 200):
        chunk = ','.join(map(str, ids[i:i + 200]))
        out += api(f'/_apis/wit/workitems?ids={chunk}&api-version=7.1' + ('&$expand=relations' if relations else ''))['value']
    return out


def text(v):
    return re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', v or ''))).strip()


def who(f):
    return (f.get('System.AssignedTo') or {}).get('displayName', '-')


def linked(w, rel):
    return [int(r['url'].rsplit('/', 1)[1]) for r in w.get('relations') or [] if r['rel'] == rel]


def children(w):
    return linked(w, 'System.LinkTypes.Hierarchy-Forward')


def parent(w):
    p = linked(w, 'System.LinkTypes.Hierarchy-Reverse')
    return p[0] if p else None


def esc(s):
    return s.replace("'", "''")


def cmd_sprints(a):
    team = a.team or f'{a.project} Team'
    for it in api(f'/{q(a.project)}/{q(team)}/_apis/work/teamsettings/iterations?api-version=7.1')['value']:
        at = it.get('attributes', {})
        print(f"{it['name']}\t{(at.get('startDate') or '')[:10]}\t{(at.get('finishDate') or '')[:10]}\t{at.get('timeFrame', '')}")


def cmd_stories(a):
    cond = [f"[System.TeamProject] = '{esc(a.project)}'", "[System.WorkItemType] = 'User Story'"]
    if a.sprint:
        cond.append(f"[System.IterationPath] UNDER '{esc(a.project)}\\{esc(a.sprint)}'")
    if a.state:
        cond.append(f"[System.State] = '{esc(a.state)}'")
    ws = items(wiql(a.project, 'SELECT [System.Id] FROM WorkItems WHERE ' + ' AND '.join(cond) + ' ORDER BY [System.Id]'), True)
    if not ws:
        print('(sin resultados)')
        return
    kid_ids = sorted({k for w in ws for k in children(w)})
    states = {t['id']: t['fields']['System.State'] for t in items(kid_ids)} if kid_ids else {}
    print('id\testado\ttasks\tasignado\ttítulo')
    for w in ws:
        k, f = children(w), w['fields']
        print(f"{w['id']}\t{f['System.State']}\t{sum(states.get(x) == 'Closed' for x in k)}/{len(k)}\t{who(f)}\t{f['System.Title']}")


def cmd_story(a):
    for w in items(a.ids, True):
        f, k = w['fields'], children(w)
        print(f"#{w['id']} {f['System.Title']} ({f['System.WorkItemType']})")
        print(f"  estado: {f['System.State']} | sprint: {f['System.IterationPath'].split(chr(92))[-1]} | asignado: {who(f)} | padre: {parent(w) or '-'}")
        print(f"  descripción: {text(f.get('System.Description')) or '-'}")
        print(f"  criterios: {text(f.get('Microsoft.VSTS.Common.AcceptanceCriteria')) or '-'}")
        for t in items(k) if k else []:
            print(f"  hijo #{t['id']} [{t['fields']['System.State']}] {t['fields']['System.Title']}")


def cmd_wiql(a):
    ids = wiql(a.project, a.query)
    if not ids:
        print('(sin resultados)')
        return
    for w in items(ids[:200]):
        f = w['fields']
        print(f"{w['id']}\t{f['System.WorkItemType']}\t{f['System.State']}\t{f['System.Title']}")
    if len(ids) > 200:
        print(f'... {len(ids) - 200} más (afina la consulta)')


def main():
    global _org_arg
    p = argparse.ArgumentParser(description='Consultas compactas de solo lectura a Azure Boards.')
    p.add_argument('--org', help='organización (si no, ADO_ORG o el valor por defecto de az devops configure)')
    s = p.add_subparsers(dest='cmd', required=True)
    x = s.add_parser('sprints', help='sprints del equipo'); x.add_argument('--project', required=True); x.add_argument('--team'); x.set_defaults(fn=cmd_sprints)
    x = s.add_parser('stories', help='User Stories con conteo de Tasks'); x.add_argument('--project', required=True); x.add_argument('--sprint'); x.add_argument('--state'); x.set_defaults(fn=cmd_stories)
    x = s.add_parser('story', help='detalle de uno o varios work items'); x.add_argument('ids', type=int, nargs='+'); x.add_argument('--project', required=True); x.set_defaults(fn=cmd_story)
    x = s.add_parser('wiql', help='consulta WIQL libre'); x.add_argument('query'); x.add_argument('--project', required=True); x.set_defaults(fn=cmd_wiql)
    a = p.parse_args()
    _org_arg = a.org
    a.fn(a)


if __name__ == '__main__':
    main()

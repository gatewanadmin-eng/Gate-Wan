import os, base64, json, urllib.request, urllib.error

token = os.environ.get('GITHUB_TOKEN')
repo = os.environ.get('GITHUB_REPOSITORY', 'gatewanadmin-eng/Gate-Wan')
branch = 'debug-logs'

def api(method, path, data=None):
    url = 'https://api.github.com' + path
    body = json.dumps(data).encode() if data else None
    req = urllib.request.Request(url, data=body, method=method)
    req.add_header('Authorization', 'token ' + token)
    req.add_header('Accept', 'application/vnd.github+json')
    if data:
        req.add_header('Content-Type', 'application/json')
    try:
        with urllib.request.urlopen(req) as r:
            return json.loads(r.read())
    except urllib.error.HTTPError as e:
        try:
            return json.loads(e.read())
        except Exception:
            return {'error': str(e)}

content = open('build.log').read()
encoded = base64.b64encode(content.encode('utf-8', 'replace')).decode()

# Ensure branch exists
main = api('GET', '/repos/%s/git/ref/heads/main' % repo)
sha = main.get('object', {}).get('sha')
if sha:
    try:
        api('POST', '/repos/%s/git/refs' % repo, {'ref': 'refs/heads/' + branch, 'sha': sha})
    except Exception:
        pass

file_path = 'build.log'
try:
    existing = api('GET', '/repos/%s/contents/%s?ref=%s' % (repo, file_path, branch))
    file_sha = existing.get('sha')
except Exception:
    file_sha = None

data = {'message': 'ci: upload build log', 'content': encoded, 'branch': branch}
if file_sha:
    data['sha'] = file_sha
res = api('PUT', '/repos/%s/contents/%s' % (repo, file_path), data)
print('UPLOAD_RESULT:', json.dumps(res)[:500])
"
"""Compatibility checks of a KitchenOwl backend, run inside the backend container.

Usage: python - PHASE [ordering] < compat_test.py
  With "ordering" the new backend has the manual order but no selectable default list (upstream #1307).
  seed        old backend: create the test data (API, plus BULK households written directly) and a snapshot
  upgraded    new backend on the old data: data kept, requests of the old and the new app work
  second      newer backend after an "upgraded" run with "ordering" (staged upgrade)
  downgraded  old backend after the downgrade: data kept, requests of the new app fail cleanly
  reupgraded  new backend again: data kept, defaults restored
All data is generated: two accounts, two households with three interleaved lists each (with gaps from a deleted
list, items in a custom order, recently used items, locations, a second member), one household with only its default
list, and BULK further households. Row counts of the related tables must survive every step.
The snapshot lives in /data/compat-state.json. Exit code 1 if a check failed.
"""
import json
import os
import sys
import urllib.error
import urllib.request

STATE = os.getenv('COMPAT_STATE', '/data/compat-state.json')
USER = {'username': 'compat', 'password': 'compat-test-only'}
HAS_DEFAULT = sys.argv[2:] != ['ordering']
BULK = 500
TABLES = ('household', 'household_member', 'item', 'shoppinglist', 'shoppinglist_items', 'shoppinglist_location',
          'history')
failed = []


def call(method, path, body=None, token=None):
    headers = {'Content-Type': 'application/json'}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(os.getenv('COMPAT_URL', 'http://127.0.0.1:8080') + '/api' + path, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return r.status, json.loads(r.read() or b'null')
    except urllib.error.HTTPError as e:
        return e.code, None


def ok(method, path, body=None, token=None):
    status, res = call(method, path, body, token)
    if status != 200:
        sys.exit(f'  FAIL {method} {path}: HTTP {status}')
    return res


def check(name, condition):
    print(f'  {"ok  " if condition else "FAIL"} {name}', flush=True)
    if not condition:
        failed.append(name)


def missing(old, new, path=''):
    """Paths of old values that are gone or changed in new; new keys are allowed."""
    if isinstance(old, dict) and isinstance(new, dict):
        return [m for k, v in old.items() if k not in ('updated_at', 'last_seen')
                for m in (missing(v, new[k], f'{path}.{k}') if k in new else [f'{path}.{k}'])]
    if isinstance(old, list) and isinstance(new, list):
        if all(isinstance(e, dict) and 'id' in e for e in old + new):
            by_id = {e['id']: e for e in new}
            return [m for e in old
                    for m in (missing(e, by_id[e['id']], f'{path}[{e["id"]}]') if e['id'] in by_id
                              else [f'{path}[{e["id"]}]'])]
        if len(old) == len(new):
            return [m for i, (a, b) in enumerate(zip(old, new)) for m in missing(a, b, f'{path}[{i}]')]
    return [] if old == new else [path]


def lists(token, household):
    return ok('GET', f'/household/{household}/shoppinglist', token=token)


def default_id(token, household):
    return ok('GET', f'/household/{household}', token=token)['default_shopping_list']['id']


def old_app_requests(token, household):
    created = ok('POST', f'/household/{household}/shoppinglist', {'name': 'Old app list'}, token)
    ok('POST', f'/shoppinglist/{created["id"]}/add-item-by-name', {'name': 'Salt', 'description': '1'}, token)
    check('old app: create a list and add an item', any(
        e['id'] == created['id'] and e['items'] for e in lists(token, household)))
    check('old app: delete a non-default list', call('DELETE', f'/shoppinglist/{created["id"]}', token=token)[0] == 200)


def database(sql):
    """Read the backend's database directly, for checks the API cannot answer"""
    from app import app, db
    from sqlalchemy import text
    with app.app_context():
        return db.session.execute(text(sql)).scalar()


def counts():
    return {table: database(f'SELECT count(*) FROM {table}') for table in TABLES}


def bulk_and_item_order():
    from app import app, db
    from app.models import Household, Item, Shoppinglist
    with app.app_context():
        for position, item in enumerate(Item.query.order_by(Item.id.desc()).all(), 1):
            item.ordering = position
        for number in range(BULK):
            household = Household(name=f'Bulk {number}')
            db.session.add(household)
            db.session.flush()
            for name in ('Default', 'B', 'C'):
                db.session.add(Shoppinglist(name=name, household_id=household.id))
        db.session.commit()


def compare_snapshot(home, token):
    diff = missing(home['lists'], lists(token, home['id']))
    check('old data: lists and items unchanged' + (f' (differs: {diff[:5]})' if diff else ''), not diff)


def seed():
    token = ok('POST', '/onboarding', USER | {'name': 'Compat'})['access_token']
    ok('POST', '/user/new', {'name': 'Second member', 'username': 'compat2', 'password': USER['password']}, token)
    member = next(u['id'] for u in ok('GET', '/user/all', token=token) if u['username'] == 'compat2')
    households = [ok('POST', '/household', {'name': name}, token)['id']
                  for name in ('Compat home', 'Compat cabin', 'Compat single')]
    ok('PUT', f'/household/{households[0]}/member/{member}', {}, token)
    temporary = [ok('POST', f'/household/{h}/shoppinglist', {'name': 'Temp'}, token)['id'] for h in households[:2]]
    for name in ('Second', 'Third'):
        for household in households[:2]:
            ok('POST', f'/household/{household}/shoppinglist', {'name': name, 'locations': [
                {'name': f'Shop {name}', 'latitude': 52.5, 'longitude': 13.4, 'radius': 150}]}, token)
    for list_id in temporary:
        ok('DELETE', f'/shoppinglist/{list_id}', token=token)
    for household in households:
        for entry in lists(token, household):
            for item in ('Milk', 'Bread', 'Eggs'):
                ok('POST', f'/shoppinglist/{entry["id"]}/add-item-by-name',
                   {'name': item, 'description': entry['name']}, token)
            eggs = next(i['id'] for i in ok('GET', f'/shoppinglist/{entry["id"]}/items', token=token)
                        if i['name'] == 'Eggs')
            ok('DELETE', f'/shoppinglist/{entry["id"]}/item', {'item_id': eggs}, token)
    bulk_and_item_order()
    homes = [{'id': h, 'info': ok('GET', f'/household/{h}', token=token), 'lists': lists(token, h),
              'default': default_id(token, h)} for h in households]
    save({'homes': homes, 'counts': counts()})
    check('test data: lists, items, recent items, locations and members as planned',
          [len(h['lists']) for h in homes] == [3, 3, 1]
          and all(len(e['items']) == 2 for h in homes for e in h['lists'])
          and all(any(e['recentItems'] for e in h['lists']) for h in homes)
          and sum(len(e['locations']) for h in homes for e in h['lists']) == 4
          and len(homes[0]['info']['member']) == 2)
    check(f'test data: {BULK} bulk households', database('SELECT count(*) FROM household') == BULK + 3)


def save(state):
    with open(STATE, 'w', encoding='utf-8') as f:
        json.dump(state, f)


def check_home(phase, home, token):
    household = home['id']
    compare_snapshot(home, token)
    diff = missing(home['info'], ok('GET', f'/household/{household}', token=token))
    check('old data: household and members unchanged' + (f' (differs: {diff[:5]})' if diff else ''), not diff)
    check('old data: same default list', default_id(token, household) == home['default'])
    current = lists(token, household)
    ids = [e['id'] for e in current]
    if phase == 'second':
        wanted = [e['id'] for e in home['lists']][::-1]
        check('staged upgrade: manual order of the first upgrade kept', ids[:len(wanted)] == wanted)
    if phase in ('upgraded', 'second', 'reupgraded'):
        if HAS_DEFAULT:
            check('new fields: exactly the old default is flagged',
                  [e['id'] for e in current if e.get('is_default')] == [home['default']])
        check('new fields: ordering on every list', all('ordering' in e for e in current))
    if phase == 'upgraded':
        old_app_requests(token, household)
        wanted = [e['id'] for e in home['lists']][::-1]
        check('new app: reorder', call('POST', f'/household/{household}/shoppinglist/reorder',
                                       {'ids': wanted}, token)[0] == 200
              and [e['id'] for e in lists(token, household)] == wanted)
        if HAS_DEFAULT:
            check('new app: set default', call('POST', f'/shoppinglist/{wanted[0]}/default', {}, token)[0] == 200
                  and default_id(token, household) == wanted[0])
            check('old app: sees the new default and cannot delete it',
                  call('DELETE', f'/shoppinglist/{wanted[0]}', token=token)[0] != 200)
        else:
            check('reorder leaves the default list', default_id(token, household) == home['default'])
        ok('POST', f'/household/{household}/shoppinglist', {'name': 'Created on new'}, token)
    if phase == 'downgraded':
        check('after downgrade: list created on the new backend kept',
              'Created on new' in [e['name'] for e in current])
        check('new app on old backend: no new fields', not any('is_default' in e or 'ordering' in e for e in current))
        check('new app on old backend: reorder rejected', call(
            'POST', f'/household/{household}/shoppinglist/reorder', {'ids': ids}, token)[0] in (404, 405))
        check('new app on old backend: set default rejected', call(
            'POST', f'/shoppinglist/{ids[0]}/default', {}, token)[0] in (404, 405))
        old_app_requests(token, household)


def main(phase):
    if phase == 'seed':
        seed()
        return
    with open(STATE, encoding='utf-8') as f:
        state = json.load(f)
    now = counts()
    changed = {t: (state['counts'][t], now[t]) for t in TABLES if state['counts'][t] != now[t]}
    check('row counts of all related tables unchanged' + (f' (differs: {changed})' if changed else ''), not changed)
    if phase != 'downgraded' and HAS_DEFAULT:
        check('every household: exactly its lowest list ID is the default', database(
            'SELECT count(*) FROM (SELECT min(id) AS lowest, min(CASE WHEN is_default THEN id END) AS flagged, '
            'sum(CASE WHEN is_default THEN 1 ELSE 0 END) AS flags FROM shoppinglist GROUP BY household_id) AS t '
            'WHERE flags != 1 OR flagged != lowest') == 0)
    token = ok('POST', '/auth', USER)['access_token']
    for home in state['homes']:
        print(f'  household {home["id"]}')
        check_home(phase, home, token)
    save(state | {'counts': counts()})


main(sys.argv[1])
sys.exit(1 if failed else 0)

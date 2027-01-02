import pytest

from app.models import Category, Household, Item


def _call(client, name, arguments):
    res = client.post(
        '/mcp',
        json={
            'jsonrpc': '2.0',
            'id': 1,
            'method': 'tools/call',
            'params': {'name': name, 'arguments': arguments},
        },
    )
    assert res.status_code == 200
    return res.get_json()


def _result(body):
    assert 'error' not in body, body
    return body['result']['structuredContent']


@pytest.fixture
def sorted_items(user_client_with_household, household_id):
    """Five items, two of them in the category Dairy"""
    dairy = Category.create_by_name(household_id, 'Dairy')
    items = [Item.create_by_name(household_id, f'item {i}') for i in range(5)]
    for item in items[:2]:
        item.category_id = dairy.id
        item.save()
    return {'dairy': dairy.id, 'ids': [i.id for i in items]}


def test_mcp_list_items_pages(user_client_with_household, household_id, sorted_items):
    client = user_client_with_household
    first = _result(
        _call(client, 'list_items', {'household_id': household_id, 'limit': 3})
    )
    assert first['total'] == 5
    assert first['next_offset'] == 3
    assert [i['name'] for i in first['items']] == ['item 0', 'item 1', 'item 2']

    rest = _result(
        _call(
            client,
            'list_items',
            {'household_id': household_id, 'limit': 3, 'offset': 3},
        )
    )
    assert [i['name'] for i in rest['items']] == ['item 3', 'item 4']
    assert rest['next_offset'] is None


def test_mcp_list_items_filters_by_category(
    user_client_with_household, household_id, sorted_items
):
    client = user_client_with_household
    without = _result(
        _call(client, 'list_items', {'household_id': household_id, 'uncategorized': True})
    )
    assert [i['id'] for i in without['items']] == sorted_items['ids'][2:]
    assert all(i['category_id'] is None for i in without['items'])

    dairy = _result(
        _call(
            client,
            'list_items',
            {'household_id': household_id, 'category_id': sorted_items['dairy']},
        )
    )
    assert [i['id'] for i in dairy['items']] == sorted_items['ids'][:2]
    assert dairy['items'][0]['category']['name'] == 'Dairy'


def test_mcp_list_items_keeps_the_default_page(user_client_with_household, household_id):
    for i in range(105):
        Item(name=f'bulk {i:03}', household_id=household_id).save()
    result = _result(
        _call(user_client_with_household, 'list_items', {'household_id': household_id})
    )
    assert len(result['items']) == 100
    assert result['total'] == 105
    assert result['next_offset'] == 100


@pytest.mark.parametrize('arguments', [{'offset': -1}, {'limit': 0}, {'limit': 501}])
def test_mcp_list_items_rejects_invalid_pages(
    user_client_with_household, household_id, arguments
):
    body = _call(
        user_client_with_household,
        'list_items',
        {'household_id': household_id} | arguments,
    )
    assert body['error']['code'] == -32000


@pytest.fixture
def foreign_household():
    household = Household(name='Other household').save()
    category = Category.create_by_name(household.id, 'Foreign category')
    item = Item.create_by_name(household.id, 'foreign item')
    return {'id': household.id, 'category_id': category.id, 'item_id': item.id}


def test_mcp_set_items_category_sets_and_removes(
    user_client_with_household, household_id, sorted_items
):
    client = user_client_with_household
    fruit = Category.create_by_name(household_id, 'Fruit').id
    ids = sorted_items['ids'][1:4]

    result = _result(
        _call(client, 'set_items_category', {'item_ids': ids, 'category_id': fruit})
    )
    assert result['updated'] is True
    assert sorted(i['id'] for i in result['items']) == sorted(ids)
    assert all(Item.find_by_id(i).category_id == fruit for i in ids)
    assert Item.find_by_id(sorted_items['ids'][0]).category_id == sorted_items['dairy']

    _result(_call(client, 'set_items_category', {'item_ids': ids, 'category_id': None}))
    assert all(Item.find_by_id(i).category_id is None for i in ids)


def test_mcp_set_items_category_changes_nothing_on_unknown_items(
    user_client_with_household, sorted_items
):
    ids = sorted_items['ids']
    result = _result(
        _call(
            user_client_with_household,
            'set_items_category',
            {'item_ids': ids + [999999], 'category_id': None},
        )
    )
    assert result == {
        'updated': False,
        'reason': 'item_not_found',
        'item_ids': [999999],
    }
    assert Item.find_by_id(ids[0]).category_id == sorted_items['dairy']


def test_mcp_set_items_category_rejects_foreign_items_and_categories(
    user_client_with_household, sorted_items, foreign_household
):
    client = user_client_with_household
    ids = sorted_items['ids']

    body = _call(
        client,
        'set_items_category',
        {'item_ids': ids, 'category_id': foreign_household['category_id']},
    )
    assert body['error']['code'] == -32000
    assert Item.find_by_id(ids[3]).category_id is None

    body = _call(
        client,
        'set_items_category',
        {'item_ids': [ids[3], foreign_household['item_id']], 'category_id': None},
    )
    assert body['error']['code'] == -32000
    assert 'not found' in body['error']['message']


@pytest.mark.parametrize('count', [0, 201])
def test_mcp_set_items_category_limits_the_batch(user_client_with_household, count):
    body = _call(
        user_client_with_household,
        'set_items_category',
        {'item_ids': list(range(1, count + 1)), 'category_id': None},
    )
    assert body['error']['code'] == -32000


def test_mcp_delete_item(user_client_with_household, shoppinglist_id, item_id, item_name):
    client = user_client_with_household
    result = _result(_call(client, 'delete_item', {'item_id': item_id}))
    assert result == {'deleted': True, 'id': item_id, 'name': item_name}
    assert Item.find_by_id(item_id) is None
    assert client.get(f'/api/shoppinglist/{shoppinglist_id}/items').get_json() == []


def test_mcp_delete_item_rejects_foreign_items(
    user_client_with_household, foreign_household
):
    body = _call(
        user_client_with_household,
        'delete_item',
        {'item_id': foreign_household['item_id']},
    )
    assert body['error']['code'] == -32000
    assert Item.find_by_id(foreign_household['item_id']) is not None

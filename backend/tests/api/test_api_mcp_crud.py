from unittest.mock import patch

import pytest

from app.models import (
    Category,
    Household,
    HouseholdMember,
    Item,
    Recipe,
    RecipeTombstone,
    Shoppinglist,
)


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
def foreign_household():
    household = Household(name='Other household').save()
    Shoppinglist(name='Default', household_id=household.id, is_default=True).save()
    category = Category.create_by_name(household.id, 'Foreign category')
    item = Item.create_by_name(household.id, 'foreign item')
    return {'id': household.id, 'category_id': category.id, 'item_id': item.id}


def _set_member_rights(household_id, admin, owner):
    member = HouseholdMember.find_by_household(household_id)[0]
    member.admin = admin
    member.owner = owner
    member.save()


def test_mcp_tools_list_contains_crud_tools(user_client_with_household):
    res = user_client_with_household.post(
        '/mcp', json={'jsonrpc': '2.0', 'id': 1, 'method': 'tools/list'}
    )
    names = {t['name'] for t in res.get_json()['result']['tools']}
    for entity, plural in (
        ('item', 'items'),
        ('category', 'categories'),
        ('household', 'households'),
        ('recipe', 'recipes'),
    ):
        assert {
            f'create_{entity}',
            f'update_{entity}',
            f'delete_{entity}',
            f'list_{plural}',
        } <= names
    assert {'get_item', 'get_household', 'get_recipe'} <= names


def test_mcp_create_and_get_item(user_client_with_household, household_id):
    client = user_client_with_household
    dairy = Category.create_by_name(household_id, 'Dairy').id

    created = _result(
        _call(
            client,
            'create_item',
            {'household_id': household_id, 'name': ' Oat milk ', 'category_name': 'dairy'},
        )
    )
    assert created['name'] == 'Oat milk'
    assert created['category_id'] == dairy
    assert created['default'] is False

    got = _result(_call(client, 'get_item', {'item_id': created['id']}))
    assert got['name'] == 'Oat milk'
    assert got['category']['name'] == 'Dairy'

    again = _result(
        _call(client, 'create_item', {'household_id': household_id, 'name': 'oat MILK'})
    )
    assert again == {
        'created': False,
        'reason': 'name_taken',
        'existing_item_id': created['id'],
    }


@pytest.mark.parametrize(
    'arguments,reason',
    [
        ({'name': ' '}, 'empty_name'),
        ({'name': 'x', 'category_name': 'nope'}, 'category_not_found'),
        ({'name': 'x', 'icon': 'no such icon'}, 'unknown_icon'),
    ],
)
def test_mcp_create_item_rejections(
    user_client_with_household, household_id, arguments, reason
):
    result = _result(
        _call(
            user_client_with_household,
            'create_item',
            {'household_id': household_id} | arguments,
        )
    )
    assert result['reason'] == reason
    assert Item.query.filter(Item.household_id == household_id).count() == 0


def test_mcp_item_tools_reject_other_households(
    user_client_with_household, household_id, foreign_household
):
    client = user_client_with_household
    for name, arguments in (
        ('get_item', {'item_id': foreign_household['item_id']}),
        ('create_item', {'household_id': foreign_household['id'], 'name': 'x'}),
        (
            'create_item',
            {
                'household_id': household_id,
                'name': 'x',
                'category_id': foreign_household['category_id'],
            },
        ),
    ):
        assert _call(client, name, arguments)['error']['code'] == -32000, name
    assert Item.find_by_name(household_id, 'x') is None


def test_mcp_update_category(user_client_with_household, household_id):
    client = user_client_with_household
    first = Category.create_by_name(household_id, 'First').id
    second = Category.create_by_name(household_id, 'Second').id

    result = _result(
        _call(
            client,
            'update_category',
            {'category_id': second, 'name': 'Renamed', 'ordering': 0},
        )
    )
    assert result['name'] == 'Renamed'
    assert result['ordering'] == 0
    assert [c.id for c in Category.all_by_ordering(household_id)] == [second, first]

    taken = _result(
        _call(client, 'update_category', {'category_id': second, 'name': 'first'})
    )
    assert taken['reason'] == 'name_taken'
    assert taken['existing_category_id'] == first

    body = _call(
        client,
        'update_category',
        {'category_id': second, 'name': 'Other', 'ordering': -1},
    )
    assert body['error']['code'] == -32000
    assert Category.find_by_id(second).name == 'Renamed'


def test_mcp_delete_category(user_client_with_household, household_id):
    category = Category.create_by_name(household_id, 'Bakery')
    item = Item(
        name='bread', household_id=household_id, category=category, default=True
    ).save(keepDefault=True)
    category_id, item_id = category.id, item.id

    result = _result(
        _call(user_client_with_household, 'delete_category', {'category_id': category_id})
    )
    assert result == {'deleted': True, 'id': category_id, 'name': 'Bakery'}
    assert Category.find_by_id(category_id) is None
    item = Item.find_by_id(item_id)
    assert item.category_id is None
    assert item.default is False


def test_mcp_category_tools_reject_other_households(
    user_client_with_household, foreign_household
):
    category_id = foreign_household['category_id']
    for name in ('update_category', 'delete_category'):
        body = _call(
            user_client_with_household,
            name,
            {'category_id': category_id, 'name': 'taken over'},
        )
        assert body['error']['code'] == -32000, name
    assert Category.find_by_id(category_id).name == 'Foreign category'


def test_mcp_create_get_and_update_household(user_client_with_household):
    client = user_client_with_household
    created = _result(
        _call(
            client,
            'create_household',
            {'name': 'Cabin', 'description': 'Summer', 'currency': 'EUR'},
        )
    )
    assert created['name'] == 'Cabin'
    assert created['description'] == 'Summer'
    assert created['link'] is None
    assert created['member'][0]['owner'] is True
    assert len(Household.find_by_id(created['id']).shoppinglists) == 2

    updated = _result(
        _call(
            client,
            'update_household',
            {'household_id': created['id'], 'name': 'Hut', 'planner_feature': False},
        )
    )
    assert updated['name'] == 'Hut'
    assert updated['currency'] == 'EUR'

    got = _result(_call(client, 'get_household', {'household_id': created['id']}))
    assert got['name'] == 'Hut'
    assert got['planner_feature'] is False


def test_mcp_household_language_is_set_once(user_client_with_household, household_id):
    client = user_client_with_household
    with patch('app.service.household.importLanguage'):
        unsupported = _result(
            _call(
                client,
                'update_household',
                {'household_id': household_id, 'language': 'xx'},
            )
        )
        assert unsupported['reason'] == 'unsupported_language'
        _result(
            _call(
                client,
                'update_household',
                {'household_id': household_id, 'language': 'en'},
            )
        )
        again = _result(
            _call(
                client,
                'update_household',
                {'household_id': household_id, 'language': 'de'},
            )
        )
    assert again['reason'] == 'language_already_set'
    assert Household.find_by_id(household_id).language == 'en'


def test_mcp_delete_household_needs_the_name(
    user_client_with_household, household_id, household_name
):
    client = user_client_with_household
    for arguments in ({}, {'confirm_name': household_name.upper()}):
        result = _result(
            _call(
                client,
                'delete_household',
                {'household_id': household_id} | arguments,
            )
        )
        assert result == {'deleted': False, 'reason': 'name_mismatch'}
    assert Household.find_by_id(household_id) is not None

    result = _result(
        _call(
            client,
            'delete_household',
            {'household_id': household_id, 'confirm_name': household_name},
        )
    )
    assert result == {'deleted': True, 'id': household_id, 'name': household_name}
    assert Household.find_by_id(household_id) is None


def test_mcp_household_changes_need_admin_rights(
    user_client_with_household, household_id, household_name
):
    _set_member_rights(household_id, admin=False, owner=False)
    client = user_client_with_household
    for name in ('update_household', 'delete_household'):
        body = _call(
            client,
            name,
            {
                'household_id': household_id,
                'name': 'taken over',
                'confirm_name': household_name,
            },
        )
        assert body['error']['code'] == -32000, name
    assert Household.find_by_id(household_id).name == household_name


def test_mcp_household_tools_reject_other_households(
    user_client_with_household, foreign_household
):
    client = user_client_with_household
    household_id = foreign_household['id']
    public = _result(_call(client, 'get_household', {'household_id': household_id}))
    assert 'member' not in public
    for name in ('update_household', 'delete_household'):
        body = _call(
            client,
            name,
            {
                'household_id': household_id,
                'name': 'taken over',
                'confirm_name': 'Other household',
            },
        )
        assert body['error']['code'] == -32000, name
    assert Household.find_by_id(household_id).name == 'Other household'


def test_mcp_delete_recipe_is_recorded_for_sync(
    user_client_with_household, household_id, recipe_with_items
):
    _result(
        _call(
            user_client_with_household,
            'delete_recipe',
            {'recipe_id': recipe_with_items},
        )
    )
    assert Recipe.find_by_id(recipe_with_items) is None
    tombstones = RecipeTombstone.query.filter(
        RecipeTombstone.household_id == household_id
    ).all()
    assert [t.recipe_id for t in tombstones] == [recipe_with_items]

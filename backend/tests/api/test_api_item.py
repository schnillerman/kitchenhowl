def test_change_only_the_category_of_an_item(user_client_with_household, household_id):
    client = user_client_with_household
    res = client.post(f'/api/household/{household_id}/category', json={'name': 'Frozen'})
    assert res.status_code == 200
    category_id = res.get_json()['id']
    res = client.post(
        f'/api/household/{household_id}/item', json={'name': 'Peas', 'icon': 'peas'}
    )
    assert res.status_code == 200
    item_id = res.get_json()['id']

    res = client.post(f'/api/item/{item_id}', json={'category': {'id': category_id}})
    assert res.status_code == 200
    assert res.get_json()['category']['id'] == category_id
    assert res.get_json()['name'] == 'Peas'
    assert res.get_json()['icon'] == 'peas'

    res = client.post(f'/api/item/{item_id}', json={'category': None})
    assert res.status_code == 200
    assert res.get_json().get('category') is None
    assert res.get_json()['name'] == 'Peas'

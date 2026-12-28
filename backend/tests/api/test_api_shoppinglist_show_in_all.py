import pytest


@pytest.fixture
def shared_list_id(user_client_with_household, household_id):
    return user_client_with_household.post(
        f"/api/household/{household_id}/shoppinglist", json={"name": "Everywhere"}
    ).get_json()["id"]


def _update(client, shoppinglist_id, **data):
    response = client.post(f"/api/shoppinglist/{shoppinglist_id}", json=data)
    assert response.status_code == 200
    return response.get_json()


def _lists(client, household_id):
    response = client.get(
        f"/api/household/{household_id}/shoppinglist", query_string={"recent_limit": 9}
    )
    assert response.status_code == 200
    return {e["id"]: e for e in response.get_json()}


def _add(client, shoppinglist_id, name):
    response = client.post(
        f"/api/shoppinglist/{shoppinglist_id}/add-item-by-name", json={"name": name}
    )
    assert response.status_code == 200
    return response.get_json()["id"]


def test_a_list_is_not_shown_in_all_lists_by_default(
    user_client_with_household, household_id, shoppinglist_id, shared_list_id
):
    lists = _lists(user_client_with_household, household_id)

    assert lists[shoppinglist_id]["show_in_all"] is False
    assert lists[shared_list_id]["show_in_all"] is False


def test_switch_show_in_all_on_and_off(
    user_client_with_household, household_id, shoppinglist_id, shared_list_id
):
    client = user_client_with_household

    assert _update(client, shared_list_id, show_in_all=True)["show_in_all"] is True
    lists = _lists(client, household_id)
    assert lists[shared_list_id]["show_in_all"] is True
    # the flag belongs to one list only
    assert lists[shoppinglist_id]["show_in_all"] is False

    # updates without the field keep it
    assert _update(client, shared_list_id, name="Anywhere")["show_in_all"] is True
    assert _update(client, shared_list_id, hidden_categories=[])["show_in_all"] is True

    assert _update(client, shared_list_id, show_in_all=False)["show_in_all"] is False


def test_only_one_list_is_shown_in_all_lists(
    user_client_with_household, household_id, shoppinglist_id, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)

    # switching it on for another list, here the default list, switches it
    # off for the first one
    assert _update(client, shoppinglist_id, show_in_all=True)["show_in_all"] is True
    lists = _lists(client, household_id)
    assert lists[shoppinglist_id]["show_in_all"] is True
    assert lists[shared_list_id]["show_in_all"] is False

    # switching it off leaves no list shown in all lists
    _update(client, shoppinglist_id, show_in_all=False)
    assert not any(e["show_in_all"] for e in _lists(client, household_id).values())


def test_the_single_shared_list_is_per_household(
    user_client_with_household, household_id, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)
    response = client.post("/api/household", json={"name": "Second home"})
    assert response.status_code == 200
    other = response.get_json()["id"]
    other_list = next(iter(_lists(client, other)))

    _update(client, other_list, show_in_all=True)

    assert _lists(client, household_id)[shared_list_id]["show_in_all"] is True
    assert _lists(client, other)[other_list]["show_in_all"] is True


def test_the_server_keeps_the_items_in_their_own_list(
    user_client_with_household, household_id, shoppinglist_id, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)
    milk = _add(client, shared_list_id, "Milk")
    bread = _add(client, shoppinglist_id, "Bread")

    # the apps show the items of the shared list in the other lists, the
    # server sends every list with its own items only
    lists = _lists(client, household_id)
    assert [e["id"] for e in lists[shared_list_id]["items"]] == [milk]
    assert [e["id"] for e in lists[shoppinglist_id]["items"]] == [bread]


def test_checking_off_a_shared_item_moves_it_to_the_recent_items_of_the_shared_list(
    user_client_with_household, household_id, shoppinglist_id, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)
    milk = _add(client, shared_list_id, "Milk")

    # an app checks it off in another list: it removes it from the shared list
    response = client.delete(
        f"/api/shoppinglist/{shared_list_id}/item", json={"item_id": milk}
    )
    assert response.status_code == 200

    lists = _lists(client, household_id)
    assert lists[shared_list_id]["items"] == []
    assert [e["id"] for e in lists[shared_list_id]["recentItems"]] == [milk]
    assert lists[shoppinglist_id]["recentItems"] == []


def test_an_item_can_be_on_the_shared_list_and_on_another_list(
    user_client_with_household, household_id, shoppinglist_id, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)
    milk = _add(client, shared_list_id, "Milk")
    assert _add(client, shoppinglist_id, "Milk") == milk

    response = client.delete(
        f"/api/shoppinglist/{shoppinglist_id}/item", json={"item_id": milk}
    )
    assert response.status_code == 200

    # each entry is checked off on its own
    lists = _lists(client, household_id)
    assert lists[shoppinglist_id]["items"] == []
    assert [e["id"] for e in lists[shared_list_id]["items"]] == [milk]


def test_a_wrong_value_is_rejected(user_client_with_household, shared_list_id):
    response = user_client_with_household.post(
        f"/api/shoppinglist/{shared_list_id}", json={"show_in_all": "sometimes"}
    )

    assert response.status_code == 400


# Old clients (the upstream app v0.9.1, the official iOS app and KitchenHowl apps
# before #266) do not know the flag: they never send it and see a normal list.


def test_old_client_update_keeps_show_in_all(
    user_client_with_household, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)

    # payload of ShoppingList.toJsonWithLocations() in the upstream app v0.9.1
    response = client.post(
        f"/api/shoppinglist/{shared_list_id}",
        json={
            "name": "Drugstore items",
            "locations": [
                {"name": "Store", "latitude": 48.1, "longitude": 11.5, "radius": 150}
            ],
        },
    )
    assert response.status_code == 200
    assert response.get_json()["show_in_all"] is True
    # payload of ShoppingList.toJson()
    assert _update(client, shared_list_id, name="Drugstore")["show_in_all"] is True


def test_old_client_list_actions_keep_the_shared_list(
    user_client_with_household, household_id, shoppinglist_id, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)
    third = client.post(
        f"/api/household/{household_id}/shoppinglist", json={"name": "Third"}
    ).get_json()["id"]

    def shared():
        return [i for i, e in _lists(client, household_id).items() if e["show_in_all"]]

    # rename another list and the shared one, as the upstream app v0.9.1 does
    _update(client, shoppinglist_id, name="Groceries")
    _update(client, shared_list_id, name="Drugstore")
    assert shared() == [shared_list_id]
    # reorder all lists
    response = client.post(
        f"/api/household/{household_id}/shoppinglist/reorder",
        json={"ids": [third, shared_list_id, shoppinglist_id]},
    )
    assert response.status_code == 200
    assert shared() == [shared_list_id]
    # make the shared list the default and back
    for list_id in (shared_list_id, shoppinglist_id):
        response = client.post(f"/api/shoppinglist/{list_id}/default")
        assert response.status_code == 200
        assert shared() == [shared_list_id]
    # delete another list
    assert client.delete(f"/api/shoppinglist/{third}").status_code == 200
    assert shared() == [shared_list_id]


def test_two_clients_switching_different_lists_leave_the_last_one(
    user_client_with_household, household_id, shoppinglist_id, shared_list_id
):
    client = user_client_with_household
    # both clients still show no shared list and switch on a different one
    _update(client, shared_list_id, show_in_all=True)
    _update(client, shoppinglist_id, show_in_all=True)

    shown = [i for i, e in _lists(client, household_id).items() if e["show_in_all"]]
    assert shown == [shoppinglist_id]


def test_old_client_can_still_delete_a_shared_list(
    user_client_with_household, household_id, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)
    _add(client, shared_list_id, "Milk")

    assert client.delete(f"/api/shoppinglist/{shared_list_id}").status_code == 200
    assert shared_list_id not in _lists(client, household_id)


def _import(client, household_id, data):
    response = client.post(f"/api/household/{household_id}/import", json=data)
    assert response.status_code == 200


def _shown_in_all(client, household_id):
    return sorted(
        e["name"] for e in _lists(client, household_id).values() if e["show_in_all"]
    )


def test_export_holds_the_shared_lists(
    user_client_with_household, household_id, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)

    export = client.get(f"/api/household/{household_id}/export").get_json()

    assert export["shoppinglists_shown_in_all"] == ["Everywhere"]
    # a field of its own, which older servers skip; the list names keep their shape
    assert all(isinstance(name, str) for name in export["shoppinglists"])


def test_export_round_trip_keeps_the_shared_lists(
    user_client_with_household, household_id, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)
    export = client.get(f"/api/household/{household_id}/export").get_json()

    response = client.post("/api/household", json={"name": "Moved"})
    assert response.status_code == 200
    target = response.get_json()["id"]
    _import(client, target, export)

    assert _shown_in_all(client, target) == ["Everywhere"]


def test_import_shows_at_most_one_list_in_all_lists(
    user_client_with_household, household_id, shoppinglist_id, shared_list_id
):
    client = user_client_with_household
    default_name = _lists(client, household_id)[shoppinglist_id]["name"]
    _update(client, shoppinglist_id, show_in_all=True)

    # a file naming several lists: the first one the household has wins and
    # replaces the list shown so far
    _import(
        client,
        household_id,
        {"shoppinglists_shown_in_all": ["Missing", "Everywhere", default_name]},
    )

    assert _shown_in_all(client, household_id) == ["Everywhere"]

    # a file without a known list changes nothing
    _import(client, household_id, {"shoppinglists_shown_in_all": ["Missing"]})
    assert _shown_in_all(client, household_id) == ["Everywhere"]


def test_file_without_shared_lists_keeps_them(
    user_client_with_household, household_id, shared_list_id
):
    client = user_client_with_household
    _update(client, shared_list_id, show_in_all=True)

    # an export of an older server, or re-sent by an older app
    _import(client, household_id, {"shoppinglists": ["Everywhere", "Weekly"]})

    assert _shown_in_all(client, household_id) == ["Everywhere"]

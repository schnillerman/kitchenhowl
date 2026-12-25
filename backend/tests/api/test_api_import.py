from app.models import Item


def _import_item(client, household_id, item):
    response = client.post(
        f"/api/household/{household_id}/import", json={"items": [item]}
    )
    assert response.status_code == 200


def test_import_applies_the_category_of_the_file_to_existing_items(
    user_client_with_household, household_id
):
    client = user_client_with_household
    _import_item(client, household_id, {"name": "Milk", "category": "Fridge"})

    _import_item(client, household_id, {"name": "Milk", "category": "Dairy"})

    assert Item.find_by_name(household_id, "Milk").category.name == "Dairy"


def test_import_without_category_keeps_the_category_of_an_item(
    user_client_with_household, household_id
):
    client = user_client_with_household
    _import_item(client, household_id, {"name": "Milk", "category": "Dairy"})

    _import_item(client, household_id, {"name": "Milk"})

    assert Item.find_by_name(household_id, "Milk").category.name == "Dairy"

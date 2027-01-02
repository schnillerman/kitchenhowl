from app import db
from app.models import File, Household, Recipe


def _user_id(client) -> int:
    return client.get("/api/user").get_json()["id"]


def test_delete_household_leaves_no_data(
    user_client_with_household,
    household_id,
    shoppinglist_id_with_item,
    item_id,
    planned_recipe,
):
    client = user_client_with_household
    user_id = _user_id(client)
    # Shopping list history
    response = client.delete(
        f"/api/shoppinglist/{shoppinglist_id_with_item}/item",
        json={"item_id": item_id},
    )
    assert response.status_code == 200
    response = client.post(
        f"/api/household/{household_id}/expense/categories", json={"name": "c", "color": 1}
    )
    assert response.status_code == 200
    response = client.post(
        f"/api/household/{household_id}/expense",
        json={
            "name": "expense",
            "amount": 10,
            "category": response.get_json()["id"],
            "paid_by": {"id": user_id},
            "paid_for": [{"id": user_id}],
        },
    )
    assert response.status_code == 200
    response = client.post(
        f"/api/household/{household_id}/recipe",
        json={"name": "tagged", "description": "", "tags": ["tag"]},
    )
    assert response.status_code == 200
    File(filename="photo.jpg", created_by=user_id).save()
    for owner in [
        Household.find_by_id(household_id),
        Recipe.find_by_id(planned_recipe),
    ]:
        owner.photo = "photo.jpg"
        owner.save()

    response = client.delete(f"/api/household/{household_id}")
    assert response.status_code == 200

    db.session.expire_all()
    remaining = {
        table.name
        for table in db.metadata.sorted_tables
        if db.session.query(table).count()
    }
    assert remaining <= {"user", "token", "settings", "oidc_link", "oidc_request"}

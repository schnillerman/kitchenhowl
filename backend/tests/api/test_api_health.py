def test_health_reports_shoppinglist_ordering(client):
    response = client.get("/api/health/8M4F88S8ooi4sMbLBfkkV7ctWwgibW6V")

    assert response.status_code == 200
    assert response.get_json()["shoppinglist_ordering"] is True


def test_health_reports_shoppinglist_default(client):
    response = client.get("/api/health/8M4F88S8ooi4sMbLBfkkV7ctWwgibW6V")

    assert response.status_code == 200
    assert response.get_json()["shoppinglist_default"] is True


def test_health_reports_shoppinglist_category_visibility(client):
    response = client.get("/api/health/8M4F88S8ooi4sMbLBfkkV7ctWwgibW6V")

    assert response.status_code == 200
    assert response.get_json()["shoppinglist_category_visibility"] is True


def test_health_reports_shoppinglist_show_in_all(client):
    response = client.get("/api/health/8M4F88S8ooi4sMbLBfkkV7ctWwgibW6V")

    assert response.status_code == 200
    assert response.get_json()["shoppinglist_show_in_all"] is True


def test_health_reports_shoppinglist_omni(client):
    response = client.get("/api/health/8M4F88S8ooi4sMbLBfkkV7ctWwgibW6V")

    assert response.status_code == 200
    assert response.get_json()["shoppinglist_omni"] is True

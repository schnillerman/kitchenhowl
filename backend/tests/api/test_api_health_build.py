import app.controller.health_controller as health_controller

HEALTH = "/api/health/8M4F88S8ooi4sMbLBfkkV7ctWwgibW6V"


def test_health_has_no_build_by_default(client, monkeypatch):
    monkeypatch.setattr(health_controller, "BUILD_VERSION", "")
    assert "build" not in client.get(HEALTH).get_json()


def test_health_names_the_build(client, monkeypatch):
    monkeypatch.setattr(health_controller, "BUILD_VERSION", "1.2.3+abc1234")
    info = client.get(HEALTH).get_json()
    assert info["build"] == "1.2.3+abc1234"
    assert isinstance(info["version"], int)

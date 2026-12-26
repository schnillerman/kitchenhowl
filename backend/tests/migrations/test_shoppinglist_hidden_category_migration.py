from tests.migrations.test_shoppinglist_ordering_migration import (
    existing_data,
    flask_db,
    insert,
    lists,
    query,
)

BEFORE = "c5a9e2f7b1d3"
AFTER = "d8b3f6a1c4e9"


def test_hidden_category_migration_keeps_all_categories_visible(tmp_path):
    existing_data(tmp_path)
    flask_db(tmp_path, "upgrade", BEFORE)
    insert(tmp_path, "category", id=1, household_id=1, name="Bakery")
    before = lists(tmp_path)

    for _ in range(2):  # upgrade, downgrade, upgrade again
        flask_db(tmp_path, "upgrade", AFTER)
        assert lists(tmp_path) == before
        assert query(tmp_path, "SELECT * FROM shoppinglist_hidden_category") == []
        # a hidden category does not block the downgrade
        insert(
            tmp_path, "shoppinglist_hidden_category", shoppinglist_id=1, category_id=1
        )

        flask_db(tmp_path, "downgrade", BEFORE)
        assert lists(tmp_path) == before
        assert query(
            tmp_path,
            "SELECT name FROM sqlite_master WHERE name = 'shoppinglist_hidden_category'",
        ) == []

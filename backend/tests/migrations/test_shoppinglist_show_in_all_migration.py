from tests.migrations.test_shoppinglist_ordering_migration import (
    LISTS,
    existing_data,
    flask_db,
    lists,
    query,
)

BEFORE = "d8b3f6a1c4e9"
AFTER = "f4b7d2e8a1c6"


def test_show_in_all_migration_keeps_every_list_normal(tmp_path):
    existing_data(tmp_path)
    flask_db(tmp_path, "upgrade", BEFORE)
    before = lists(tmp_path)

    for _ in range(2):  # upgrade, downgrade, upgrade again
        flask_db(tmp_path, "upgrade", AFTER)
        assert lists(tmp_path) == before
        assert lists(tmp_path, "show_in_all") == [(0,)] * len(LISTS)
        # a shared list does not block the downgrade
        query(tmp_path, "UPDATE shoppinglist SET show_in_all = 1 WHERE id = 1")

        flask_db(tmp_path, "downgrade", BEFORE)
        assert lists(tmp_path) == before
        columns = [row[1] for row in query(tmp_path, "PRAGMA table_info(shoppinglist)")]
        assert "show_in_all" not in columns

from tests.migrations.test_shoppinglist_ordering_migration import (
    existing_data,
    flask_db,
    insert,
    lists,
    query,
)

BEFORE = "f4b7d2e8a1c6"
AFTER = "a3c8e1f5d7b2"


def test_omni_migration_gives_every_household_one_omni_list(tmp_path):
    existing_data(tmp_path)
    flask_db(tmp_path, "upgrade", BEFORE)
    # household 1 shows list 3 in all lists, household 2 shows two (data of
    # a race), household 3 none; household 4 has no list at all
    query(tmp_path, "UPDATE shoppinglist SET show_in_all = 1 WHERE id IN (2, 3, 4)")
    query(tmp_path, "UPDATE shoppinglist SET ordering = 4 WHERE id = 5")
    insert(tmp_path, "household", id=4, name="Home 4")
    item_rows = [(3, 1)]
    for list_id, item_id in item_rows:
        insert(tmp_path, "item", id=item_id, household_id=1, name="Milk")
        insert(
            tmp_path,
            "shoppinglist_items",
            shoppinglist_id=list_id,
            item_id=item_id,
            description="",
        )

    flask_db(tmp_path, "upgrade", AFTER)

    assert lists(tmp_path, "id, household_id, name, show_in_all, is_default") == [
        # the lowest list of a household became its default before
        (1, 1, "List 1", 0, 1),
        (2, 2, "List 2", 0, 1),
        (3, 1, "List 3", 0, 0),
        (4, 2, "List 4", 0, 0),
        (5, 3, "List 5", 0, 1),
        (6, 1, "Omni", 1, 0),
        (7, 2, "Omni", 1, 0),
        (8, 3, "Omni", 1, 0),
        (9, 4, "Omni", 1, 0),
    ]
    # new lists come last in their household and are shown
    assert lists(tmp_path, "id, ordering, hidden")[5:] == [
        (6, 1, 0),
        (7, 1, 0),
        (8, 5, 0),
        (9, 0, 0),
    ]
    # the list shown in all lists so far keeps its items
    assert query(
        tmp_path, "SELECT shoppinglist_id, item_id FROM shoppinglist_items"
    ) == item_rows

    flask_db(tmp_path, "downgrade", BEFORE)
    columns = [row[1] for row in query(tmp_path, "PRAGMA table_info(shoppinglist)")]
    assert "hidden" not in columns
    # the Omni lists stay as lists shown in all lists
    assert lists(tmp_path, "id, show_in_all")[5:] == [(6, 1), (7, 1), (8, 1), (9, 1)]

    # upgrading again adds no second Omni list
    flask_db(tmp_path, "upgrade", AFTER)
    assert len(lists(tmp_path)) == 9

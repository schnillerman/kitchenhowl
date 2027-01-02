from tests.migrations.test_shoppinglist_ordering_migration import (
    existing_data,
    flask_db,
    insert,
    lists,
    query,
)

BEFORE = "e7c4a91f2d58"
AFTER = "c5a9e2f7b1d3"


def test_category_order_migration_copies_manual_orders(tmp_path):
    existing_data(tmp_path)
    flask_db(tmp_path, "upgrade", BEFORE)
    # household 1 sorted its categories by hand, household 2 never did
    for category_id, household, name, ordering in [
        (1, 1, "Bakery", 1),
        (2, 1, "Dairy", 0),
        (3, 2, "Bakery", 0),
    ]:
        insert(
            tmp_path,
            "category",
            id=category_id,
            household_id=household,
            name=name,
            ordering=ordering,
        )
    before = lists(tmp_path)

    for _ in range(2):  # upgrade, downgrade, upgrade again
        flask_db(tmp_path, "upgrade", AFTER)
        assert lists(tmp_path) == before
        assert query(
            tmp_path,
            "SELECT shoppinglist_id, category_id, ordering FROM shoppinglist_category"
            " ORDER BY shoppinglist_id, ordering",
        ) == [(1, 2, 0), (1, 1, 1), (3, 2, 0), (3, 1, 1)]

        flask_db(tmp_path, "downgrade", BEFORE)
        assert lists(tmp_path) == before

from app import db
from app.models import Category, Household, Shoppinglist


def importCategoryOrder(household: Household, names: list[str]):
    """
    Put the named categories first, in the order of the file, and create the
    missing ones; other categories of the household follow in their order.
    """
    names = [n for n in dict.fromkeys(names) if n and not n.isspace()]
    for name in names:
        if not Category.find_by_name(household.id, name):
            Category.create_by_name(household.id, name)

    categories = Category.all_by_ordering(household.id)
    position = {name: i for i, name in enumerate(names)}
    categories.sort(key=lambda c: position.get(c.name, len(names)))
    for ordering, category in enumerate(categories):
        category.ordering = ordering
    try:
        db.session.commit()
    except Exception as e:
        db.session.rollback()
        raise e


def importShoppinglistCategoryOrder(household: Household, args: dict):
    """
    Apply the category order of one list of the file to the list of the same
    name; categories the household does not have are ignored.
    """
    shoppinglist = _findShoppinglist(household, args["name"])
    if not shoppinglist:
        return
    shoppinglist.setCategoryOrder(_categoryIds(household, args["categories"]))
    shoppinglist.save()


def importShoppinglistHiddenCategories(household: Household, args: dict):
    """
    Hide the categories of one list of the file in the list of the same name;
    categories the household does not have are ignored.
    """
    shoppinglist = _findShoppinglist(household, args["name"])
    if not shoppinglist:
        return
    shoppinglist.setHiddenCategories(_categoryIds(household, args["categories"]))
    shoppinglist.save()


def _findShoppinglist(household: Household, name: str) -> Shoppinglist | None:
    return next(
        (s for s in Shoppinglist.all_from_household(household.id) if s.name == name),
        None,
    )


def _categoryIds(household: Household, names: list[str]) -> list[int]:
    """Ids of the named categories of the household, in the given order"""
    categories = (Category.find_by_name(household.id, name) for name in names)
    return [c.id for c in categories if c]

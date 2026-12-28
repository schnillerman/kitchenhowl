from app.models import Category, Household, Shoppinglist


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

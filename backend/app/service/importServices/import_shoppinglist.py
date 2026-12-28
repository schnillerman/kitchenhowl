from app.models import Household, Shoppinglist


def importShoppinglist(household: Household, name: str):
    if any(shoppinglist.name == name for shoppinglist in household.shoppinglists):
        return
    Shoppinglist(name=name, household_id=household.id).save()


def importShoppinglistsShownInAll(household: Household, names: list[str]):
    """
    Show the items of the lists named in the file in every other list. Names the
    household does not have are ignored; other lists keep their setting.
    """
    for shoppinglist in Shoppinglist.all_from_household(household.id):
        if shoppinglist.name in names and not shoppinglist.show_in_all:
            shoppinglist.show_in_all = True
            shoppinglist.save()

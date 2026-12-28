from app.models import Household, Shoppinglist


def importShoppinglist(household: Household, name: str):
    if any(shoppinglist.name == name for shoppinglist in household.shoppinglists):
        return
    Shoppinglist(name=name, household_id=household.id).save()



def importShoppinglistsShownInAll(household: Household, names: list[str]):
    """
    Show the items of the list named in the file in every other list. Only one
    list per household can be: the first name the household has wins. Names
    the household does not have are ignored; without a match nothing changes.
    """
    lists = {s.name: s for s in Shoppinglist.all_from_household(household.id)}
    shoppinglist = next((lists[name] for name in names if name in lists), None)
    if shoppinglist and not shoppinglist.show_in_all:
        shoppinglist.setShowInAll(True)
        shoppinglist.save()

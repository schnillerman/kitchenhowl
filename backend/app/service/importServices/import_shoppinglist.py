from app.models import Household, Shoppinglist


def importShoppinglist(household: Household, name: str):
    if any(shoppinglist.name == name for shoppinglist in household.shoppinglists):
        return
    Shoppinglist(name=name, household_id=household.id).save()



def importOmniListHidden(household: Household, hidden: bool):
    """
    Hide the Omni list or show it again, as in the file. An import never
    removes items, and the default list is never hidden.
    """
    omni = Shoppinglist.getOmni(household.id)
    if omni and omni.hidden != hidden and not (hidden and omni.isDefault()):
        omni.hidden = hidden
        omni.save()

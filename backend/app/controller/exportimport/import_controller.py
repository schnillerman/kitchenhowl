import time
from app.config import app
from app.models import Household
from app.service.importServices import (
    importItem,
    importRecipe,
    importExpense,
    importShoppinglist,
    importCategoryOrder,
    importShoppinglistCategoryOrder,
    importShoppinglistHiddenCategories,
    importOmniListHidden,
)
from app.service.recalculate_balances import recalculateBalances
from .schemas import ImportSchema
from app.helpers import validate_args, authorize_household
from flask import jsonify, Blueprint
from flask_jwt_extended import jwt_required

importBP = Blueprint("import", __name__)


@importBP.route("", methods=["POST"])
@jwt_required()
@authorize_household()
@validate_args(ImportSchema)
def importData(args, household_id):
    household = Household.find_by_id(household_id)
    if not household:
        return

    app.logger.info("Starting import...")

    t0 = time.time()
    if "items" in args:
        for item in args["items"]:
            importItem(household, item)

    if "categories" in args:
        importCategoryOrder(household, args["categories"])

    if "recipes" in args:
        for recipe in args["recipes"]:
            importRecipe(
                household_id,
                recipe,
                args["recipe_overwrite"] if "recipe_overwrite" in args else False,
            )

    if "expenses" in args:
        for expense in args["expenses"]:
            importExpense(household, expense)
        recalculateBalances(household.id)

    if "shoppinglists" in args:
        for shoppinglist in args["shoppinglists"]:
            importShoppinglist(household, shoppinglist)

    if "shoppinglist_category_ordering" in args:
        for ordering in args["shoppinglist_category_ordering"]:
            importShoppinglistCategoryOrder(household, ordering)

    if "shoppinglist_hidden_categories" in args:
        for hidden in args["shoppinglist_hidden_categories"]:
            importShoppinglistHiddenCategories(household, hidden)

    # "shoppinglists_shown_in_all" of older files is ignored: the Omni list
    # of the household is fixed
    if "omni_list_hidden" in args:
        importOmniListHidden(household, args["omni_list_hidden"])

    app.logger.info(f"Import took: {(time.time() - t0):.3f}s")
    return jsonify({"msg": "DONE"})

from app import db
from app.models import Recipe, RecipeTombstone


def delete_recipe(recipe: Recipe) -> None:
    """Delete a recipe and record it for clients which sync their recipes."""
    household_id = recipe.household_id
    recipe_id = recipe.id
    # Use session.delete directly (not recipe.delete()) so the tombstone lands
    # in the same transaction and a crash between the two can't lose a deletion.
    db.session.delete(recipe)
    tombstone = RecipeTombstone()
    tombstone.recipe_id = recipe_id
    tombstone.household_id = household_id
    db.session.add(tombstone)
    db.session.commit()

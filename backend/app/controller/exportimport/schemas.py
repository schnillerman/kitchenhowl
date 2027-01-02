from marshmallow import EXCLUDE, fields, Schema


class ImportSchema(Schema):
    class Meta:
        unknown = EXCLUDE

    class Item(Schema):
        name = fields.String(required=True, validate=lambda a: a and not a.isspace())
        category = fields.String(validate=lambda a: a and not a.isspace())
        icon = fields.String()

    class Recipe(Schema):
        class Meta:
            unknown = EXCLUDE

        class RecipeItem(Schema):
            name = fields.String(
                required=True, validate=lambda a: a and not a.isspace()
            )
            optional = fields.Boolean(load_default=False)
            description = fields.String(load_default="")

        name = fields.String(required=True, validate=lambda a: a and not a.isspace())
        description = fields.String(load_default="")
        time = fields.Integer(allow_none=True)
        cook_time = fields.Integer(allow_none=True)
        prep_time = fields.Integer(allow_none=True)
        yields = fields.Integer(allow_none=True)
        source = fields.String(allow_none=True)
        photo = fields.String(allow_none=True)
        items = fields.List(fields.Nested(RecipeItem))
        tags = fields.List(fields.String())

    class Expense(Schema):
        class Meta:
            unknown = EXCLUDE

        class PaidFor(Schema):
            username = fields.String(
                required=True, validate=lambda a: a and not a.isspace()
            )
            factor = fields.Integer(load_default=1)

        class Category(Schema):
            name = fields.String(
                required=True, validate=lambda a: a and not a.isspace()
            )
            color = fields.Integer(allow_none=True)

        name = fields.String(required=True, validate=lambda a: a and not a.isspace())
        description = fields.String(allow_none=True)
        amount = fields.Float(required=True)
        date = fields.Integer()
        exclude_from_statistics = fields.Boolean(load_default=False)
        paid_by = fields.String(required=True, validate=lambda a: a and not a.isspace())
        paid_for = fields.List(fields.Nested(PaidFor))
        photo = fields.String(allow_none=True)
        category = fields.Nested(Category)

    class ShoppinglistCategories(Schema):
        class Meta:
            unknown = EXCLUDE

        name = fields.String(required=True, validate=lambda a: a and not a.isspace())
        categories = fields.List(fields.String(), load_default=[])

    items = fields.List(fields.Nested(Item))
    # category names in the order of the household, first one on top
    categories = fields.List(fields.String())
    # own category order of single shopping lists, by list and category name
    shoppinglist_category_ordering = fields.List(
        fields.Nested(ShoppinglistCategories)
    )
    # categories hidden in single shopping lists, by list and category name
    shoppinglist_hidden_categories = fields.List(
        fields.Nested(ShoppinglistCategories)
    )
    # names of the shopping lists whose items are shown in every other list;
    # ignored, the Omni list is fixed (kept for files of older servers)
    shoppinglists_shown_in_all = fields.List(fields.String())
    # whether the Omni list is hidden; importing it never removes items
    omni_list_hidden = fields.Boolean()
    recipes = fields.List(fields.Nested(Recipe))
    recipe_overwrite = fields.Boolean()
    expenses = fields.List(fields.Nested(Expense))
    member = fields.List(fields.String())
    shoppinglists = fields.List(fields.String())

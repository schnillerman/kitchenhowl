from typing import Any, Self, List, TYPE_CHECKING, cast
from app import db
from app.helpers import DbModelAuthorizeMixin
from sqlalchemy import event, false, func, select
from sqlalchemy.orm import Mapped

Model = db.Model
if TYPE_CHECKING:
    from app.models import Category, Household, History, Item, Shoppinglist, User
    from app.helpers.db_model_base import DbModelBase

    Model = DbModelBase


class Shoppinglist(Model, DbModelAuthorizeMixin):
    __tablename__ = "shoppinglist"

    id: Mapped[int] = db.Column(db.Integer, primary_key=True)
    name: Mapped[str] = db.Column(db.String(128))
    # Manual position of the list within its household (lower comes first)
    ordering: Mapped[int] = db.Column(
        db.Integer, nullable=False, default=0, server_default="0"
    )
    # Default list of the household (start list, cannot be deleted)
    is_default: Mapped[bool] = db.Column(
        db.Boolean, nullable=False, default=False, server_default=false()
    )
    # Shared list: its items are also shown in every other list of the
    # household. At most one list per household, see setShowInAll. Clients
    # that do not know the flag show it as a normal list.
    show_in_all: Mapped[bool] = db.Column(
        db.Boolean, nullable=False, default=False, server_default=false()
    )

    household_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("household.id"), nullable=False, index=True
    )

    household: Mapped["Household"] = cast(
        Mapped["Household"],
        db.relationship(
            "Household",
            uselist=False,
        ),
    )
    items: Mapped[List["ShoppinglistItems"]] = cast(
        Mapped[List["ShoppinglistItems"]],
        db.relationship(
            "ShoppinglistItems",
            cascade="all, delete-orphan",
        ),
    )

    history: Mapped[List["History"]] = cast(
        Mapped[List["History"]],
        db.relationship(
            "History",
            back_populates="shoppinglist",
            cascade="all, delete-orphan",
        ),
    )

    locations: Mapped[List["ShoppinglistLocation"]] = cast(
        Mapped[List["ShoppinglistLocation"]],
        db.relationship(
            "ShoppinglistLocation",
            back_populates="shoppinglist",
            cascade="all, delete-orphan",
            order_by="ShoppinglistLocation.id",
            lazy="selectin",
        ),
    )

    # Own category order of this list; empty means the client's default order
    category_order: Mapped[List["ShoppinglistCategory"]] = cast(
        Mapped[List["ShoppinglistCategory"]],
        db.relationship(
            "ShoppinglistCategory",
            back_populates="shoppinglist",
            cascade="all, delete-orphan",
            order_by="ShoppinglistCategory.ordering",
            lazy="selectin",
        ),
    )

    # Categories hidden in this list; new categories are visible everywhere
    hidden_categories: Mapped[List["ShoppinglistHiddenCategory"]] = cast(
        Mapped[List["ShoppinglistHiddenCategory"]],
        db.relationship(
            "ShoppinglistHiddenCategory",
            back_populates="shoppinglist",
            cascade="all, delete-orphan",
            order_by="ShoppinglistHiddenCategory.category_id",
            lazy="selectin",
        ),
    )

    def setCategoryOrder(self, category_ids: list[int]):
        """
        Replace the category order of this list. Categories of other households,
        deleted ones and repetitions are ignored; an empty list resets the order.
        """
        ids = self._ownCategoryIds(category_ids)
        # reuse the rows: a new object with the same key would be inserted first
        rows = {row.category_id: row for row in self.category_order}
        for position, category_id in enumerate(ids):
            row = rows.get(category_id) or ShoppinglistCategory(
                category_id=category_id
            )
            row.ordering = position
            rows[category_id] = row
        self.category_order = [rows[i] for i in ids]

    def _ownCategoryIds(self, category_ids: list[int]) -> list[int]:
        """
        [category_ids] without repetitions and without categories that do not
        belong to the household of this list (other households, deleted ones)
        """
        from app.models import Category

        own = {
            category.id
            for category in Category.all_by_ordering(self.household_id)
        }
        return [i for i in dict.fromkeys(category_ids) if i in own]

    def setHiddenCategories(self, category_ids: list[int]):
        """
        Replace the hidden categories of this list. Categories of other
        households, deleted ones and repetitions are ignored; an empty list
        shows all categories again.
        """
        ids = sorted(self._ownCategoryIds(category_ids))
        # reuse the rows: a new object with the same key would be inserted first
        rows = {row.category_id: row for row in self.hidden_categories}
        self.hidden_categories = [
            rows.get(i) or ShoppinglistHiddenCategory(category_id=i) for i in ids
        ]

    def obj_to_dict(
        self,
        skip_columns: list[str] | None = None,
        include_columns: list[str] | None = None,
    ) -> dict[str, Any]:
        res = super().obj_to_dict(skip_columns, include_columns)
        res["locations"] = [location.obj_to_dict() for location in self.locations]
        res["category_ordering"] = [row.category_id for row in self.category_order]
        res["hidden_categories"] = [row.category_id for row in self.hidden_categories]
        return res

    @classmethod
    def all_from_household(cls, household_id: int) -> list[Self]:
        """
        Return all shopping lists of a household in their manual order
        """
        return cast(
            list[Self],
            cls.query.filter(cls.household_id == household_id)
            .order_by(cls.ordering, cls.id)
            .all(),
        )

    @classmethod
    def getDefault(cls, household_id: int) -> Self:
        """
        Return the flagged default list, or the lowest id if none is flagged
        """
        return cast(
            Self,
            cls.query.filter(cls.household_id == household_id)
            .order_by(cls.is_default.desc(), cls.id)
            .first(),
        )

    def setShowInAll(self, show_in_all: bool):
        """
        Show the items of this list in every other list, or stop it. Only one
        list per household is shown in all lists: switching it on here
        switches it off for the others, in the same transaction.
        """
        if show_in_all:
            # All lists of the household, this one included, are locked in id
            # order until the commit, so that two clients switching on
            # different lists at the same time end up with one shared list and
            # cannot deadlock (PostgreSQL; SQLite has a single writer).
            lists = (
                Shoppinglist.query.filter(
                    Shoppinglist.household_id == self.household_id
                )
                .order_by(Shoppinglist.id)
                .with_for_update()
                .populate_existing()
                .all()
            )
            for shoppinglist in lists:
                if shoppinglist.id != self.id:
                    shoppinglist.show_in_all = False
        self.show_in_all = show_in_all

    def isDefault(self) -> bool:
        return self.id == self.getDefault(self.household_id).id

    def setDefault(self):
        """
        Make this list the household's default and clear the flag on all others
        """
        for shoppinglist in self.all_from_household(self.household_id):
            shoppinglist.is_default = shoppinglist.id == self.id
        try:
            db.session.commit()
        except Exception as e:
            db.session.rollback()
            raise e


@event.listens_for(Shoppinglist, "before_insert")
def _append_shoppinglist(mapper, connection, target: Shoppinglist):
    """
    New lists are appended at the end of the household's manual order
    """
    if target.ordering:
        return
    target.ordering = connection.scalar(
        select(func.coalesce(func.max(Shoppinglist.ordering), -1) + 1).where(
            Shoppinglist.household_id == target.household_id
        )
    )


class ShoppinglistLocation(Model):
    __tablename__ = "shoppinglist_location"

    id: Mapped[int] = db.Column(db.Integer, primary_key=True)
    shoppinglist_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("shoppinglist.id"), nullable=False, index=True
    )
    name: Mapped[str | None] = db.Column(db.String(128), nullable=True)
    latitude: Mapped[float] = db.Column(db.Float, nullable=False)
    longitude: Mapped[float] = db.Column(db.Float, nullable=False)
    # Geofence radius in meters
    radius: Mapped[int] = db.Column(db.Integer, nullable=False, default=150)

    shoppinglist: Mapped["Shoppinglist"] = cast(
        Mapped["Shoppinglist"],
        db.relationship(
            "Shoppinglist",
            back_populates="locations",
        ),
    )


class ShoppinglistCategory(Model):
    """
    Position of a category within one shopping list
    """

    __tablename__ = "shoppinglist_category"

    shoppinglist_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("shoppinglist.id"), primary_key=True
    )
    category_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("category.id"), primary_key=True, index=True
    )
    ordering: Mapped[int] = db.Column(db.Integer, nullable=False, default=0)

    shoppinglist: Mapped["Shoppinglist"] = cast(
        Mapped["Shoppinglist"],
        db.relationship(
            "Shoppinglist",
            back_populates="category_order",
        ),
    )
    category: Mapped["Category"] = cast(
        Mapped["Category"],
        db.relationship(
            "Category",
            back_populates="shoppinglist_positions",
        ),
    )


class ShoppinglistHiddenCategory(Model):
    """
    Category that is not offered in one shopping list. Its items are still
    shown there.
    """

    __tablename__ = "shoppinglist_hidden_category"

    shoppinglist_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("shoppinglist.id"), primary_key=True
    )
    category_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("category.id"), primary_key=True, index=True
    )

    shoppinglist: Mapped["Shoppinglist"] = cast(
        Mapped["Shoppinglist"],
        db.relationship(
            "Shoppinglist",
            back_populates="hidden_categories",
        ),
    )
    category: Mapped["Category"] = cast(
        Mapped["Category"],
        db.relationship(
            "Category",
            back_populates="hidden_in_shoppinglists",
        ),
    )


class ShoppinglistItems(Model):
    __tablename__ = "shoppinglist_items"

    shoppinglist_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("shoppinglist.id"), primary_key=True
    )
    item_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("item.id"), primary_key=True
    )
    description: Mapped[str] = db.Column(db.String)
    created_by: Mapped[int | None] = db.Column(
        db.Integer, db.ForeignKey("user.id"), nullable=True
    )

    item: Mapped["Item"] = cast(
        Mapped["Item"],
        db.relationship(
            "Item",
            back_populates="shoppinglists",
        ),
    )
    shoppinglist: Mapped["Shoppinglist"] = cast(
        Mapped["Shoppinglist"],
        db.relationship(
            "Shoppinglist",
            back_populates="items",
        ),
    )
    created_by_user: Mapped["User"] = cast(
        Mapped["User"],
        db.relationship(
            "User",
            foreign_keys=[created_by],
            uselist=False,
        ),
    )

    def obj_to_item_dict(self) -> dict[str, Any]:
        res = self.item.obj_to_dict()
        res["description"] = getattr(self, "description")
        res["created_at"] = getattr(self, "created_at")
        res["updated_at"] = getattr(self, "updated_at")
        res["created_by"] = getattr(self, "created_by")
        return res

    @classmethod
    def find_by_ids(cls, shoppinglist_id: int, item_id: int) -> Self | None:
        return cls.query.filter(
            cls.shoppinglist_id == shoppinglist_id, cls.item_id == item_id
        ).first()

from typing import TYPE_CHECKING, Any, List, Self, cast

from sqlalchemy.orm import Mapped

from app import db
from app.helpers.db_list_type import DbListType

Model = db.Model
if TYPE_CHECKING:
    from app.models import (
        Item,
        Shoppinglist,
        Category,
        Recipe,
        Tag,
        Expense,
        ExpenseCategory,
        User,
        File,
    )
    from app.helpers.db_model_base import DbModelBase

    Model = DbModelBase


class Household(Model):
    __tablename__ = "household"

    id: Mapped[int] = db.Column(db.Integer, primary_key=True)
    name: Mapped[str] = db.Column(db.String(128), nullable=False)
    photo: Mapped[str | None] = db.Column(db.String(), db.ForeignKey("file.filename"))
    language: Mapped[str] = db.Column(db.String())
    currency: Mapped[str] = db.Column(db.String(), nullable=True)
    planner_feature: Mapped[bool] = db.Column(
        db.Boolean(), nullable=False, default=True
    )
    expenses_feature: Mapped[bool] = db.Column(
        db.Boolean(), nullable=False, default=True
    )
    description: Mapped[str | None] = db.Column(db.String())
    link: Mapped[str | None] = db.Column(db.String(255))
    # For households that have verified their authenticity
    verified: Mapped[bool | None] = db.Column(db.Boolean, default=False)

    view_ordering: Mapped[List[str]] = db.Column(DbListType(), default=list())

    items: Mapped[List["Item"]] = cast(
        Mapped[List["Item"]],
        db.relationship(
            "Item",
            back_populates="household",
            cascade="all, delete-orphan",
        ),
    )
    shoppinglists: Mapped[List["Shoppinglist"]] = cast(
        Mapped[List["Shoppinglist"]],
        db.relationship(
            "Shoppinglist",
            back_populates="household",
            cascade="all, delete-orphan",
            # shoppinglists[0] is the default list, so keep the oldest first
            # (the order shown to apps is applied by Shoppinglist.all_from_household)
            order_by="Shoppinglist.id",
        ),
    )
    categories: Mapped[List["Category"]] = cast(
        Mapped[List["Category"]],
        db.relationship(
            "Category",
            back_populates="household",
            cascade="all, delete-orphan",
        ),
    )
    recipes: Mapped[List["Recipe"]] = cast(
        Mapped[List["Recipe"]],
        db.relationship(
            "Recipe",
            back_populates="household",
            cascade="all, delete-orphan",
        ),
    )
    tags: Mapped[List["Tag"]] = cast(
        Mapped[List["Tag"]],
        db.relationship(
            "Tag",
            back_populates="household",
            cascade="all, delete-orphan",
        ),
    )
    expenses: Mapped[List["Expense"]] = cast(
        Mapped[List["Expense"]],
        db.relationship(
            "Expense",
            back_populates="household",
            cascade="all, delete-orphan",
        ),
    )
    expenseCategories: Mapped[List["ExpenseCategory"]] = cast(
        Mapped[List["ExpenseCategory"]],
        db.relationship(
            "ExpenseCategory",
            back_populates="household",
            cascade="all, delete-orphan",
        ),
    )
    member: Mapped[List["HouseholdMember"]] = cast(
        Mapped[List["HouseholdMember"]],
        db.relationship(
            "HouseholdMember",
            back_populates="household",
            cascade="all, delete-orphan",
        ),
    )
    photo_file: Mapped["File"] = cast(
        Mapped["File"],
        db.relationship(
            "File",
            back_populates="household",
            uselist=False,
        ),
    )

    def delete(self):
        """
        Delete the household with all its data and close its socket room
        """
        from app import socketio
        from app.models import File, RecipeTombstone

        household_id = self.id
        RecipeTombstone.query.filter(
            RecipeTombstone.household_id == household_id
        ).delete()
        photos = [self.photo]
        photos += [r.photo for r in self.recipes]
        photos += [e.photo for e in self.expenses]
        super().delete()
        # Files might be shared, only delete those nothing else refers to
        for file in File.query.filter(File.filename.in_(filter(None, photos))):
            if file.isUnused():
                file.delete()
        socketio.close_room("household/" + str(household_id))

    def obj_to_dict(
        self,
        skip_columns: list[str] | None = None,
        include_columns: list[str] | None = None,
    ) -> dict[str, Any]:
        res = super().obj_to_dict(skip_columns, include_columns)
        res["member"] = [m.obj_to_user_dict() for m in getattr(self, "member")]
        default_list = next(
            (s for s in self.shoppinglists if s.is_default), self.shoppinglists[0]
        )
        res["default_shopping_list"] = default_list.obj_to_dict()
        if self.photo_file:
            res["photo_hash"] = self.photo_file.blur_hash
        return res

    def obj_to_public_dict(self) -> dict[str, Any]:
        res = super().obj_to_dict(
            include_columns=[
                "id",
                "name",
                "photo",
                "language",
                "description",
                "link",
                "verified",
            ]
        )
        if self.photo_file:
            res["photo_hash"] = self.photo_file.blur_hash
        return res

    def obj_to_export_dict(self) -> dict[str, Any]:
        from app.models import Category

        return {
            "name": self.name,
            "language": self.language,
            "currency": self.currency,
            "view_ordering": self.view_ordering,
            "planner_feature": self.planner_feature,
            "expenses_feature": self.expenses_feature,
            "member": [m.user.username for m in getattr(self, "member")],
            "shoppinglists": [s.name for s in self.shoppinglists],
            # category order of the household and of single lists, by name
            "categories": [c.name for c in Category.all_by_ordering(self.id)],
            "shoppinglist_category_ordering": [
                {
                    "name": s.name,
                    "categories": [row.category.name for row in s.category_order],
                }
                for s in self.shoppinglists
                if s.category_order
            ],
            # categories hidden in single lists, by list and category name
            "shoppinglist_hidden_categories": [
                {
                    "name": s.name,
                    "categories": [row.category.name for row in s.hidden_categories],
                }
                for s in self.shoppinglists
                if s.hidden_categories
            ],
            # the Omni list, by name; read by older servers, which show its
            # items in every other list
            "shoppinglists_shown_in_all": [
                s.name for s in self.shoppinglists if s.show_in_all
            ],
            "omni_list_hidden": any(
                s.hidden for s in self.shoppinglists if s.show_in_all
            ),
            "recipes": [s.obj_to_export_dict() for s in self.recipes],
            "items": [s.obj_to_export_dict() for s in self.items],
            "expenses": [s.obj_to_export_dict() for s in self.expenses],
        }


class HouseholdMember(Model):
    __tablename__ = "household_member"

    household_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("household.id"), primary_key=True
    )
    user_id: Mapped[int] = db.Column(
        db.Integer, db.ForeignKey("user.id"), primary_key=True
    )

    owner: Mapped[bool] = db.Column(db.Boolean(), default=False, nullable=False)
    admin: Mapped[bool] = db.Column(db.Boolean(), default=True, nullable=False)

    expense_balance: Mapped[float] = db.Column(db.Float(), default=0, nullable=False)

    household: Mapped["Household"] = cast(
        Mapped["Household"],
        db.relationship(
            "Household",
            back_populates="member",
        ),
    )
    user: Mapped["User"] = cast(
        Mapped["User"],
        db.relationship(
            "User",
            back_populates="households",
        ),
    )

    def has_admin_rights(self) -> bool:
        return self.admin or self.owner

    def obj_to_user_dict(self) -> dict[str, Any]:
        res = self.user.obj_to_dict()
        res["owner"] = getattr(self, "owner")
        res["admin"] = getattr(self, "admin")
        res["expense_balance"] = getattr(self, "expense_balance")
        return res

    def delete(self):
        if self.owner:
            newOwner = next(
                (m for m in self.household.member if m.admin and m != self),
                next((m for m in self.household.member if m != self), None),
            )
            if newOwner:
                newOwner.admin = True
                newOwner.owner = True
                newOwner.save()
            super().delete()
        else:
            super().delete()

    @classmethod
    def find_by_ids(cls, household_id: int, user_id: int) -> Self | None:
        return cls.query.filter(
            cls.household_id == household_id, cls.user_id == user_id
        ).first()

    @classmethod
    def find_by_household(cls, household_id: int) -> list[Self]:
        return cls.query.filter(cls.household_id == household_id).all()

    @classmethod
    def find_by_user(cls, user_id: int) -> list[Self]:
        return cls.query.filter(cls.user_id == user_id).all()

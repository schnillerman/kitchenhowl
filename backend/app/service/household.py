"""Creating and updating households, shared by the REST API and the MCP tools."""

from typing import Any

import gevent
from flask_jwt_extended import current_user

from app.config import SUPPORTED_LANGUAGES
from app.models import Household, HouseholdMember, Shoppinglist, User
from app.models.shoppinglist import OMNI_LIST_NAME
from app.service.file_has_access_or_download import file_has_access_or_download
from app.service.import_language import importLanguage


def create_household(args: dict[str, Any]) -> Household:
    """Apply an AddHousehold payload; the current user becomes the owner."""
    household = Household()
    household.name = args["name"]
    if "photo" in args and args["photo"] != household.photo:
        household.photo = file_has_access_or_download(args["photo"], household.photo)
    if "language" in args and args["language"] in SUPPORTED_LANGUAGES:
        household.language = args["language"]
    if "currency" in args:
        household.currency = args["currency"]
    if "planner_feature" in args:
        household.planner_feature = args["planner_feature"]
    if "expenses_feature" in args:
        household.expenses_feature = args["expenses_feature"]
    if "view_ordering" in args:
        household.view_ordering = args["view_ordering"]
    if "link" in args:
        household.link = args["link"]
    if "description" in args:
        household.link = args["description"]

    household.save()

    member = HouseholdMember()
    member.household_id = household.id
    member.user_id = current_user.id
    member.owner = True
    member.save()

    if "member" in args:
        for uid in args["member"]:
            if uid == current_user.id:
                continue
            if not User.find_by_id(uid):
                continue
            member = HouseholdMember()
            member.household_id = household.id
            member.user_id = uid
            member.save()

    Shoppinglist(name="Default", household_id=household.id, is_default=True).save()
    Shoppinglist(
        name=OMNI_LIST_NAME, household_id=household.id, show_in_all=True
    ).save()

    if household.language:
        gevent.spawn(importLanguage, household.id, household.language, True)

    return household


def update_household(household: Household, args: dict[str, Any]) -> Household:
    """Apply an UpdateHousehold payload to a household the caller administers."""
    if "name" in args:
        household.name = args["name"]
    if "photo" in args and args["photo"] != household.photo:
        household.photo = file_has_access_or_download(args["photo"], household.photo)
    if (
        "language" in args
        and not household.language
        and args["language"] in SUPPORTED_LANGUAGES
    ):
        household.language = args["language"]
        gevent.spawn(importLanguage, household.id, household.language)
    if "currency" in args:
        household.currency = args["currency"]
    if "planner_feature" in args:
        household.planner_feature = args["planner_feature"]
    if "expenses_feature" in args:
        household.expenses_feature = args["expenses_feature"]
    if "view_ordering" in args:
        household.view_ordering = args["view_ordering"]
    if "link" in args:
        household.link = args["link"].strip()[:255]
    if "description" in args:
        household.description = args["description"].strip()[:255]

    household.save()
    return household

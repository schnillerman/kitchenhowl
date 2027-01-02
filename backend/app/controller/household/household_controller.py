from app.helpers import validate_args, authorize_household, RequiredRights
from flask import jsonify, Blueprint, request
from app.errors import NotFoundRequest, InvalidUsage
from flask_jwt_extended import current_user, jwt_required
from app.models import Household, HouseholdMember, Shoppinglist
from app.helpers.omni_client import client_knows_omni_list
from app.service.household import create_household, update_household
from app.controller.shoppinglist.schemas import ReorderShoppingLists
from .schemas import AddHousehold, UpdateHousehold, UpdateHouseholdMember
from app import socketio, db

household = Blueprint("household", __name__)


@household.route("", methods=["GET"])
@jwt_required()
def getUserHouseholds():
    return jsonify(
        [
            e.household.obj_to_dict()
            for e in HouseholdMember.find_by_user(current_user.id)
        ]
    )


@household.route("/<int:household_id>", methods=["GET"])
@jwt_required()
def getHousehold(household_id):
    household = Household.find_by_id(household_id)
    if not household:
        raise NotFoundRequest()

    if current_user:
        member = HouseholdMember.find_by_ids(household_id, current_user.id)
        if current_user.admin or member:
            return jsonify(household.obj_to_dict())

    return jsonify(household.obj_to_public_dict())


@household.route("", methods=["POST"])
@jwt_required()
@validate_args(AddHousehold)
def addHousehold(args):
    return jsonify(create_household(args).obj_to_dict())


@household.route("/<int:household_id>", methods=["POST"])
@jwt_required()
@authorize_household(required=RequiredRights.ADMIN)
@validate_args(UpdateHousehold)
def updateHousehold(args, household_id):
    household = Household.find_by_id(household_id)
    if not household:
        raise NotFoundRequest()

    return jsonify(update_household(household, args).obj_to_dict())


@household.route("/<int:household_id>", methods=["DELETE"])
@jwt_required()
@authorize_household(required=RequiredRights.ADMIN)
def deleteHouseholdById(household_id: int):
    household = Household.find_by_id(household_id)
    if household:
        household.delete()
    return jsonify({"msg": "DONE"})


@household.route("/<int:household_id>/shoppinglist/reorder", methods=["POST"])
@jwt_required()
@authorize_household()
@validate_args(ReorderShoppingLists)
def reorderShoppinglists(args, household_id: int):
    """
    Set the manual order of all shopping lists of a household.
    `ids` must contain every shopping list of the household exactly once.
    Clients that do not get a hidden Omni list may leave it out.
    """
    shoppinglists = Shoppinglist.all_from_household(household_id)
    ids = args["ids"]
    if not client_knows_omni_list():
        ids = ids + [s.id for s in shoppinglists if s.hidden and s.id not in ids]
    if sorted(ids) != sorted(s.id for s in shoppinglists):
        raise InvalidUsage()

    byId = {s.id: s for s in shoppinglists}
    for index, shoppinglistId in enumerate(ids):
        byId[shoppinglistId].ordering = index

    try:
        db.session.commit()
    except Exception as e:
        db.session.rollback()
        raise e

    socketio.emit(
        "shoppinglist:update",
        {"household_id": household_id},
        to="household/" + str(household_id),
    )
    return jsonify({"msg": "DONE"})


@household.route("/<int:household_id>/member/<int:user_id>", methods=["PUT"])
@jwt_required()
@authorize_household(required=RequiredRights.ADMIN)
@validate_args(UpdateHouseholdMember)
def putHouseholdMember(args, household_id: int, user_id: int):
    hm = HouseholdMember.find_by_ids(household_id, user_id)
    if not hm:
        household = Household.find_by_id(household_id)
        if not household:
            raise NotFoundRequest()
        hm = HouseholdMember()
        hm.household_id = household_id
        hm.user_id = user_id

    if "admin" in args:
        # Owners keep their rights, whatever the admin flag says
        if (
            not args["admin"]
            and not hm.owner
            and hm.admin
            and not any(
                m.has_admin_rights()
                for m in HouseholdMember.find_by_household(household_id)
                if m.user_id != user_id
            )
        ):
            raise InvalidUsage("The household needs at least one admin.")
        hm.admin = args["admin"]

    hm.save()

    return jsonify(hm.obj_to_user_dict())


@household.route("/<int:household_id>/member/<int:user_id>", methods=["DELETE"])
@jwt_required()
@authorize_household(required=RequiredRights.ADMIN_OR_SELF)
def deleteHouseholdMember(household_id: int, user_id: int):
    hm = HouseholdMember.find_by_ids(household_id, user_id)
    if not hm:
        return jsonify({"msg": "DONE"})

    others = [
        m for m in HouseholdMember.find_by_household(household_id) if m != hm
    ]
    if not others or (hm.has_admin_rights() and not any(
        m.has_admin_rights() for m in others
    )):
        # A household must not stay without an admin. Older apps do not send
        # the confirmation, so they never delete data without a warning.
        if request.args.get("delete_household") != "true":
            raise InvalidUsage(
                "This would leave the household without an admin. "
                "Make another member an admin first or confirm "
                "that the household gets deleted."
            )
        hm.household.delete()
    else:
        hm.delete()
    return jsonify({"msg": "DONE"})

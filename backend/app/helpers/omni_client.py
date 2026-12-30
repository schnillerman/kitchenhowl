from flask import request

# Apps that know the Omni list name this media type in their Accept header. A
# header of this kind is ignored by servers without the Omni list and needs no
# CORS permission of its own.
OMNI_MEDIA_TYPE = "application/vnd.kitchenowl.omni"


def client_knows_omni_list() -> bool:
    """
    Whether the client of the current request shows the switch of the Omni list.
    Other clients do not get a hidden Omni list, they would show it as a normal
    list.
    """
    return OMNI_MEDIA_TYPE in request.headers.get("Accept", "")

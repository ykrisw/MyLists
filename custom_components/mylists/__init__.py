"""Local shared shopping lists."""
import asyncio
from copy import deepcopy
from functools import partial
from pathlib import Path
from uuid import uuid4

import voluptuous as vol
from homeassistant.components import frontend, panel_custom, websocket_api
from homeassistant.components.http import StaticPathConfig
from homeassistant.helpers.json import save_json
from homeassistant.helpers.storage import STORAGE_DIR
from homeassistant.util.json import load_json

from .maintenance import async_remove_data

DOMAIN = "mylists"
ASSETS = f"/{DOMAIN}_assets"
MODULE = f"{ASSETS}/panel.js?v=1.2.8-preview.1"
STORAGE_KEY = f"{DOMAIN}.data"

def new_tab(name, pl=True):
    return {"id": uuid4().hex, "name": name, "buy": "Do kupienia" if pl else "To buy",
            "general": "Lista ogólna" if pl else "General list", "items": [], "queue": []}

async def register_panel(hass, data, replace=False):
    if replace:
        frontend.async_remove_panel(hass, DOMAIN)
    await panel_custom.async_register_panel(
        hass, DOMAIN, "mylists-panel", sidebar_title=data["title"],
        sidebar_icon="mdi:cart-outline", module_url=MODULE,
        config={"instance": data["instance"], "default_language": data.get("default_language")},
        require_admin=False, trust_external=True)

async def async_setup(hass, config):
    await hass.http.async_register_static_paths([
        StaticPathConfig(ASSETS, str(Path(__file__).parent / "frontend"), False)
    ])
    websocket_api.async_register_command(hass, get_data)
    websocket_api.async_register_command(hass, mutate)
    websocket_api.async_register_command(hass, set_selected)
    websocket_api.async_register_command(hass, reorder)
    return True

async def async_setup_entry(hass, entry):
    path = hass.config.path(STORAGE_DIR, STORAGE_KEY)
    payload = await hass.async_add_executor_job(load_json, path, None)
    if payload is None:
        saved = {"title": "MyLists", "revision": 0, "instance": uuid4().hex,
                 "default_language": "en", "tabs": [new_tab("Shopping", pl=False)],
                 "receipts": {}}
        await save_data(hass, path, saved, saved["receipts"])
    else:
        if payload["version"] != 1 or payload["key"] != STORAGE_KEY:
            raise ValueError("Unsupported MyLists storage format")
        saved = payload["data"]
        if "instance" not in saved or "receipts" not in saved:
            # Upgrade 1.2.4 in place. Keep the existing list data and IDs.
            if "instance" not in saved:
                saved["instance"] = uuid4().hex
            saved.setdefault("receipts", {})
            await save_data(hass, path, saved, saved["receipts"])
    data = {key: value for key, value in saved.items() if key != "receipts"}
    hass.data[DOMAIN] = {"path": path, "data": data, "receipts": saved["receipts"],
                         "lock": asyncio.Lock()}
    await register_panel(hass, data)
    return True

async def async_unload_entry(hass, entry):
    state = hass.data[DOMAIN]
    async with state["lock"]:
        frontend.async_remove_panel(hass, DOMAIN)
        hass.data.pop(DOMAIN)
    return True


async def async_remove_entry(hass, entry):
    """Delete persisted MyLists state after the last entry is removed."""
    if not hass.config_entries.async_entries(DOMAIN):
        await async_remove_data(hass)


@websocket_api.websocket_command({vol.Required("type"): f"{DOMAIN}/get"})
@websocket_api.async_response
async def get_data(hass, connection, msg):
    state = hass.data.get(DOMAIN)
    if not state:
        connection.send_error(msg["id"], "not_loaded", "MyLists is not loaded")
        return
    connection.send_result(msg["id"], state["data"])

def name(value):
    if not isinstance(value, str) or not value.strip() or len(value.strip()) > 120:
        raise ValueError("Name must contain 1–120 characters")
    return value.strip()

def apply(data, op, args):
    if op == "title":
        data["title"] = name(args["name"])
        return
    if op == "add_tab":
        if len(data["tabs"]) >= 10:
            raise ValueError("Maximum 10 tabs")
        data["tabs"].append(new_tab(name(args["name"]), bool(args.get("pl", True))))
        return
    tab = next((t for t in data["tabs"] if t["id"] == args.get("tab")), None)
    if tab is None:
        raise ValueError("Tab not found")
    if op == "delete_tab":
        data["tabs"].remove(tab)
        return
    if op == "move_tab":
        move(data["tabs"], tab, args["direction"])
        return
    if op in ("rename_tab", "buy", "general"):
        tab["name" if op == "rename_tab" else op] = name(args["name"])
        return
    if op == "add":
        item = {"id": uuid4().hex, "name": name(args["name"])}
        tab["items"].append(item)
        if args.get("selected"):
            tab["queue"].append(item["id"])
        return
    item = next((i for i in tab["items"] if i["id"] == args.get("item")), None)
    if item is None:
        raise ValueError("Item not found")
    uid = item["id"]
    if op == "toggle":
        if bool(args["selected"]) and uid not in tab["queue"]:
            tab["queue"].append(uid)
        elif not args["selected"] and uid in tab["queue"]:
            tab["queue"].remove(uid)
    elif op == "rename":
        item["name"] = name(args["name"])
    elif op == "delete":
        tab["items"].remove(item)
        if uid in tab["queue"]:
            tab["queue"].remove(uid)
    elif op == "move":
        if uid in tab["queue"]:
            move(tab["queue"], uid, args["direction"])
        else:
            visible = [i for i in tab["items"] if i["id"] not in tab["queue"]]
            idx = visible.index(item)
            target = idx + direction(args["direction"])
            if 0 <= target < len(visible):
                a, b = tab["items"].index(item), tab["items"].index(visible[target])
                tab["items"][a], tab["items"][b] = tab["items"][b], tab["items"][a]
    else:
        raise ValueError("Unknown operation")

def direction(value):
    if value not in (-1, 1):
        raise ValueError("Invalid direction")
    return value

def move(items, item, value):
    index = items.index(item)
    target = index + direction(value)
    if 0 <= target < len(items):
        items[index], items[target] = items[target], items[index]

def reorder_list(values, item, target, after):
    """Move an existing value relative to another existing value."""
    if item == target or item not in values or target not in values:
        return False
    values.remove(item)
    values.insert(values.index(target) + int(after), item)
    return True


def apply_reorder(data, msg):
    """Reorder only the requested tab or the items in the requested section."""
    tab_id = msg["tab"]
    target = msg["target"]
    after = msg["after"]
    if "item" not in msg:
        order = [tab["id"] for tab in data["tabs"]]
        if not reorder_list(order, tab_id, target, after):
            return False
        tabs = {tab["id"]: tab for tab in data["tabs"]}
        data["tabs"] = [tabs[tab_id] for tab_id in order]
        return True

    tab = next((tab for tab in data["tabs"] if tab["id"] == tab_id), None)
    if tab is None:
        return False
    item = msg["item"]
    by_id = {product["id"]: product for product in tab["items"]}
    if item not in by_id or target not in by_id:
        return False
    if msg["buy"]:
        return reorder_list(tab["queue"], item, target, after)
    queued = set(tab["queue"])
    visible = [product_id for product_id in by_id if product_id not in queued]
    if not reorder_list(visible, item, target, after):
        return False
    order = iter(visible)
    tab["items"] = [
        product if product["id"] in queued else by_id[next(order)]
        for product in tab["items"]
    ]
    return True


@websocket_api.websocket_command({
    vol.Required("type"): f"{DOMAIN}/mutate",
    vol.Required("op"): str,
    vol.Required("args"): dict,
})
@websocket_api.async_response
async def mutate(hass, connection, msg):
    state = hass.data.get(DOMAIN)
    if not state:
        connection.send_error(msg["id"], "not_loaded", "MyLists is not loaded")
        return
    if msg["op"] == "title" and not connection.user.is_admin:
        connection.send_error(msg["id"], "unauthorized", "Only an administrator can rename the sidebar")
        return
    async with state["lock"]:
        if hass.data.get(DOMAIN) is not state:
            connection.send_error(msg["id"], "not_loaded", "MyLists is not loaded")
            return
        data = deepcopy(state["data"])
        try:
            apply(data, msg["op"], msg["args"])
        except (ValueError, KeyError, TypeError) as err:
            connection.send_error(msg["id"], "invalid_operation", str(err))
            return
        data["revision"] += 1
        await save_data(hass, state["path"], data, state["receipts"])
        state["data"] = data
        if msg["op"] == "title":
            await register_panel(hass, data, True)
        connection.send_result(msg["id"], data)

async def save_data(hass, path, data, receipts):
    # Acknowledge only after the list and the receipt have been written together.
    # Store.async_save can log a write failure without reporting it to the caller.
    payload = {"version": 1, "minor_version": 1, "key": STORAGE_KEY,
               "data": {**data, "receipts": receipts}}
    await hass.async_add_executor_job(
        partial(save_json, path, payload, private=True, atomic_writes=True)
    )


@websocket_api.websocket_command({
    vol.Required("type"): f"{DOMAIN}/set_selected",
    vol.Required("operation"): vol.Match(r"^[0-9a-f]{32}$"),
    vol.Required("instance"): vol.Match(r"^[0-9a-f]{32}$"),
    vol.Required("tab"): vol.Match(r"^[0-9a-f]{32}$"),
    vol.Required("item"): vol.Match(r"^[0-9a-f]{32}$"),
    vol.Required("selected"): bool,
})
@websocket_api.async_response
async def set_selected(hass, connection, msg):
    await sync_operation(hass, connection, msg)


@websocket_api.websocket_command({
    vol.Required("type"): f"{DOMAIN}/reorder",
    vol.Required("operation"): vol.Match(r"^[0-9a-f]{32}$"),
    vol.Required("instance"): vol.Match(r"^[0-9a-f]{32}$"),
    vol.Required("tab"): vol.Match(r"^[0-9a-f]{32}$"),
    vol.Required("target"): vol.Match(r"^[0-9a-f]{32}$"),
    vol.Required("after"): bool,
    vol.Inclusive("item", "section"): vol.Match(r"^[0-9a-f]{32}$"),
    vol.Inclusive("buy", "section"): bool,
})
@websocket_api.async_response
async def reorder(hass, connection, msg):
    await sync_operation(hass, connection, msg)


async def sync_operation(hass, connection, msg):
    state = hass.data.get(DOMAIN)
    if not state:
        connection.send_error(msg["id"], "not_loaded", "MyLists is not loaded")
        return

    async with state["lock"]:
        if hass.data.get(DOMAIN) is not state:
            connection.send_error(msg["id"], "not_loaded", "MyLists is not loaded")
            return
        data = state["data"]
        if msg["instance"] != data["instance"]:
            connection.send_result(msg["id"], {"outcome": "missing", "data": data})
            return

        operation = f'{connection.user.id}:{msg["operation"]}'
        outcome = state["receipts"].get(operation)
        if outcome is None:
            updated = deepcopy(data)
            if msg["type"] == f"{DOMAIN}/reorder":
                applied = apply_reorder(updated, msg)
            else:
                tab = next((tab for tab in updated["tabs"] if tab["id"] == msg["tab"]), None)
                applied = tab is not None and any(item["id"] == msg["item"] for item in tab["items"])
                if applied:
                    apply(updated, "toggle", msg)
            outcome = "applied" if applied else "missing"
            if applied:
                updated["revision"] += 1
                data = updated
            receipts = {**state["receipts"], operation: outcome}
            await save_data(hass, state["path"], data, receipts)
            state.update(data=data, receipts=receipts)

        connection.send_result(msg["id"], {"outcome": outcome, "data": data})

-- ImageViewer.app controller (Kahlua Lua 5.5)

local ZOOM_STEPS = {
    { size = 48,  cls = "zoom-48",  pct = "50%" },
    { size = 96,  cls = "zoom-96",  pct = "100%" },
    { size = 144, cls = "zoom-144", pct = "150%" },
    { size = 192, cls = "zoom-192", pct = "200%" },
    { size = 256, cls = "zoom-256", pct = "250%" },
    { size = 320, cls = "zoom-320", pct = "300%" }
}

local DEFAULT_FIT_IDX = 4   -- 192 pt (Fit to 680x520 dark canvas)
local ACTUAL_100_IDX = 2    -- 96 pt (100%)
local zoom_idx = 3          -- Start at crisp 144 pt (150%)

-- Curated GVEC v1 gallery: bundle artwork + verified core_icons.gvp full-color elementary icons
local gallery = {
    {
        title = "Image Viewer Landscape",
        file = "icon.gvec",
        kind = "bundle",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Bundle GVEC v1 Artwork • Linear-Light Analytic Rasterizer"
    },
    {
        title = "Photos & Media",
        file = "multimedia-photo-viewer.gvec",
        kind = "icon",
        icon = "multimedia-photo-viewer",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Hard-forked elementary GVEC v1 catalog • IEC 61966-2-1"
    },
    {
        title = "Desktop Wallpaper",
        file = "preferences-desktop-wallpaper.gvec",
        kind = "icon",
        icon = "preferences-desktop-wallpaper",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Elementary desktop artwork • Scaled analytically at any size"
    },
    {
        title = "Display Calibration",
        file = "preferences-desktop-display.gvec",
        kind = "icon",
        icon = "preferences-desktop-display",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Retina Q16.16 pixel-snapped vector geometry"
    },
    {
        title = "Calculator",
        file = "accessories-calculator.gvec",
        kind = "icon",
        icon = "accessories-calculator",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Elementary Accessories icon • Zero bitmap blur"
    },
    {
        title = "Code & Text Editor",
        file = "accessories-text-editor.gvec",
        kind = "icon",
        icon = "accessories-text-editor",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Elementary Editor icon • 12-bit linear compositing"
    },
    {
        title = "Terminal",
        file = "utilities-terminal.gvec",
        kind = "icon",
        icon = "utilities-terminal",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Elementary Terminal icon • Analytic stroke & gradient fills"
    },
    {
        title = "Files",
        file = "system-file-manager.gvec",
        kind = "icon",
        icon = "system-file-manager",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Elementary Files icon • Shared RO GVP2 archive"
    },
    {
        title = "System Settings",
        file = "preferences-system.gvec",
        kind = "icon",
        icon = "preferences-system",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Elementary Settings icon • Crisp at 48–256 pt"
    },
    {
        title = "Multitasking View",
        file = "multitasking-view.gvec",
        kind = "icon",
        icon = "multitasking-view",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Pantheon Workspaces emblem • Zero per-app duplication"
    },
    {
        title = "Developer Showcase",
        file = "applications-development.gvec",
        kind = "icon",
        icon = "applications-development",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Milotic & Rayquaza engineering icon"
    },
    {
        title = "Software Bundles",
        file = "system-software-install.gvec",
        kind = "icon",
        icon = "system-software-install",
        format = "GVEC v1 Linear-Light Vector",
        caption = "Self-contained drag-and-drop .app bundle artwork"
    }
}

local gallery_idx = 1
local active_media_path = nil

local function format_bytes(bytes)
    local b = bytes or 0
    if b >= 1048576 then
        local whole = math.floor(b / 1048576)
        local tenths = math.floor(((b % 1048576) * 10) / 1048576)
        return tostring(whole) .. "." .. tostring(tenths) .. " MiB"
    elseif b >= 1024 then
        local whole = math.floor(b / 1024)
        local tenths = math.floor(((b % 1024) * 10) / 1024)
        return tostring(whole) .. "." .. tostring(tenths) .. " KiB"
    end
    return tostring(b) .. " B"
end

local function apply_zoom_classes(target_id, active_cls)
    for i = 1, #ZOOM_STEPS do
        local cls = ZOOM_STEPS[i].cls
        if cls == active_cls then
            ui_add_class(target_id, cls)
        else
            ui_remove_class(target_id, cls)
        end
    end
end

local function render_current()
    local item = gallery[gallery_idx]
    local z = ZOOM_STEPS[zoom_idx]
    if item == nil or z == nil then
        return
    end

    local pos_str = tostring(gallery_idx) .. " / " .. tostring(#gallery)

    if item.kind == "media" then
        if active_media_path ~= item.file then
            local reload = ui_load_media("media-canvas", item.file)
            if reload and reload.ok then
                active_media_path = item.file
                item.media_kind = reload.kind or item.media_kind
                item.width = reload.width or item.width
                item.height = reload.height or item.height
                item.bytes = reload.bytes or item.bytes
            end
        end
        ui_add_class("bundle-artwork", "hidden")
        ui_add_class("pack-artwork", "hidden")
        ui_remove_class("media-canvas", "hidden")
        apply_zoom_classes("media-canvas", z.cls)

        local dims = tostring(item.width or 0) .. " × " .. tostring(item.height or 0)
        local unit = " px"
        if item.media_kind ~= "png" then
            unit = " pt"
        end
        local size_str = format_bytes(item.bytes or 0)

        ui_set_text("hdr-title", item.title)
        ui_set_text("hdr-badge", item.badge_fmt .. " • " .. dims)
        ui_set_text("stage-subtitle", item.caption)
        ui_set_text("info-name", item.title .. " (" .. item.file .. ")")
        ui_set_text("info-format", item.format .. " • " .. dims .. unit .. " • " .. size_str)
        ui_set_text("info-scale", z.pct .. " • " .. pos_str)
    elseif item.kind == "bundle" then
        ui_remove_class("bundle-artwork", "hidden")
        ui_add_class("media-canvas", "hidden")
        ui_add_class("pack-artwork", "hidden")
        apply_zoom_classes("bundle-artwork", z.cls)

        local dim_str = tostring(z.size) .. " × " .. tostring(z.size) .. " pt"
        ui_set_text("hdr-title", item.title)
        ui_set_text("hdr-badge", "GVEC v1 • " .. z.pct)
        ui_set_text("stage-subtitle", item.caption)
        ui_set_text("info-name", item.title .. " (" .. item.file .. ")")
        ui_set_text("info-format", item.format .. " • " .. dim_str)
        ui_set_text("info-scale", z.pct .. " • " .. pos_str)
    else
        ui_add_class("bundle-artwork", "hidden")
        ui_add_class("media-canvas", "hidden")
        ui_remove_class("pack-artwork", "hidden")
        ui_set_icon("pack-artwork", item.icon)
        apply_zoom_classes("pack-artwork", z.cls)

        local dim_str = tostring(z.size) .. " × " .. tostring(z.size) .. " pt"
        ui_set_text("hdr-title", item.title)
        ui_set_text("hdr-badge", "GVEC v1 • " .. z.pct)
        ui_set_text("stage-subtitle", item.caption)
        ui_set_text("info-name", item.title .. " (" .. item.file .. ")")
        ui_set_text("info-format", item.format .. " • " .. dim_str)
        ui_set_text("info-scale", z.pct .. " • " .. pos_str)
    end

    ui_set_disabled("btn-zoom-out", zoom_idx <= 1)
    ui_set_disabled("btn-zoom-in", zoom_idx >= #ZOOM_STEPS)
end

local function set_zoom(idx)
    if idx < 1 then idx = 1 end
    if idx > #ZOOM_STEPS then idx = #ZOOM_STEPS end
    if idx ~= zoom_idx then
        zoom_idx = idx
        render_current()
    end
end

local function step_gallery(delta)
    local n = #gallery
    if n == 0 then
        return
    end
    local next_idx = gallery_idx + delta
    if next_idx < 1 then
        next_idx = n
    elseif next_idx > n then
        next_idx = 1
    end
    gallery_idx = next_idx
    render_current()
end

local function basename_of(path)
    local last = 0
    local n = string.len(path)
    for i = 1, n do
        if string.sub(path, i, i) == "/" then
            last = i
        end
    end
    if last >= n then
        return path
    end
    return string.sub(path, last + 1, n)
end

-- ---- UI Callbacks ----

function on_open()
    ui_show_file_chooser("open", "/home", "", "on_file_chosen")
end

function on_file_chosen(path)
    if path == nil or path == "" then
        return
    end
    local base = basename_of(path)
    local res = ui_load_media("media-canvas", path)
    if not (res and res.ok) then
        ui_show_toast("Unsupported or unreadable media: " .. base)
        return
    end

    local is_png = (res.kind == "png")
    local fmt = "GVEC v1 Vector"
    local badge_fmt = "GVEC v1"
    local caption = "Live GVEC v1 Vector • " .. path
    if is_png then
        fmt = "PNG Image"
        badge_fmt = "PNG"
        caption = "Decoded PNG Image • " .. path
    end

    local entry = {
        title = base,
        file = path,
        kind = "media",
        media_kind = res.kind or "gvec",
        format = fmt,
        badge_fmt = badge_fmt,
        width = res.width or 0,
        height = res.height or 0,
        bytes = res.bytes or 0,
        caption = caption
    }

    local found_idx = nil
    for i = 1, #gallery do
        if gallery[i].kind == "media" and gallery[i].file == path then
            found_idx = i
            break
        end
    end
    if found_idx ~= nil then
        gallery[found_idx] = entry
        gallery_idx = found_idx
    else
        table.insert(gallery, entry)
        gallery_idx = #gallery
    end

    active_media_path = path
    render_current()
    ui_show_toast("Opened " .. base .. " (" .. fmt .. ")")
end

function on_zoom_out()
    set_zoom(zoom_idx - 1)
end

function on_zoom_in()
    set_zoom(zoom_idx + 1)
end

function on_zoom_fit()
    set_zoom(DEFAULT_FIT_IDX)
end

function on_zoom_100()
    set_zoom(ACTUAL_100_IDX)
end

function on_prev()
    step_gallery(-1)
end

function on_next()
    step_gallery(1)
end

function on_key(key, mods)
    local m = mods or 0
    local ctrl = (math.floor(m / 4) % 2) == 1

    if ctrl and key == "o" then
        on_open()
    elseif key == "left" then
        on_prev()
    elseif key == "right" then
        on_next()
    elseif key == "+" or key == "=" or key == "up" then
        on_zoom_in()
    elseif key == "-" or key == "down" then
        on_zoom_out()
    elseif key == "0" then
        on_zoom_100()
    elseif key == "f" then
        on_zoom_fit()
    end
end

render_current()

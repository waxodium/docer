//! Renders nested `- ` lists.

const std = @import("std");
const Context = @import("context.zig").Context;
const Reader = @import("reader.zig").Reader;
const RenderError = @import("errors.zig").RenderError;
const text = @import("text.zig");
const formatting = @import("inline.zig");

const max_line_length = 4096;

pub fn render(
    ctx: *Context,
    input: *Reader,
    first_line: []const u8,
) RenderError![]const u8 {
    const arena = ctx.arena;
    const indent = text.leadingSpaces(first_line);

    var lines: std.ArrayList([]const u8) = .empty;
    var current: []const u8 = first_line;
    var first_iteration = true;

    while (true) {
        if (!first_iteration) {
            current = (try input.nextLine()) orelse break;
        }
        first_iteration = false;

        const content = text.trim(current);
        const spaces = text.leadingSpaces(current);

        if (content.len != 0 and !text.isListItemAt(current, spaces)) {
            input.stash(current);
            break;
        }

        if (text.isListItemAt(current, spaces) and spaces < indent) {
            input.stash(current);
            break;
        }

        try lines.append(arena, current);
    }

    var position: usize = 0;
    const rendered = try renderLevel(ctx, lines.items, &position, indent);

    if (position < lines.items.len) {
        input.stash(lines.items[position]);
    }

    return rendered;
}

fn renderLevel(
    ctx: *Context,
    lines: []const []const u8,
    position: *usize,
    indent: usize,
) RenderError![]const u8 {
    const arena = ctx.arena;
    var result: std.ArrayList(u8) = .empty;
    var item_open = false;

    try result.appendSlice(arena, "<ul class=\"doc-list\">\n");

    while (position.* < lines.len) {
        const raw = lines[position.*];
        const content = text.trim(raw);
        const spaces = text.leadingSpaces(raw);

        if (content.len == 0) {
            while (position.* < lines.len and text.trim(lines[position.*]).len == 0) {
                position.* += 1;
            }

            if (position.* >= lines.len) break;

            const next_indent = text.leadingSpaces(lines[position.*]);

            if (text.isListItemAt(lines[position.*], next_indent) and next_indent >= indent) {
                continue;
            }

            break;
        }

        if (!text.isListItemAt(raw, spaces)) break;
        if (spaces < indent) break;

        if (spaces == indent) {
            if (item_open) {
                try result.appendSlice(arena, "</li>\n");
                item_open = false;
            }

            if (raw.len >= max_line_length) {
                std.debug.print("Input line exceeds maximum length.\n", .{});
                return error.LineTooLong;
            }

            const marker = text.leadingPrefixChars(raw);
            const item = text.trim(raw[marker + 2 ..]);

            if (item.len == 0) {
                std.debug.print("Empty list item.\n", .{});
                return error.EmptyListItem;
            }

            try result.appendSlice(arena, "<li>");
            try result.appendSlice(arena, try formatting.render(ctx, item));
            item_open = true;
            position.* += 1;
            continue;
        }

        if (!item_open) {
            std.debug.print("List item has no parent item.\n", .{});
            return error.OrphanListItem;
        }

        try result.appendSlice(arena, try renderLevel(ctx, lines, position, spaces));
    }

    if (item_open) {
        try result.appendSlice(arena, "</li>\n");
    }

    try result.appendSlice(arena, "</ul>\n");
    return result.toOwnedSlice(arena);
}

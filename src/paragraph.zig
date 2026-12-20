//! Renders a paragraph and joins its continuation lines.

const std = @import("std");
const Context = @import("context.zig").Context;
const Reader = @import("reader.zig").Reader;
const RenderError = @import("errors.zig").RenderError;
const text = @import("text.zig");
const formatting = @import("inline.zig");

const max_paragraph_length = 4096;
const wrap_width = 90;

pub fn render(
    ctx: *Context,
    input: *Reader,
    first_line: []const u8,
) RenderError![]const u8 {
    const arena = ctx.arena;
    const first = text.trim(first_line);

    if (first.len >= max_paragraph_length) {
        std.debug.print("Paragraph exceeds maximum length.\n", .{});
        return error.ParagraphTooLong;
    }

    var paragraph: std.ArrayList(u8) = .empty;
    try paragraph.appendSlice(arena, first);

    while (true) {
        const line = (try input.nextLine()) orelse break;
        const next = text.trim(line);

        if (startsNewBlock(next)) {
            input.stash(line);
            break;
        }

        if (paragraph.items.len + 1 + next.len >= max_paragraph_length) {
            std.debug.print("Paragraph exceeds maximum length.\n", .{});
            return error.ParagraphTooLong;
        }

        try paragraph.append(arena, ' ');
        try paragraph.appendSlice(arena, next);
    }

    const rendered = try formatting.render(ctx, paragraph.items);
    const wrapped = try wrap(arena, rendered);

    return std.mem.concat(arena, u8, &.{ "<p class=\"doc-paragraph\">", wrapped, "</p>\n" });
}

fn startsNewBlock(line: []const u8) bool {
    if (line.len == 0) return true;
    if (line[0] == '#' or line[0] == '|' or line[0] == '>') return true;
    if (text.isFenceLine(line)) return true;
    if (text.isListItem(line)) return true;
    return std.mem.startsWith(u8, line, ":::");
}

/// Break rendered text near 90 visible characters. Tags do not count.
fn wrap(arena: std.mem.Allocator, source: []const u8) ![]const u8 {
    var result: std.ArrayList(u8) = .empty;
    var position: usize = 0;

    while (position < source.len) {
        var visible: usize = 0;
        var last_space: ?usize = null;
        var last_visible: usize = position;
        var index: usize = position;

        while (index < source.len and visible < wrap_width) {
            if (source[index] == '<') {
                while (index < source.len and source[index] != '>') : (index += 1) {}
                if (index < source.len) index += 1;
                continue;
            }

            if (source[index] == ' ') last_space = index;

            last_visible = index;
            visible += 1;
            index += 1;
        }

        if (index >= source.len) {
            try result.appendSlice(arena, source[position..]);
            break;
        }

        var break_index: usize = last_visible;
        var skip_space = false;

        if (last_space) |space| {
            if (space >= position) {
                break_index = space;
                skip_space = true;
            }
        }

        const copy_length = if (skip_space)
            break_index - position
        else
            break_index - position + 1;

        try result.appendSlice(arena, source[position .. position + copy_length]);
        try result.append(arena, '\n');
        position = break_index + 1;
    }

    return result.toOwnedSlice(arena);
}

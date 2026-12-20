//! Renders a block quote. A quote that starts with `[!NOTE]` becomes a note box.

const std = @import("std");
const Context = @import("context.zig").Context;
const Reader = @import("reader.zig").Reader;
const RenderError = @import("errors.zig").RenderError;
const text = @import("text.zig");
const markdown = @import("markdown.zig");
const paragraph = @import("paragraph.zig");

pub fn render(
    ctx: *Context,
    input: *Reader,
    first_line: []const u8,
) RenderError![]const u8 {
    const arena = ctx.arena;

    if (!text.isQuoteLine(first_line)) {
        return paragraph.render(ctx, input, first_line);
    }

    var lines: std.ArrayList([]const u8) = .empty;
    try lines.append(arena, first_line);

    while (true) {
        const line = (try input.nextLine()) orelse break;

        if (text.isBlankLine(line)) break;

        if (!text.isQuoteLine(line)) {
            input.stash(line);
            break;
        }

        try lines.append(arena, line);
    }

    const first_inner = text.stripQuotePrefix(lines.items[0]);
    var rest: []const u8 = "";
    var is_alert = false;

    if (std.mem.startsWith(u8, first_inner, "[!")) {
        if (std.mem.indexOfScalar(u8, first_inner[2..], ']')) |offset| {
            const end = 2 + offset;

            if (end > 2) {
                const alert_type = first_inner[2..end];
                rest = text.trimStart(first_inner[end + 1 ..]);
                is_alert = std.mem.eql(u8, alert_type, "NOTE");
            }
        }
    }

    var inner: std.ArrayList(u8) = .empty;

    if (is_alert) {
        if (rest.len != 0) {
            try inner.appendSlice(arena, rest);
            try inner.append(arena, '\n');
        }

        for (lines.items[1..]) |line| {
            try inner.appendSlice(arena, text.stripQuotePrefix(line));
            try inner.append(arena, '\n');
        }
    } else {
        for (lines.items) |line| {
            try inner.appendSlice(arena, text.stripQuotePrefix(line));
            try inner.append(arena, '\n');
        }
    }

    var inner_reader = Reader.init(inner.items);
    const rendered = try markdown.render(ctx, &inner_reader);

    const open = if (is_alert)
        "<blockquote class=\"doc-quote doc-quote-note\" role=\"alert\">\n" ++
            "<p class=\"doc-quote-title\">Note</p>\n"
    else
        "<blockquote class=\"doc-quote\">\n";

    return std.mem.concat(arena, u8, &.{ open, rendered, "</blockquote>\n" });
}

//! Dispatches each block of the document to the matching renderer, and
//! collects the heading IDs before the first render.

const std = @import("std");
const Context = @import("context.zig").Context;
const Reader = @import("reader.zig").Reader;
const RenderError = @import("errors.zig").RenderError;
const text = @import("text.zig");
const headings = @import("headings.zig");
const heading = @import("heading.zig");
const paragraph = @import("paragraph.zig");
const list = @import("list.zig");
const table = @import("table.zig");
const codeblock = @import("codeblock.zig");
const quote = @import("quote.zig");
const details = @import("details.zig");

pub const ParsedHeading = struct {
    title: []const u8,
    level: usize,
    id: ?[]const u8,
};

pub fn render(ctx: *Context, input: *Reader) RenderError![]const u8 {
    const arena = ctx.arena;
    var result: std.ArrayList(u8) = .empty;

    while (true) {
        const line = (try input.nextLine()) orelse break;
        const content = text.trim(line);

        if (content.len == 0) continue;

        if (content[0] == '#') {
            const parsed = try parseHeading(content);
            try result.appendSlice(
                arena,
                try heading.render(ctx, parsed.title, parsed.level, parsed.id),
            );
            continue;
        }

        if (std.mem.eql(u8, content, ":::")) continue;

        if (details.parseDirective(content)) |title| {
            try result.appendSlice(arena, try details.render(ctx, input, title));
            continue;
        }

        if (text.isFenceLine(content)) {
            try result.appendSlice(arena, try codeblock.render(ctx, input, line));
            continue;
        }

        if (text.isListItem(content)) {
            try result.appendSlice(arena, try list.render(ctx, input, line));
            continue;
        }

        if (text.isTableLine(content)) {
            try result.appendSlice(arena, try table.render(ctx, input, content));
            continue;
        }

        if (text.isQuoteLine(content)) {
            try result.appendSlice(arena, try quote.render(ctx, input, line));
            continue;
        }

        try result.appendSlice(arena, try paragraph.render(ctx, input, line));
    }

    return result.toOwnedSlice(arena);
}

pub fn parseHeading(content: []const u8) RenderError!ParsedHeading {
    var level: usize = 0;
    while (level < content.len and content[level] == '#') : (level += 1) {}

    if (level > 4 or level >= content.len or content[level] != ' ') {
        std.debug.print("Unsupported Markdown heading: {s}\n", .{content});
        return error.UnsupportedHeading;
    }

    const title = text.trim(content[level + 1 ..]);

    if (title.len == 0) {
        std.debug.print("Empty heading.\n", .{});
        return error.EmptyHeading;
    }

    const extracted = try headings.extract(title);

    return .{ .title = extracted.title, .level = level, .id = extracted.id };
}

/// Read the document once and record every heading ID.
pub fn collectHeadingIds(ctx: *Context, input: *Reader) RenderError!void {
    try collectHeadingIdsIn(ctx, input, false);
}

fn collectHeadingIdsIn(ctx: *Context, input: *Reader, stop_at_close: bool) RenderError!void {
    while (true) {
        const line = (try input.readLine()) orelse {
            if (stop_at_close) {
                std.debug.print("Missing closing ::: for details block.\n", .{});
                return error.MissingDetailsClose;
            }

            return;
        };

        const content = text.trim(line);

        if (text.isFenceLine(content)) {
            while (true) {
                const code_line = input.readLineUnlimited() orelse break;
                if (text.isFenceLine(code_line)) break;
            }
            continue;
        }

        if (content.len == 0) continue;

        if (details.parseDirective(content) != null) {
            try collectHeadingIdsIn(ctx, input, true);
            continue;
        }

        if (stop_at_close and std.mem.eql(u8, content, ":::")) break;

        if (content[0] != '#') continue;

        var level: usize = 0;
        while (level < content.len and content[level] == '#') : (level += 1) {}

        if (level > 4 or level >= content.len or content[level] != ' ') continue;

        const title = text.trim(content[level + 1 ..]);
        if (title.len == 0) continue;

        const extracted = try headings.extract(title);

        if (extracted.id) |id| try ctx.registerHeading(id);
    }
}

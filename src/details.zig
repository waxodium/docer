//! Renders a `::: details "Title"` block.

const std = @import("std");
const Context = @import("context.zig").Context;
const Reader = @import("reader.zig").Reader;
const RenderError = @import("errors.zig").RenderError;
const text = @import("text.zig");
const html = @import("html.zig");
const heading = @import("heading.zig");
const markdown = @import("markdown.zig");
const paragraph = @import("paragraph.zig");
const list = @import("list.zig");
const table = @import("table.zig");
const quote = @import("quote.zig");
const codeblock = @import("codeblock.zig");

/// Read a details directive line and return its title.
pub fn parseDirective(line: []const u8) ?[]const u8 {
    var index: usize = 0;
    while (index < line.len and std.ascii.isWhitespace(line[index])) : (index += 1) {}

    if (!std.mem.startsWith(u8, line[index..], ":::")) return null;
    index += 3;

    if (index >= line.len or !std.ascii.isWhitespace(line[index])) return null;
    while (index < line.len and std.ascii.isWhitespace(line[index])) : (index += 1) {}

    if (!std.mem.startsWith(u8, line[index..], "details")) return null;
    index += 7;

    if (index < line.len and (std.ascii.isAlphanumeric(line[index]) or line[index] == '_')) {
        return null;
    }

    while (index < line.len and std.ascii.isWhitespace(line[index])) : (index += 1) {}

    if (index >= line.len or line[index] != '"') return null;
    index += 1;

    const title_start = index;
    while (index < line.len and line[index] != '"') : (index += 1) {}
    if (index >= line.len) return null;

    const title = line[title_start..index];
    index += 1;

    while (index < line.len and std.ascii.isWhitespace(line[index])) : (index += 1) {}
    if (index < line.len) return null;

    return title;
}

pub fn render(
    ctx: *Context,
    input: *Reader,
    title: []const u8,
) RenderError![]const u8 {
    const arena = ctx.arena;
    var result: std.ArrayList(u8) = .empty;

    try result.appendSlice(arena, "<details class=\"doc-details\">\n");
    try result.appendSlice(arena, "  <summary class=\"doc-details-summary\">");
    try result.appendSlice(arena, try html.escape(arena, title));
    try result.appendSlice(arena, "</summary>\n");
    try result.appendSlice(arena, "  <div class=\"doc-details-body\">\n");
    try result.appendSlice(
        arena,
        "  <button type=\"button\" class=\"doc-details-fold doc-details-fold-side\" onclick=\"collapseDetails(this)\" aria-label=\"Collapse section\"></button>\n",
    );
    try result.appendSlice(
        arena,
        "  <button type=\"button\" class=\"doc-details-fold doc-details-fold-top\" onclick=\"collapseDetails(this)\" aria-label=\"Collapse section\"></button>\n",
    );
    try result.appendSlice(
        arena,
        "  <button type=\"button\" class=\"doc-details-fold doc-details-fold-bottom\" onclick=\"collapseDetails(this)\" aria-label=\"Collapse section\"></button>\n",
    );

    while (true) {
        const line = (try input.nextLine()) orelse {
            std.debug.print("Missing closing ::: for details block.\n", .{});
            return error.MissingDetailsClose;
        };

        const content = text.trim(line);

        if (content.len == 0) continue;
        if (std.mem.eql(u8, content, ":::")) break;

        if (parseDirective(content)) |nested_title| {
            try result.appendSlice(arena, try render(ctx, input, nested_title));
            continue;
        }

        if (content[0] == '#') {
            const parsed = try markdown.parseHeading(content);
            try result.appendSlice(
                arena,
                try heading.render(ctx, parsed.title, parsed.level, parsed.id),
            );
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

    try result.appendSlice(
        arena,
        "  <button type=\"button\" class=\"doc-details-collapse\" onclick=\"collapseDetails(this)\">Collapse section</button>\n",
    );
    try result.appendSlice(arena, "  </div>\n");
    try result.appendSlice(arena, "</details>\n");

    return result.toOwnedSlice(arena);
}

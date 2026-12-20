//! Renders inline Markdown: links, bold, italic, inline code and escaped text.

const std = @import("std");
const Context = @import("context.zig").Context;
const html = @import("html.zig");
const headings = @import("headings.zig");

/// The largest inline content that the old C buffers accepted.
const max_content_length = 4096;

const LinkParts = struct {
    label: []const u8,
    url: []const u8,
    /// Index of the closing parenthesis.
    end: usize,
};

/// Render inline markup inside normal text.
pub fn render(ctx: *Context, text: []const u8) ![]const u8 {
    var result: std.ArrayList(u8) = .empty;
    try write(ctx, &result, text);
    return result.toOwnedSlice(ctx.arena);
}

/// Render inline markup inside a code block line. Code text escapes fewer characters.
pub fn renderCodeText(ctx: *Context, text: []const u8) ![]const u8 {
    var result: std.ArrayList(u8) = .empty;
    try writeCodeText(ctx, &result, text);
    return result.toOwnedSlice(ctx.arena);
}

fn write(ctx: *Context, result: *std.ArrayList(u8), text: []const u8) !void {
    const arena = ctx.arena;
    var index: usize = 0;

    while (index < text.len) {
        if (text[index] == '[') {
            if (linkParts(text, index)) |parts| {
                if (parts.label.len < max_content_length and
                    parts.url.len < max_content_length)
                {
                    if (isExternalUrl(parts.url)) {
                        try result.appendSlice(arena, "<a class=\"doc-link\" href=\"");
                        try result.appendSlice(arena, try html.escape(arena, parts.url));
                        try result.appendSlice(arena, "\" target=\"_self\" rel=\"noopener noreferrer\">");
                        try write(ctx, result, parts.label);
                        try result.appendSlice(arena, "</a>");
                        index = parts.end + 1;
                        continue;
                    }

                    if (parts.url.len > 0 and parts.url[0] == '#') {
                        checkHeadingLink(ctx, parts.url);
                        try result.appendSlice(arena, "<a class=\"doc-link\" href=\"");
                        try result.appendSlice(arena, try html.escape(arena, parts.url));
                        try result.appendSlice(arena, "\" target=\"_blank\">");
                        try write(ctx, result, parts.label);
                        try result.appendSlice(arena, "</a>");
                        index = parts.end + 1;
                        continue;
                    }
                }
            }
        }

        if (std.mem.startsWith(u8, text[index..], "***")) {
            if (std.mem.indexOf(u8, text[index + 3 ..], "***")) |offset| {
                const end = index + 3 + offset;
                const content = text[index + 3 .. end];

                if (content.len > 0 and content.len < max_content_length) {
                    try result.appendSlice(arena, "<strong><em>");
                    try write(ctx, result, content);
                    try result.appendSlice(arena, "</em></strong>");
                    index = end + 3;
                    continue;
                }
            }
        }

        if (std.mem.startsWith(u8, text[index..], "**")) {
            if (std.mem.indexOf(u8, text[index + 2 ..], "**")) |offset| {
                const end = index + 2 + offset;
                const content = text[index + 2 .. end];

                if (content.len > 0 and content.len < max_content_length) {
                    try result.appendSlice(arena, "<strong>");
                    try write(ctx, result, content);
                    try result.appendSlice(arena, "</strong>");
                    index = end + 2;
                    continue;
                }
            }
        }

        if (text[index] == '*') {
            if (std.mem.indexOfScalar(u8, text[index + 1 ..], '*')) |offset| {
                const end = index + 1 + offset;
                const content = text[index + 1 .. end];

                if (content.len > 0 and content.len < max_content_length) {
                    try result.appendSlice(arena, "<em>");
                    try write(ctx, result, content);
                    try result.appendSlice(arena, "</em>");
                    index = end + 1;
                    continue;
                }
            }
        }

        if (text[index] == '`') {
            if (std.mem.indexOfScalar(u8, text[index + 1 ..], '`')) |offset| {
                const end = index + 1 + offset;
                const content = text[index + 1 .. end];

                if (content.len > 0 and content.len < max_content_length) {
                    try result.appendSlice(arena, "<code class=\"doc-code\">");
                    try result.appendSlice(arena, try html.escape(arena, content));
                    try result.appendSlice(arena, "</code>");
                    index = end + 1;
                    continue;
                }
            }
        }

        try html.appendEscaped(result, arena, text[index], true);
        index += 1;
    }
}

fn writeCodeText(ctx: *Context, result: *std.ArrayList(u8), text: []const u8) !void {
    const arena = ctx.arena;
    var index: usize = 0;

    while (index < text.len) {
        if (text[index] == '[') {
            if (linkParts(text, index)) |parts| {
                if (parts.label.len < max_content_length and
                    parts.url.len < max_content_length)
                {
                    if (isExternalUrl(parts.url)) {
                        try result.appendSlice(arena, "<a class=\"doc-link\" href=\"");
                        try result.appendSlice(arena, try html.escape(arena, parts.url));
                        try result.appendSlice(arena, "\" target=\"_blank\" rel=\"noopener noreferrer\">");
                        try result.appendSlice(arena, try html.escapeCode(arena, parts.label));
                        try result.appendSlice(arena, "</a>");
                        index = parts.end + 1;
                        continue;
                    }

                    if (parts.url.len > 0 and parts.url[0] == '#') {
                        checkHeadingLink(ctx, parts.url);
                        try result.appendSlice(arena, "<a class=\"doc-link\" href=\"");
                        try result.appendSlice(arena, try html.escape(arena, parts.url));
                        try result.appendSlice(arena, "\" target=\"_blank\">");
                        try result.appendSlice(arena, try html.escapeCode(arena, parts.label));
                        try result.appendSlice(arena, "</a>");
                        index = parts.end + 1;
                        continue;
                    }
                }
            }
        }

        try html.appendEscaped(result, arena, text[index], false);
        index += 1;
    }
}

fn linkParts(text: []const u8, start: usize) ?LinkParts {
    const label_offset = std.mem.indexOfScalar(u8, text[start + 1 ..], ']') orelse return null;
    const label_end = start + 1 + label_offset;

    if (label_end + 1 >= text.len or text[label_end + 1] != '(') return null;

    const url_offset = std.mem.indexOfScalar(u8, text[label_end + 2 ..], ')') orelse return null;
    const url_end = label_end + 2 + url_offset;

    return .{
        .label = text[start + 1 .. label_end],
        .url = text[label_end + 2 .. url_end],
        .end = url_end,
    };
}

fn isExternalUrl(url: []const u8) bool {
    return std.mem.startsWith(u8, url, "https://") or
        std.mem.startsWith(u8, url, "http://");
}

fn checkHeadingLink(ctx: *Context, url: []const u8) void {
    const target = url[1..];

    if (!headings.isValidId(target)) {
        std.debug.print("Invalid heading link: {s}\n", .{url});
        ctx.link_error = true;
    } else if (!ctx.hasHeading(target)) {
        std.debug.print("Unknown heading ID: {s}\n", .{target});
        ctx.link_error = true;
    }
}

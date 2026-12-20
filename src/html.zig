//! Escapes text for HTML output.

const std = @import("std");

/// Escape text for HTML text and attribute values. Quotes are escaped too.
pub fn escape(arena: std.mem.Allocator, text: []const u8) ![]const u8 {
    return escapeWith(arena, text, true);
}

/// Escape text for HTML code and filenames. Quotes stay as they are.
pub fn escapeCode(arena: std.mem.Allocator, text: []const u8) ![]const u8 {
    return escapeWith(arena, text, false);
}

fn escapeWith(
    arena: std.mem.Allocator,
    text: []const u8,
    comptime escape_quotes: bool,
) ![]const u8 {
    for (text) |character| {
        if (needsEscape(character, escape_quotes)) {
            var result: std.ArrayList(u8) = .empty;
            for (text) |item| {
                try appendEscaped(&result, arena, item, escape_quotes);
            }
            return result.toOwnedSlice(arena);
        }
    }

    return text;
}

fn needsEscape(character: u8, comptime escape_quotes: bool) bool {
    return switch (character) {
        '&', '<', '>' => true,
        '"', '\'' => escape_quotes,
        else => false,
    };
}

pub fn appendEscaped(
    result: *std.ArrayList(u8),
    arena: std.mem.Allocator,
    character: u8,
    comptime escape_quotes: bool,
) !void {
    const replacement: ?[]const u8 = switch (character) {
        '&' => "&amp;",
        '<' => "&lt;",
        '>' => "&gt;",
        '"' => if (escape_quotes) "&quot;" else null,
        '\'' => if (escape_quotes) "&#39;" else null,
        else => null,
    };

    if (replacement) |written| {
        try result.appendSlice(arena, written);
    } else {
        try result.append(arena, character);
    }
}

/// Build the ` id="..."` attribute for a heading, or an empty string.
pub fn idAttribute(arena: std.mem.Allocator, id: ?[]const u8) ![]const u8 {
    const value = id orelse return "";
    if (value.len == 0) return "";

    return std.mem.concat(arena, u8, &.{ " id=\"", try escape(arena, value), "\"" });
}

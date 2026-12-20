//! Heading identifiers: syntax rules and extraction from a heading title.

const std = @import("std");
const text = @import("text.zig");

pub const max_id_length = 128;

pub const Extracted = struct {
    title: []const u8,
    id: ?[]const u8 = null,
};

/// A heading ID may hold letters, digits, dashes and underscores only.
pub fn isValidId(id: []const u8) bool {
    if (id.len == 0 or id.len >= max_id_length) return false;

    for (id) |character| {
        if (!std.ascii.isAlphanumeric(character) and character != '-' and character != '_') {
            return false;
        }
    }

    return true;
}

/// Split a heading title from its optional trailing `{#id}` part.
pub fn extract(title: []const u8) !Extracted {
    if (title.len == 0 or title[title.len - 1] != '}') {
        return .{ .title = title };
    }

    const open = std.mem.indexOf(u8, title, "{#") orelse {
        std.debug.print("Invalid heading ID: {s}\n", .{title});
        return error.InvalidHeadingId;
    };

    if (open == 0) {
        std.debug.print("Invalid heading ID: {s}\n", .{title});
        return error.InvalidHeadingId;
    }

    const id = title[open + 2 .. title.len - 1];

    if (!isValidId(id)) {
        std.debug.print("Invalid heading ID: {s}\n", .{title});
        return error.InvalidHeadingId;
    }

    const heading = text.trimEnd(title[0..open]);

    if (heading.len == 0) {
        std.debug.print("Empty heading.\n", .{});
        return error.EmptyHeading;
    }

    return .{ .title = heading, .id = id };
}

test "extract keeps a heading without an ID" {
    const result = try extract("Plain heading");
    try std.testing.expectEqualStrings("Plain heading", result.title);
    try std.testing.expect(result.id == null);
}

test "extract removes a heading ID" {
    const result = try extract("Usage {#usage}");
    try std.testing.expectEqualStrings("Usage", result.title);
    try std.testing.expectEqualStrings("usage", result.id.?);
}

test "isValidId rejects spaces and long IDs" {
    try std.testing.expect(!isValidId("two words"));
    try std.testing.expect(!isValidId(""));
    try std.testing.expect(isValidId("ok-id_1"));
}

//! Shared state for one conversion: the arena allocator, the known heading
//! IDs, and the link error flag.

const std = @import("std");

pub const max_heading_ids = 512;

pub const Context = struct {
    arena: std.mem.Allocator,
    heading_ids: std.ArrayList([]const u8) = .empty,
    link_error: bool = false,

    pub fn init(arena: std.mem.Allocator) Context {
        return .{ .arena = arena };
    }

    pub fn hasHeading(self: *const Context, id: []const u8) bool {
        for (self.heading_ids.items) |known| {
            if (std.mem.eql(u8, known, id)) return true;
        }

        return false;
    }

    /// Record a heading ID. A duplicate or an overflow is an error.
    pub fn registerHeading(self: *Context, id: []const u8) !void {
        if (self.hasHeading(id)) {
            std.debug.print("Duplicate heading ID: {s}\n", .{id});
            return error.DuplicateHeadingId;
        }

        if (self.heading_ids.items.len >= max_heading_ids) {
            std.debug.print("Too many heading IDs.\n", .{});
            return error.TooManyHeadingIds;
        }

        try self.heading_ids.append(self.arena, id);
    }
};

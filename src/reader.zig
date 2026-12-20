//! Reads the document one line at a time from a byte slice.
//!
//! A reader keeps one line in a pending slot so a block parser can look at a
//! line that belongs to the next block and give it back.

const std = @import("std");

/// The longest line the reader accepts. This matches the old C buffer of 4096 bytes.
pub const max_line_length = 4094;

pub const Error = error{LineTooLong};

pub const Reader = struct {
    data: []const u8,
    position: usize = 0,
    pending: ?[]const u8 = null,

    pub fn init(data: []const u8) Reader {
        return .{ .data = data };
    }

    /// Read the next line and keep the length limit.
    pub fn readLine(self: *Reader) Error!?[]const u8 {
        const raw = self.takeRaw() orelse return null;
        if (raw.len > max_line_length) {
            std.debug.print("Input line exceeds maximum length.\n", .{});
            return error.LineTooLong;
        }
        return stripCarriageReturn(raw);
    }

    /// Read the next line without a length limit. Code blocks need this.
    pub fn readLineUnlimited(self: *Reader) ?[]const u8 {
        const raw = self.takeRaw() orelse return null;
        return stripCarriageReturn(raw);
    }

    /// Read the next line, or the previous stashed line when there is one.
    pub fn nextLine(self: *Reader) Error!?[]const u8 {
        if (self.pending) |line| {
            self.pending = null;
            return line;
        }
        return self.readLine();
    }

    /// Same as `nextLine`, but without a length limit.
    pub fn nextLineUnlimited(self: *Reader) ?[]const u8 {
        if (self.pending) |line| {
            self.pending = null;
            return line;
        }
        return self.readLineUnlimited();
    }

    /// Give a line back so the next read returns it first.
    pub fn stash(self: *Reader, line: []const u8) void {
        self.pending = line;
    }

    fn takeRaw(self: *Reader) ?[]const u8 {
        if (self.position >= self.data.len) return null;

        const rest = self.data[self.position..];

        if (std.mem.indexOfScalar(u8, rest, '\n')) |index| {
            self.position += index + 1;
            return rest[0..index];
        }

        self.position = self.data.len;
        return rest;
    }
};

fn stripCarriageReturn(line: []const u8) []const u8 {
    if (line.len > 0 and line[line.len - 1] == '\r') {
        return line[0 .. line.len - 1];
    }
    return line;
}

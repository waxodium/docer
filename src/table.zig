//! Renders a pipe table with a separator row that sets the column alignment.

const std = @import("std");
const Context = @import("context.zig").Context;
const Reader = @import("reader.zig").Reader;
const RenderError = @import("errors.zig").RenderError;
const text = @import("text.zig");
const formatting = @import("inline.zig");

pub const max_columns = 64;

const Alignment = enum { left, center, right };

const Row = struct {
    cells: [max_columns][]const u8 = undefined,
    count: usize = 0,

    fn slice(self: *const Row) []const []const u8 {
        return self.cells[0..self.count];
    }
};

pub fn render(
    ctx: *Context,
    input: *Reader,
    header_line: []const u8,
) RenderError![]const u8 {
    const arena = ctx.arena;

    const header = parseRow(arena, header_line) catch |err| switch (err) {
        error.InvalidRow => {
            std.debug.print("Invalid table header: {s}\n", .{header_line});
            return error.InvalidTable;
        },
        else => |failure| return failure,
    };

    const separator_line = (try input.readLine()) orelse {
        std.debug.print("Missing table separator.\n", .{});
        return error.InvalidTable;
    };

    const separator = parseRow(arena, separator_line) catch |err| switch (err) {
        error.InvalidRow => {
            std.debug.print("Invalid table separator: {s}\n", .{separator_line});
            return error.InvalidTable;
        },
        else => |failure| return failure,
    };

    if (separator.count != header.count) {
        std.debug.print(
            "Table separator column count mismatch: got {d}, expected {d}: {s}\n",
            .{ separator.count, header.count, separator_line },
        );
        return error.InvalidTable;
    }

    var alignments: [max_columns]Alignment = undefined;

    for (separator.slice(), 0..) |cell, index| {
        alignments[index] = parseAlignment(cell) orelse {
            std.debug.print("Invalid table separator.\n", .{});
            return error.InvalidTable;
        };
    }

    var result: std.ArrayList(u8) = .empty;
    try result.appendSlice(arena, "<table class=\"doc-table\">\n<thead>\n<tr>\n");

    for (header.slice(), 0..) |cell, index| {
        try result.appendSlice(arena, "<th class=\"doc-th\" style=\"");
        try result.appendSlice(arena, alignmentStyle(alignments[index]));
        try result.appendSlice(arena, "\">");
        try result.appendSlice(arena, try formatting.render(ctx, cell));
        try result.appendSlice(arena, "</th>\n");
    }

    try result.appendSlice(arena, "</tr>\n</thead>\n<tbody>\n");

    while (true) {
        const line = (try input.nextLine()) orelse break;

        if (!text.isTableLine(line)) {
            input.stash(line);
            break;
        }

        const row = parseRow(arena, line) catch |err| switch (err) {
            error.InvalidRow => {
                std.debug.print("Invalid table row: {s}\n", .{line});
                return error.InvalidTable;
            },
            else => |failure| return failure,
        };

        if (row.count != header.count) {
            std.debug.print(
                "Table row column count mismatch: got {d}, expected {d}: {s}\n",
                .{ row.count, header.count, line },
            );
            return error.InvalidTable;
        }

        try result.appendSlice(arena, "<tr>\n");

        for (row.slice(), 0..) |cell, index| {
            try result.appendSlice(arena, "<td class=\"doc-td\" style=\"");
            try result.appendSlice(arena, alignmentStyle(alignments[index]));
            try result.appendSlice(arena, "\"><div class=\"doc-cell-content\">");
            try result.appendSlice(arena, try formatting.render(ctx, cell));
            try result.appendSlice(arena, "</div></td>\n");
        }

        try result.appendSlice(arena, "</tr>\n");
    }

    try result.appendSlice(arena, "</tbody>\n</table>\n");
    return result.toOwnedSlice(arena);
}

fn parseRow(arena: std.mem.Allocator, line: []const u8) !Row {
    const trimmed = text.trim(line);

    if (trimmed.len == 0 or trimmed[0] != '|' or trimmed[trimmed.len - 1] != '|') {
        return error.InvalidRow;
    }

    const inner: []const u8 = if (trimmed.len >= 2)
        trimmed[1 .. trimmed.len - 1]
    else
        "";

    var row: Row = .{};
    var start: usize = 0;

    while (true) {
        if (row.count >= max_columns) return error.InvalidRow;

        var separator: ?usize = null;
        var cursor: usize = start;

        while (cursor < inner.len) {
            if (inner[cursor] == '\\' and cursor + 1 < inner.len and inner[cursor + 1] == '|') {
                cursor += 2;
                continue;
            }

            if (inner[cursor] == '|') {
                var starts_inline_code = false;

                if (cursor > start and inner[cursor - 1] == '`') {
                    if (cursor == start + 1) {
                        starts_inline_code = true;
                    } else if (inner[cursor - 2] != '\\') {
                        starts_inline_code = true;
                    }
                }

                if (starts_inline_code) {
                    cursor += 2;
                    continue;
                }

                separator = cursor;
                break;
            }

            cursor += 1;
        }

        const cell_text = if (separator) |position| inner[start..position] else inner[start..];
        row.cells[row.count] = try unescapeCell(arena, cell_text);
        row.count += 1;

        const position = separator orelse break;
        start = position + 1;
    }

    return row;
}

fn unescapeCell(arena: std.mem.Allocator, cell: []const u8) ![]const u8 {
    if (std.mem.indexOf(u8, cell, "\\|") == null) return text.trim(cell);

    var result: std.ArrayList(u8) = .empty;
    var index: usize = 0;

    while (index < cell.len) {
        if (cell[index] == '\\' and index + 1 < cell.len and cell[index + 1] == '|') {
            try result.append(arena, '|');
            index += 2;
        } else {
            try result.append(arena, cell[index]);
            index += 1;
        }
    }

    return text.trim(try result.toOwnedSlice(arena));
}

fn parseAlignment(cell: []const u8) ?Alignment {
    if (cell.len == 0) return null;

    var start: usize = 0;
    var end: usize = cell.len;
    var left = false;
    var right = false;

    if (cell[start] == ':') {
        left = true;
        start += 1;
    }

    if (end > start and cell[end - 1] == ':') {
        right = true;
        end -= 1;
    }

    if (end - start < 3) return null;

    for (cell[start..end]) |character| {
        if (character != '-') return null;
    }

    if (left and right) return .center;
    if (right) return .right;
    return .left;
}

fn alignmentStyle(alignment: Alignment) []const u8 {
    return switch (alignment) {
        .center => "text-align: center;",
        .right => "text-align: right;",
        .left => "text-align: left;",
    };
}

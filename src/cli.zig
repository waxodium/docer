//! Reads the command line.

const std = @import("std");

pub const Options = struct {
    input: []const u8,
    output: []const u8,
    style: ?[]const u8 = null,
    highlight: ?[]const u8 = null,
};

pub const Error = error{ InvalidArguments, OutOfMemory };

pub fn parse(arena: std.mem.Allocator, args: std.process.Args) Error!Options {
    var iterator = try args.iterateAllocator(arena);
    defer iterator.deinit();

    const program = if (iterator.next()) |first|
        try arena.dupe(u8, first)
    else
        "docer";

    var input: ?[]const u8 = null;
    var output: ?[]const u8 = null;
    var style: ?[]const u8 = null;
    var highlight: ?[]const u8 = null;

    while (iterator.next()) |argument| {
        const value = try arena.dupe(u8, argument);

        if (std.mem.eql(u8, value, "-s") or std.mem.eql(u8, value, "--style")) {
            if (style != null) return usage(program);

            const path = iterator.next() orelse return usage(program);
            style = try arena.dupe(u8, path);
            continue;
        }

        if (std.mem.eql(u8, value, "-j") or
            std.mem.eql(u8, value, "--js") or
            std.mem.eql(u8, value, "--highlight"))
        {
            if (highlight != null) return usageWithHighlight(program);

            const path = iterator.next() orelse return usageWithHighlight(program);
            highlight = try arena.dupe(u8, path);
            continue;
        }

        if (input == null) {
            input = value;
        } else if (output == null) {
            output = value;
        } else {
            return usage(program);
        }
    }

    const input_path = input orelse return usage(program);
    const output_path = output orelse return usage(program);

    return .{
        .input = input_path,
        .output = output_path,
        .style = style,
        .highlight = highlight,
    };
}

fn usage(program: []const u8) Error {
    std.debug.print("Usage: {s} <input.md> <output.html> [-s <style.css>]\n", .{program});
    return error.InvalidArguments;
}

fn usageWithHighlight(program: []const u8) Error {
    std.debug.print(
        "Usage: {s} <input.md> <output.html> [-s <style.css>] [-j <highlight.js>]\n",
        .{program},
    );
    return error.InvalidArguments;
}

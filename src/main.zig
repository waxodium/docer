//! docer: turns one Markdown document into one HTML page.
//!
//! Usage: docer <input.md> <output.html> [-s <style.css>] [-j <highlight.js>]

const std = @import("std");
const cli = @import("cli.zig");
const Context = @import("context.zig").Context;
const Reader = @import("reader.zig").Reader;
const document = @import("document.zig");
const markdown = @import("markdown.zig");

const default_highlight_path = "src/highlight.js";

pub fn main(init: std.process.Init) !u8 {
    const arena = init.arena.allocator();
    const io = init.io;

    const options = cli.parse(arena, init.minimal.args) catch |err| switch (err) {
        error.InvalidArguments => return 1,
        else => return err,
    };

    const directory = std.Io.Dir.cwd();

    const input = directory.readFileAlloc(io, options.input, arena, .unlimited) catch |err| {
        std.debug.print("Cannot open input: {s}: {t}\n", .{ options.input, err });
        return 1;
    };

    const style: ?[]const u8 = if (options.style) |path|
        directory.readFileAlloc(io, path, arena, .unlimited) catch {
            std.debug.print("Cannot open CSS file: {s}\n", .{path});
            return 1;
        }
    else
        null;

    const highlight_path = options.highlight orelse default_highlight_path;
    const highlight_js: ?[]const u8 = directory.readFileAlloc(
        io,
        highlight_path,
        arena,
        .unlimited,
    ) catch blk: {
        if (options.highlight != null) {
            std.debug.print("Cannot open highlight.js file.\n", .{});
            return 1;
        }

        break :blk null;
    };

    var context = Context.init(arena);

    {
        var heading_reader = Reader.init(input);
        markdown.collectHeadingIds(&context, &heading_reader) catch |err| switch (err) {
            error.OutOfMemory => return err,
            else => {
                std.debug.print("Documentation generation failed.\n", .{});
                return 1;
            },
        };
    }

    var page: std.ArrayList(u8) = .empty;
    try page.appendSlice(arena, try document.renderStart(&context, style));

    {
        var body_reader = Reader.init(input);
        const body = markdown.render(&context, &body_reader) catch |err| switch (err) {
            error.OutOfMemory => return err,
            else => {
                std.debug.print("Documentation generation failed.\n", .{});
                return 1;
            },
        };

        try page.appendSlice(arena, body);
    }

    if (context.link_error) {
        std.debug.print("Documentation generation failed.\n", .{});
        return 1;
    }

    try page.appendSlice(arena, try document.renderEnd(&context, highlight_js));

    directory.writeFile(io, .{ .sub_path = options.output, .data = page.items }) catch |err| {
        std.debug.print("Cannot open output: {s}: {t}\n", .{ options.output, err });
        return 1;
    };

    return 0;
}

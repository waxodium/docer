//! Renders a heading. A level 1 heading becomes the document header.

const std = @import("std");
const Context = @import("context.zig").Context;
const RenderError = @import("errors.zig").RenderError;
const html = @import("html.zig");
const formatting = @import("inline.zig");

pub fn render(
    ctx: *Context,
    title: []const u8,
    level: usize,
    id: ?[]const u8,
) RenderError![]const u8 {
    const arena = ctx.arena;
    const body = try formatting.render(ctx, title);
    const attribute = try html.idAttribute(arena, id);

    if (level == 1) {
        return std.mem.concat(arena, u8, &.{
            "<header class=\"doc-header\">\n  <h1",
            attribute,
            " class=\"doc-title\">",
            body,
            "</h1>\n</header>\n",
        });
    }

    const open = try std.fmt.allocPrint(arena, "<h{d}", .{level});
    const class = try std.fmt.allocPrint(arena, " class=\"doc-heading doc-h{d}\">", .{level});
    const close = try std.fmt.allocPrint(arena, "</h{d}>\n", .{level});

    return std.mem.concat(arena, u8, &.{ open, attribute, class, body, close });
}

//! Renders a fenced code block. A fence can carry a language and a filename,
//! as in "```bem:hello.bem".

const std = @import("std");
const Context = @import("context.zig").Context;
const Reader = @import("reader.zig").Reader;
const RenderError = @import("errors.zig").RenderError;
const text = @import("text.zig");
const html = @import("html.zig");
const formatting = @import("inline.zig");

const max_part_length = 4095;

const Fence = struct {
    language: []const u8,
    filename: []const u8,
};

const KnownLanguage = struct {
    identifier: []const u8,
    name: []const u8,
};

const known_languages = [_]KnownLanguage{
    .{ .identifier = "c", .name = "C" },
    .{ .identifier = "bem", .name = "BEM" },
    .{ .identifier = "txt", .name = "Txt" },
    .{ .identifier = "assembly", .name = "Assembly" },
    .{ .identifier = "asm", .name = "Assembly" },
    .{ .identifier = "sh", .name = "Shell" },
    .{ .identifier = "shell", .name = "Shell" },
    .{ .identifier = "bash", .name = "Shell" },
    .{ .identifier = "zsh", .name = "Shell" },
};

pub fn render(
    ctx: *Context,
    input: *Reader,
    opening_line: []const u8,
) RenderError![]const u8 {
    const arena = ctx.arena;

    const fence = parseFence(opening_line) orelse {
        std.debug.print("Invalid code block.\n", .{});
        return error.InvalidCodeBlock;
    };

    const is_shell = isShellLanguage(fence.language);
    const filename = if (is_shell) "" else fence.filename;

    var result: std.ArrayList(u8) = .empty;

    if (is_shell) {
        try result.appendSlice(
            arena,
            "<div class=\"doc-code-block gb-code-block doc-shell\" data-code-editor data-no-highlight>\n",
        );
    } else {
        try result.appendSlice(
            arena,
            "<div class=\"doc-code-block gb-code-block\" data-code-editor>\n",
        );
    }

    try result.appendSlice(arena, "<div class=\"doc-code-title gb-code-header\">\n");

    if (filename.len != 0) {
        try result.appendSlice(arena, "<span class=\"doc-code-filename gb-filename\">");
        try result.appendSlice(arena, try html.escapeCode(arena, filename));
        try result.appendSlice(arena, "</span>\n");
    } else if (fence.language.len != 0) {
        const name = knownLanguageName(fence.language) orelse
            try startCaseLabel(arena, fence.language);

        try result.appendSlice(arena, "<span class=\"doc-code-filename gb-filename\">");
        try result.appendSlice(arena, try html.escapeCode(arena, name));
        try result.appendSlice(arena, "</span>\n");
    }

    try result.appendSlice(
        arena,
        "<button type=\"button\" class=\"doc-code-copy gb-copy-btn\" onclick=\"copyCode(this)\">Copy</button>\n",
    );
    try result.appendSlice(arena, "</div>\n");
    try result.appendSlice(arena, "<div class=\"doc-editor-shell\">\n");

    if (!is_shell) {
        try result.appendSlice(
            arena,
            "<div class=\"doc-gutter gb-gutter\" aria-hidden=\"true\"></div>\n",
        );
    }

    try result.appendSlice(arena, "<pre><code");

    if (fence.language.len != 0 and !is_shell) {
        try result.appendSlice(arena, " class=\"language-");
        try result.appendSlice(arena, try html.escape(arena, fence.language));
        try result.appendSlice(arena, "\"");
    }

    try result.appendSlice(arena, ">");

    var first_content_line = true;

    while (true) {
        const line = input.nextLineUnlimited() orelse break;
        if (text.isFenceLine(line)) break;

        if (!first_content_line) try result.append(arena, '\n');
        first_content_line = false;

        try result.appendSlice(arena, try formatting.renderCodeText(ctx, line));
    }

    try result.appendSlice(arena, "</code></pre>\n</div>\n</div>\n");
    return result.toOwnedSlice(arena);
}

fn parseFence(line: []const u8) ?Fence {
    var index: usize = 0;
    while (index < line.len and (line[index] == ' ' or line[index] == '\t')) : (index += 1) {}

    const fence_start = index;
    while (index < line.len and line[index] == '`') : (index += 1) {}
    if (index == fence_start) return null;

    while (index < line.len and std.ascii.isWhitespace(line[index])) : (index += 1) {}

    const word_start = index;
    var end = index;
    while (end < line.len and !std.ascii.isWhitespace(line[end])) : (end += 1) {}

    var language: []const u8 = line[word_start..end];
    var filename: []const u8 = "";

    if (std.mem.indexOfScalar(u8, line[word_start..], ':')) |offset| {
        const colon = word_start + offset;

        if (colon < end) {
            language = line[word_start..colon];
            filename = line[colon + 1 .. end];
        }
    }

    if (language.len > max_part_length) language = language[0..max_part_length];
    if (filename.len > max_part_length) filename = filename[0..max_part_length];

    return .{ .language = language, .filename = filename };
}

fn isShellLanguage(language: []const u8) bool {
    return std.mem.eql(u8, language, "sh") or
        std.mem.eql(u8, language, "shell") or
        std.mem.eql(u8, language, "bash") or
        std.mem.eql(u8, language, "zsh");
}

fn knownLanguageName(language: []const u8) ?[]const u8 {
    for (known_languages) |known| {
        if (std.mem.eql(u8, known.identifier, language)) return known.name;
    }

    return null;
}

fn startCaseLabel(arena: std.mem.Allocator, language: []const u8) ![]const u8 {
    var result: std.ArrayList(u8) = .empty;
    var at_word_start = true;

    for (language) |character| {
        if (character == '-' or character == '_') {
            try result.append(arena, ' ');
            at_word_start = true;
        } else {
            const current = if (at_word_start and std.ascii.isAlphabetic(character))
                std.ascii.toUpper(character)
            else
                character;

            try result.append(arena, current);
            at_word_start = current == ' ';
        }
    }

    return result.toOwnedSlice(arena);
}

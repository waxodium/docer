//! Small helpers that classify and trim Markdown lines.

const std = @import("std");

fn isSpace(character: u8) bool {
    return std.ascii.isWhitespace(character);
}

/// Remove leading and trailing whitespace.
pub fn trim(line: []const u8) []const u8 {
    var start: usize = 0;
    while (start < line.len and isSpace(line[start])) : (start += 1) {}
    var end: usize = line.len;
    while (end > start and isSpace(line[end - 1])) : (end -= 1) {}
    return line[start..end];
}

/// Remove trailing whitespace only.
pub fn trimEnd(line: []const u8) []const u8 {
    var end: usize = line.len;
    while (end > 0 and isSpace(line[end - 1])) : (end -= 1) {}
    return line[0..end];
}

/// Remove leading spaces and tabs only.
pub fn trimStart(line: []const u8) []const u8 {
    var start: usize = 0;
    while (start < line.len and (line[start] == ' ' or line[start] == '\t')) : (start += 1) {}
    return line[start..];
}

/// Count the leading indentation width. One tab counts as four spaces.
pub fn leadingSpaces(line: []const u8) usize {
    var width: usize = 0;
    var index: usize = 0;
    while (index < line.len and (line[index] == ' ' or line[index] == '\t')) : (index += 1) {
        width += if (line[index] == '\t') 4 else 1;
    }
    return width;
}

/// Count the leading indentation characters.
pub fn leadingPrefixChars(line: []const u8) usize {
    var index: usize = 0;
    while (index < line.len and (line[index] == ' ' or line[index] == '\t')) : (index += 1) {}
    return index;
}

/// True when the line is a list item with exactly this indentation width.
pub fn isListItemAt(line: []const u8, indent: usize) bool {
    if (leadingSpaces(line) != indent) return false;
    const chars = leadingPrefixChars(line);
    return chars + 1 < line.len and line[chars] == '-' and line[chars + 1] == ' ';
}

pub fn isListItem(line: []const u8) bool {
    return line.len >= 2 and line[0] == '-' and line[1] == ' ';
}

pub fn isFenceLine(line: []const u8) bool {
    const content = trim(line);
    return std.mem.startsWith(u8, content, "```");
}

pub fn isTableLine(line: []const u8) bool {
    return line.len > 0 and line[0] == '|';
}

pub fn isQuoteLine(line: []const u8) bool {
    var index: usize = 0;
    while (index < line.len and (line[index] == ' ' or line[index] == '\t')) : (index += 1) {}
    return index < line.len and line[index] == '>';
}

pub fn isBlankLine(line: []const u8) bool {
    return trimStart(line).len == 0;
}

/// Remove the quote marker and one following space.
pub fn stripQuotePrefix(line: []const u8) []const u8 {
    var index: usize = 0;
    while (index < line.len and (line[index] == ' ' or line[index] == '\t')) : (index += 1) {}
    if (index < line.len and line[index] == '>') index += 1;
    if (index < line.len and line[index] == ' ') index += 1;
    return line[index..];
}

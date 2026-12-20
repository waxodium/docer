//! Builds the page frame: the HTML head, the body opening, and the closing
//! script block.

const std = @import("std");
const Context = @import("context.zig").Context;

const page_head =
    "<!DOCTYPE html>\n" ++
    "<html lang=\"en\">\n" ++
    "<head>\n" ++
    "  <meta charset=\"UTF-8\">\n" ++
    "  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n" ++
    "  <title>BEM Documentation</title>\n";

const page_body_open =
    "</head>\n" ++
    "<body class=\"doc-body\">\n" ++
    "  <div class=\"doc-container\">\n";

const page_script =
    "function copyCode(button) {\n" ++
    "  const block = button.closest('.gb-code-block, .doc-code-block');\n" ++
    "  const code = block.querySelector('code');\n" ++
    "  navigator.clipboard.writeText(code.textContent);\n" ++
    "  button.textContent = 'Copied';\n" ++
    "  setTimeout(() => button.textContent = 'Copy', 1500);\n" ++
    "}\n" ++
    "function collapseDetails(button) {\n" ++
    "  const details = button.closest('details');\n" ++
    "  if (details) { details.open = false; }\n" ++
    "}\n" ++
    "document.querySelectorAll('[data-code-editor]').forEach((block) => {\n" ++
    "  const codeEl = block.querySelector('code');\n" ++
    "  const gutter = block.querySelector('.gb-gutter');\n" ++
    "  if (!codeEl) { return; }\n" ++
    "  if (window.hljs && !block.hasAttribute('data-no-highlight')) { hljs.highlightElement(codeEl); }\n" ++
    "  if (!gutter) { return; }\n" ++
    "  const lines = codeEl.textContent.split('\\n').length;\n" ++
    "  gutter.textContent = Array.from({ length: lines }, (_, i) => i + 1).join('\\n');\n" ++
    "});\n" ++
    "  </script>\n" ++
    "  </div>\n" ++
    "</body>\n" ++
    "</html>\n";

/// Build the page head. With a style sheet its content is inlined.
pub fn renderStart(ctx: *Context, style: ?[]const u8) ![]const u8 {
    const arena = ctx.arena;
    var result: std.ArrayList(u8) = .empty;

    try result.appendSlice(arena, page_head);

    if (style) |css| {
        try result.appendSlice(arena, "  <style>\n");
        try result.appendSlice(arena, css);
        try result.appendSlice(arena, "\n  </style>\n");
    } else {
        try result.appendSlice(arena, "  <link rel=\"stylesheet\" href=\"styles.css\">\n");
    }

    try result.appendSlice(arena, page_body_open);
    return result.toOwnedSlice(arena);
}

/// Build the closing script block. Without highlight JavaScript, the page
/// still gets the copy and collapse helpers.
pub fn renderEnd(ctx: *Context, highlight_js: ?[]const u8) ![]const u8 {
    const arena = ctx.arena;
    var result: std.ArrayList(u8) = .empty;

    try result.appendSlice(arena, "  <script>\n");

    if (highlight_js) |script| {
        try result.appendSlice(arena, script);
        try result.append(arena, '\n');
    }

    try result.appendSlice(arena, page_script);
    return result.toOwnedSlice(arena);
}

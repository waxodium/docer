#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>

#define MAX_LINE 4096
#define MAX_COLUMNS 64
#define MAX_HEADING_IDS 512
#define MAX_ID_LENGTH 128

typedef enum {
    ALIGN_LEFT,
    ALIGN_CENTER,
    ALIGN_RIGHT
} ColumnAlignment;

static char pending_line[MAX_LINE];
static int has_pending_line;
static char *highlight_js_content = NULL;
static size_t highlight_js_length = 0;
static char heading_ids[MAX_HEADING_IDS][MAX_ID_LENGTH];
static size_t heading_id_count;
static int link_error;



static char *trim(char *text)
{
    char *end;

    while (isspace((unsigned char)*text)) {
        text++;
    }

    end = text + strlen(text);

    while (end > text && isspace((unsigned char)end[-1])) {
        end--;
    }

    *end = '\0';

    return text;
}


static int read_line(FILE *in, char *line, size_t capacity)
{
    size_t length;
    int ch;

    if (fgets(line, (int)capacity, in) == NULL) {
        return ferror(in) ? -1 : 0;
    }

    length = strlen(line);

    if (length > 0 && line[length - 1] == '\n') {
        line[--length] = '\0';
    } else if (!feof(in)) {
        ch = fgetc(in);

        if (ch != '\n' && ch != EOF) {
            while (ch != '\n' && ch != EOF) {
                ch = fgetc(in);
            }

            return -1;
        }
    }

    if (length > 0 && line[length - 1] == '\r') {
        line[--length] = '\0';
    }

    return 1;
}


static int next_line(FILE *in, char *line, size_t capacity)
{
    if (has_pending_line) {
        strcpy(line, pending_line);
        has_pending_line = 0;
        return 1;
    }

    return read_line(in, line, capacity);
}


static void stash_line(const char *line)
{
    strcpy(pending_line, line);
    has_pending_line = 1;
}


static int read_line_dynamic(FILE *in, char **buffer, size_t *capacity)
{
    size_t length = 0;
    int ch;

    if (*buffer == NULL) {
        *capacity = 256;
        *buffer = malloc(*capacity);

        if (*buffer == NULL) {
            return -1;
        }
    }

    ch = fgetc(in);

    if (ch == EOF) {
        return ferror(in) ? -1 : 0;
    }

    while (ch != EOF && ch != '\n') {
        if (length + 1 >= *capacity) {
            char *grown;
            size_t new_capacity = *capacity * 2;

            grown = realloc(*buffer, new_capacity);

            if (grown == NULL) {
                return -1;
            }

            *buffer = grown;
            *capacity = new_capacity;
        }

        (*buffer)[length++] = (char)ch;
        ch = fgetc(in);
    }

    if (ferror(in)) {
        return -1;
    }

    if (length > 0 && (*buffer)[length - 1] == '\r') {
        length--;
    }

    (*buffer)[length] = '\0';
    return 1;
}


static int next_line_dynamic(FILE *in, char **buffer, size_t *capacity)
{
    size_t length;

    if (!has_pending_line) {
        return read_line_dynamic(in, buffer, capacity);
    }

    length = strlen(pending_line);

    if (length + 1 > *capacity) {
        char *grown = realloc(*buffer, length + 1);

        if (grown == NULL) {
            return -1;
        }

        *buffer = grown;
        *capacity = length + 1;
    }

    memcpy(*buffer, pending_line, length + 1);
    has_pending_line = 0;
    return 1;
}


static void write_escaped(FILE *out, const char *text)
{
    while (*text) {
        switch (*text) {
            case '&':
                fputs("&amp;", out);
                break;

            case '<':
                fputs("&lt;", out);
                break;

            case '>':
                fputs("&gt;", out);
                break;

            case '"':
                fputs("&quot;", out);
                break;

            case '\'':
                fputs("&#39;", out);
                break;

            default:
                fputc((unsigned char)*text, out);
                break;
        }

        text++;
    }
}



static const char *find_closing(
    const char *start,
    const char *closing
)
{
    return strstr(start, closing);
}


static int is_valid_heading_id(const char *text, size_t length)
{
    size_t i;

    if (length == 0 || length >= MAX_ID_LENGTH) {
        return 0;
    }

    for (i = 0; i < length; i++) {
        unsigned char ch = (unsigned char)text[i];

        if (!isalnum(ch) && ch != '-' && ch != '_') {
            return 0;
        }
    }

    return 1;
}


static int extract_heading_id(char *title, char *id, int *has_id)
{
    size_t length = strlen(title);
    char *open;
    size_t id_length;

    *has_id = 0;
    id[0] = '\0';

    if (length == 0 || title[length - 1] != '}') {
        return 1;
    }

    open = strstr(title, "{#");

    if (open == NULL || open == title) {
        fprintf(stderr, "Invalid heading ID: %s\n", title);
        return 0;
    }

    id_length = length - (size_t)(open + 2 - title) - 1;

    if (!is_valid_heading_id(open + 2, id_length)) {
        fprintf(stderr, "Invalid heading ID: %s\n", title);
        return 0;
    }

    memcpy(id, open + 2, id_length);
    id[id_length] = '\0';

    *open = '\0';
    {
        char *end = open;

        while (end > title && isspace((unsigned char)end[-1])) {
            end--;
        }

        *end = '\0';
    }

    if (*title == '\0') {
        fprintf(stderr, "Empty heading.\n");
        return 0;
    }

    *has_id = 1;
    return 1;
}


static int has_heading_id(const char *id)
{
    size_t i;

    for (i = 0; i < heading_id_count; i++) {
        if (strcmp(heading_ids[i], id) == 0) {
            return 1;
        }
    }

    return 0;
}


static int register_heading_id(const char *id)
{
    if (has_heading_id(id)) {
        fprintf(stderr, "Duplicate heading ID: %s\n", id);
        return 0;
    }

    if (heading_id_count >= MAX_HEADING_IDS) {
        fprintf(stderr, "Too many heading IDs.\n");
        return 0;
    }

    strcpy(heading_ids[heading_id_count], id);
    heading_id_count++;
    return 1;
}


static void write_inline(FILE *out, const char *text)
{
    while (*text) {

        if (*text == '[') {
            const char *label_end = strchr(text + 1, ']');

            if (label_end != NULL && label_end[1] == '(') {
                const char *url_end = strchr(label_end + 2, ')');

                if (url_end != NULL) {
                    char label[MAX_LINE];
                    char url[MAX_LINE];

                    size_t label_length =
                        (size_t)(label_end - text - 1);

                    size_t url_length =
                        (size_t)(url_end - label_end - 2);

                    if (label_length < sizeof(label) &&
                        url_length < sizeof(url)) {

                        memcpy(label, text + 1, label_length);
                        label[label_length] = '\0';

                        memcpy(url, label_end + 2, url_length);
                        url[url_length] = '\0';

                        if (strncmp(url, "https://", 8) == 0 ||
                            strncmp(url, "http://", 7) == 0) {

                            fputs("<a class=\"doc-link\" href=\"", out);
                            write_escaped(out, url);
                            fputs("\" target=\"_self\" rel=\"noopener noreferrer\">", out);
                            write_inline(out, label);
                            fputs("</a>", out);

                            text = url_end + 1;
                            continue;
                        }

                        if (url[0] == '#') {
                            const char *target = url + 1;
                            size_t target_length = strlen(target);

                            if (!is_valid_heading_id(target, target_length)) {
                                fprintf(stderr, "Invalid heading link: %s\n", url);
                                link_error = 1;
                            } else if (!has_heading_id(target)) {
                                fprintf(stderr, "Unknown heading ID: %s\n", target);
                                link_error = 1;
                            }

                            fputs("<a class=\"doc-link\" href=\"", out);
                            write_escaped(out, url);
                            fputs("\" target=\"_blank\">", out);
                            write_inline(out, label);
                            fputs("</a>", out);

                            text = url_end + 1;
                            continue;
                        }
                    }
                }
            }
        }


        if (text[0] == '*' && text[1] == '*' && text[2] == '*') {
            const char *end = find_closing(text + 3, "***");

            if (end != NULL && end != text + 3) {
                char content[MAX_LINE];
                size_t length = (size_t)(end - text - 3);

                if (length < sizeof(content)) {
                    memcpy(content, text + 3, length);
                    content[length] = '\0';

                    fputs("<strong><em>", out);
                    write_inline(out, content);
                    fputs("</em></strong>", out);

                    text = end + 3;
                    continue;
                }
            }
        }


        if (text[0] == '*' && text[1] == '*') {
            const char *end = find_closing(text + 2, "**");

            if (end != NULL && end != text + 2) {
                char content[MAX_LINE];
                size_t length = (size_t)(end - text - 2);

                if (length < sizeof(content)) {
                    memcpy(content, text + 2, length);
                    content[length] = '\0';

                    fputs("<strong>", out);
                    write_inline(out, content);
                    fputs("</strong>", out);

                    text = end + 2;
                    continue;
                }
            }
        }


        if (*text == '*') {
            const char *end = find_closing(text + 1, "*");

            if (end != NULL && end != text + 1) {
                char content[MAX_LINE];
                size_t length = (size_t)(end - text - 1);

                if (length < sizeof(content)) {
                    memcpy(content, text + 1, length);
                    content[length] = '\0';

                    fputs("<em>", out);
                    write_inline(out, content);
                    fputs("</em>", out);

                    text = end + 1;
                    continue;
                }
            }
        }


        if (*text == '`') {
            const char *end = strchr(text + 1, '`');

            if (end != NULL && end != text + 1) {
                char content[MAX_LINE];
                size_t length = (size_t)(end - text - 1);

                if (length < sizeof(content)) {
                    memcpy(content, text + 1, length);
                    content[length] = '\0';

                    fputs("<code class=\"doc-code\">", out);
                    write_escaped(out, content);
                    fputs("</code>", out);

                    text = end + 1;
                    continue;
                }
            }
        }

        {
            char character[2];

            character[0] = *text;
            character[1] = '\0';

            write_escaped(out, character);
        }

        text++;
    }
}


static void write_escaped_code(FILE *out, const char *text)
{
    while (*text) {
        switch (*text) {
            case '&':
                fputs("&amp;", out);
                break;

            case '<':
                fputs("&lt;", out);
                break;

            case '>':
                fputs("&gt;", out);
                break;

            default:
                fputc((unsigned char)*text, out);
                break;
        }

        text++;
    }
}



static int is_table_line(const char *line)
{
    return line[0] == '|';
}


static int parse_table_row(
    char *line,
    char **cells,
    size_t *column_count
)
{
    char *start;
    char *end;
    size_t count = 0;

    line = trim(line);

    if (line[0] != '|') {
        return 0;
    }

    end = line + strlen(line);

    if (end == line || end[-1] != '|') {
        return 0;
    }

    line++;
    end[-1] = '\0';

    start = line;

    for (;;) {
        char *separator = NULL;
        char *cursor;

        if (count >= MAX_COLUMNS) {
            return 0;
        }

        for (cursor = start; *cursor != '\0'; cursor++) {
            if (*cursor == '\\' && cursor[1] == '|') {
                cursor++;
            } else if (*cursor == '|') {
                int starts_inline_code = 0;
                {
                    if (cursor > start && cursor[-1] == '`') {
                        if (cursor == start + 1) {
                            starts_inline_code = 1;
                        } else if (cursor[-2] != '\\') {
                            starts_inline_code = 1;
                        }
                    }
                }

                if (starts_inline_code) {
                    cursor++;
                    continue;
                }

                separator = cursor;
                break;
            }
        }

        if (separator != NULL) {
            *separator = '\0';
        }

        {
            char *read = start;
            char *write = start;

            while (*read != '\0') {
                if (*read == '\\' && read[1] == '|') {
                    *write++ = '|';
                    read += 2;
                } else {
                    *write++ = *read++;
                }
            }

            *write = '\0';
        }

        cells[count++] = trim(start);

        if (separator == NULL) {
            break;
        }

        start = separator + 1;
    }

    *column_count = count;

    return count > 0;
}



static int parse_alignment(
    const char *cell,
    ColumnAlignment *alignment
)
{
    size_t length = strlen(cell);
    size_t start = 0;
    size_t end = length;
    size_t i;

    int left = 0;
    int right = 0;

    if (length == 0) {
        return 0;
    }

    if (cell[start] == ':') {
        left = 1;
        start++;
    }

    if (end > start && cell[end - 1] == ':') {
        right = 1;
        end--;
    }

    if (end - start < 3) {
        return 0;
    }

    for (i = start; i < end; i++) {
        if (cell[i] != '-') {
            return 0;
        }
    }

    if (left && right) {
        *alignment = ALIGN_CENTER;
    } else if (right) {
        *alignment = ALIGN_RIGHT;
    } else {
        *alignment = ALIGN_LEFT;
    }

    return 1;
}


static const char *alignment_style(ColumnAlignment alignment)
{
    switch (alignment) {
        case ALIGN_CENTER:
            return "text-align: center;";

        case ALIGN_RIGHT:
            return "text-align: right;";

        default:
            return "text-align: left;";
    }
}



static void write_table_start(
    FILE *out,
    char **cells,
    ColumnAlignment *alignments,
    size_t columns
)
{
    size_t i;

    fputs("<table class=\"doc-table\">\n", out);
    fputs("<thead>\n<tr>\n", out);

    for (i = 0; i < columns; i++) {
        fprintf(
            out,
            "<th class=\"doc-th\" style=\"%s\">",
            alignment_style(alignments[i])
        );

        write_inline(out, cells[i]);

        fputs("</th>\n", out);
    }

    fputs("</tr>\n</thead>\n<tbody>\n", out);
}


static void write_table_row(
    FILE *out,
    char **cells,
    ColumnAlignment *alignments,
    size_t columns
)
{
    size_t i;

    fputs("<tr>\n", out);

    for (i = 0; i < columns; i++) {
        fprintf(
            out,
            "<td class=\"doc-td\" style=\"%s\">",
            alignment_style(alignments[i])
        );

        fputs("<div class=\"doc-cell-content\">", out);

        write_inline(out, cells[i]);

        fputs("</div></td>\n", out);
    }

    fputs("</tr>\n", out);
}


static void write_table_end(FILE *out)
{
    fputs("</tbody>\n</table>\n", out);
}



static int process_table(
    FILE *in,
    FILE *out,
    char *header_line
)
{
    char *header_cells[MAX_COLUMNS];
    char *separator_cells[MAX_COLUMNS];
    char *row_cells[MAX_COLUMNS];

    ColumnAlignment alignments[MAX_COLUMNS];

    size_t columns;
    size_t separator_columns;
    size_t row_columns;

    char line[MAX_LINE];
    int status;
    size_t i;

            if (!parse_table_row(header_line, header_cells, &columns)) {
            fprintf(stderr, "Invalid table header: %s\n", header_line);
            return 0;
        }

    status = read_line(in, line, sizeof(line));

    if (status <= 0) {
        fprintf(stderr, "Missing table separator.\n");
        return 0;
    }

            if (!parse_table_row(line, separator_cells, &separator_columns)) {
            fprintf(stderr, "Invalid table separator: %s\n", line);
            return 0;
        }

        if (separator_columns != columns) {
            fprintf(stderr, "Table separator column count mismatch: got %zu, expected %zu: %s\n",
                    (size_t)separator_columns, columns, line);
            return 0;
        }

    for (i = 0; i < columns; i++) {
        if (!parse_alignment(separator_cells[i], &alignments[i])) {
            fprintf(stderr, "Invalid table separator.\n");
            return 0;
        }
    }

    write_table_start(out, header_cells, alignments, columns);

    for (;;) {
        status = next_line(in, line, sizeof(line));

        if (status < 0) {
            fprintf(stderr, "Input line exceeds maximum length.\n");
            return 0;
        }

        if (status == 0) {
            break;
        }

        if (!is_table_line(line)) {
            stash_line(line);
            break;
        }

        if (!parse_table_row(line, row_cells, &row_columns)) {
            fprintf(stderr, "Invalid table row: %s\n", line);
            return 0;
        }

        if (row_columns != columns) {
            fprintf(stderr, "Table row column count mismatch: got %zu, expected %zu: %s\n",
                    (size_t)row_columns, columns, line);
            return 0;
        }

        write_table_row(out, row_cells, alignments, columns);
    }

    write_table_end(out);

    return 1;
}



static int is_list_item(const char *line)
{
    return line[0] == '-' && line[1] == ' ';
}


static size_t leading_spaces(const char *line)
{
    size_t count = 0;

    while (line[count] == ' ' || line[count] == '\t') {
        if (line[count] == '\t') {
            count += 4;
        } else {
            count++;
        }
    }

    return count;
}


static int is_fence_line(const char *line)
{
    char *content = trim((char *)line);

    return content[0] == '`' && content[1] == '`' && content[2] == '`';
}


static size_t leading_prefix_chars(const char *line)
{
    size_t count = 0;

    while (line[count] == ' ' || line[count] == '\t') {
        count++;
    }

    return count;
}


static int is_list_item_at(const char *line, size_t indent)
{
    size_t spaces = leading_spaces(line);
    size_t chars;

    if (spaces != indent) {
        return 0;
    }

    chars = leading_prefix_chars(line);

    return line[chars] == '-' && line[chars + 1] == ' ';
}


static const char *known_language_name(const char *language)
{
    static const struct {
        const char *identifier;
        const char *name;
    } known[] = {
        { "c", "C" },
        { "bem", "BEM" },
        { "txt", "Txt" },
        { "assembly", "Assembly" },
        { "asm", "Assembly" },
        { "sh", "Shell" },
        { "shell", "Shell" },
        { "bash", "Shell" },
        { "zsh", "Shell" }
    };

    size_t i;

    for (i = 0; i < sizeof(known) / sizeof(known[0]); i++) {
        if (strcmp(language, known[i].identifier) == 0) {
            return known[i].name;
        }
    }

    return NULL;
}


static void make_start_case_label(const char *language, char *label, size_t capacity)
{
    size_t i;
    size_t length = strlen(language);
    int at_word_start = 1;

    if (capacity == 0) {
        return;
    }

    if (length >= capacity) {
        length = capacity - 1;
    }

    for (i = 0; i < length; i++) {
        unsigned char ch = (unsigned char)language[i];

        if (ch == '-' || ch == '_') {
            label[i] = ' ';
            at_word_start = 1;
        } else {
            if (at_word_start && isalpha(ch)) {
                ch = (unsigned char)toupper(ch);
            }

            label[i] = (char)ch;

            if (ch == ' ') {
                at_word_start = 1;
            } else {
                at_word_start = 0;
            }
        }
    }

    label[length] = '\0';
}


static int parse_fence(const char *line, char *language, size_t language_capacity, char *filename, size_t filename_capacity)
{
    const char *text = line;
    const char *colon;
    const char *end;
    size_t identifier_length;
    size_t filename_length;

    while (*text == ' ' || *text == '\t') {
        text++;
    }

    {
        const char *fence_start = text;

        while (*text == '`') {
            text++;
        }

        if (text == fence_start) {
            return 0;
        }
    }

    while (isspace((unsigned char)*text)) {
        text++;
    }

    end = text;

    while (*end != '\0' && !isspace((unsigned char)*end)) {
        end++;
    }

    colon = strchr(text, ':');

    if (colon != NULL && colon < end) {
        identifier_length = (size_t)(colon - text);
        filename_length = (size_t)(end - colon - 1);
    } else {
        identifier_length = (size_t)(end - text);
        filename_length = 0;
    }

    if (identifier_length >= language_capacity) {
        identifier_length = language_capacity - 1;
    }

    memcpy(language, text, identifier_length);
    language[identifier_length] = '\0';

    filename[0] = '\0';

    if (filename_length > 0) {
        if (filename_length >= filename_capacity) {
            filename_length = filename_capacity - 1;
        }

        memcpy(filename, colon + 1, filename_length);
        filename[filename_length] = '\0';
    }

    return 1;
}


static void write_code_text_with_links(FILE *out, const char *text)
{
    while (*text) {
        if (*text == '[') {
            const char *label_end = strchr(text + 1, ']');

            if (label_end != NULL && label_end[1] == '(') {
                const char *url_end = strchr(label_end + 2, ')');

                if (url_end != NULL) {
                    char label[MAX_LINE];
                    char url[MAX_LINE];

                    size_t label_length =
                        (size_t)(label_end - text - 1);

                    size_t url_length =
                        (size_t)(url_end - label_end - 2);

                    if (label_length < sizeof(label) &&
                        url_length < sizeof(url)) {

                        memcpy(label, text + 1, label_length);
                        label[label_length] = '\0';

                        memcpy(url, label_end + 2, url_length);
                        url[url_length] = '\0';

                        if (strncmp(url, "https://", 8) == 0 ||
                            strncmp(url, "http://", 7) == 0) {

                            fputs("<a class=\"doc-link\" href=\"", out);
                            write_escaped(out, url);
                            fputs("\" target=\"_blank\" rel=\"noopener noreferrer\">", out);
                            write_escaped_code(out, label);
                            fputs("</a>", out);

                            text = url_end + 1;
                            continue;
                        }

                        if (url[0] == '#') {
                            const char *target = url + 1;
                            size_t target_length = strlen(target);

                            if (!is_valid_heading_id(target, target_length)) {
                                fprintf(stderr, "Invalid heading link: %s\n", url);
                                link_error = 1;
                            } else if (!has_heading_id(target)) {
                                fprintf(stderr, "Unknown heading ID: %s\n", target);
                                link_error = 1;
                            }

                            fputs("<a class=\"doc-link\" href=\"", out);
                            write_escaped(out, url);
                            fputs("\" target=\"_blank\">", out);
                            write_escaped_code(out, label);
                            fputs("</a>", out);

                            text = url_end + 1;
                            continue;
                        }
                    }
                }
            }
        }

        switch (*text) {
            case '&':
                fputs("&amp;", out);
                break;

            case '<':
                fputs("&lt;", out);
                break;

            case '>':
                fputs("&gt;", out);
                break;

            default:
                fputc((unsigned char)*text, out);
                break;
        }

        text++;
    }
}


static int process_code_block(FILE *in, FILE *out, char *opening_line)
{
    char language[MAX_LINE];
    char filename[MAX_LINE];
    char label[MAX_LINE];
    char *line = NULL;
    size_t capacity = 0;
    int status;
    int first_content_line = 1;
    const char *known;
    int is_shell;

    if (!parse_fence(opening_line, language, sizeof(language), filename, sizeof(filename))) {
        fprintf(stderr, "Invalid code block.\n");
        return 0;
    }

    is_shell = strcmp(language, "sh") == 0 ||
               strcmp(language, "shell") == 0 ||
               strcmp(language, "bash") == 0 ||
               strcmp(language, "zsh") == 0;

    if (is_shell) {
        filename[0] = '\0';
    }

    if (is_shell) {
        fputs("<div class=\"doc-code-block gb-code-block doc-shell\" data-code-editor data-no-highlight>\n", out);
    } else {
        fputs("<div class=\"doc-code-block gb-code-block\" data-code-editor>\n", out);
    }

    fputs("<div class=\"doc-code-title gb-code-header\">\n", out);

    if (filename[0] != '\0') {
        fputs("<span class=\"doc-code-filename gb-filename\">", out);
        write_escaped_code(out, filename);
        fputs("</span>\n", out);
    } else if (language[0] != '\0') {
        const char *language_name;

        known = known_language_name(language);

        if (known != NULL) {
            language_name = known;
        } else {
            make_start_case_label(language, label, sizeof(label));
            language_name = label;
        }

        fputs("<span class=\"doc-code-filename gb-filename\">", out);
        write_escaped_code(out, language_name);
        fputs("</span>\n", out);
    }

    fputs("<button type=\"button\" class=\"doc-code-copy gb-copy-btn\" onclick=\"copyCode(this)\">Copy</button>\n", out);
    fputs("</div>\n", out);

    fputs("<div class=\"doc-editor-shell\">\n", out);

    if (!is_shell) {
        fputs("<div class=\"doc-gutter gb-gutter\" aria-hidden=\"true\"></div>\n", out);
    }

    fputs("<pre><code", out);

    if (language[0] != '\0' && !is_shell) {
        fputs(" class=\"language-", out);
        write_escaped(out, language);
        fputs("\"", out);
    }

    fputs(">", out);

    for (;;) {
        status = next_line_dynamic(in, &line, &capacity);

        if (status < 0) {
            fprintf(stderr, "Cannot read code block.\n");
            free(line);
            return 0;
        }

        if (status == 0) {
            break;
        }

        if (is_fence_line(line)) {
            break;
        }

        if (!first_content_line) {
            fputc('\n', out);
        }

        first_content_line = 0;
        write_code_text_with_links(out, line);
    }

    fputs("</code></pre>\n</div>\n</div>\n", out);
    free(line);
    return 1;
}


static int write_list_level(char **lines, size_t count, size_t *pos, size_t indent, FILE *out)
{
    int item_open = 0;

    fputs("<ul class=\"doc-list\">\n", out);

    while (*pos < count) {
        char *raw = lines[*pos];
        char *content = trim(raw);
        size_t spaces = leading_spaces(raw);

        if (*content == '\0') {
            size_t next;

            while (*pos < count && *trim(lines[*pos]) == '\0') {
                (*pos)++;
            }

            if (*pos >= count) {
                break;
            }

            next = leading_spaces(lines[*pos]);

            if (is_list_item_at(lines[*pos], next) && next >= indent) {
                continue;
            }

            break;
        }

        if (!is_list_item_at(raw, spaces)) {
            break;
        }

        if (spaces < indent) {
            break;
        }

        if (spaces == indent) {
            char snapshot[MAX_LINE];
            char *item;

            if (item_open) {
                fputs("</li>\n", out);
                item_open = 0;
            }

            if (strlen(raw) >= sizeof(snapshot)) {
                fprintf(stderr, "Input line exceeds maximum length.\n");
                return 0;
            }

            strcpy(snapshot, raw);
            item = trim(snapshot + leading_prefix_chars(snapshot) + 2);

            if (*item == '\0') {
                fprintf(stderr, "Empty list item.\n");
                return 0;
            }

            fputs("<li>", out);
            write_inline(out, item);
            item_open = 1;
            (*pos)++;
            continue;
        }

        if (!item_open) {
            fprintf(stderr, "List item has no parent item.\n");
            return 0;
        }

        if (!write_list_level(lines, count, pos, spaces, out)) {
            return 0;
        }
    }

    if (item_open) {
        fputs("</li>\n", out);
    }

    fputs("</ul>\n", out);
    return 1;
}


static int process_list(FILE *in, FILE *out, char *first_line)
{
    {
        char **collected = NULL;
        size_t collected_count = 0;
        size_t collected_capacity = 0;
        char current[MAX_LINE];
        size_t index = 0;
        size_t i;
        size_t indent;
        int success;

        indent = leading_spaces(first_line);
        strcpy(current, first_line);

        for (;;) {
            char *collected_line;
            int st;
            size_t spaces;
            char *content;

            if (collected_count == 0) {
                st = 1;
            } else {
                st = next_line(in, current, sizeof(current));
            }

            if (st < 0) {
                fprintf(stderr, "Input line exceeds maximum length.\n");
                for (i = 0; i < collected_count; i++) free(collected[i]);
                free(collected);
                return 0;
            }

            if (st == 0) {
                break;
            }

            content = trim(current);
            spaces = leading_spaces(current);

            if (*content != '\0' && !is_list_item_at(current, spaces)) {
                stash_line(current);
                break;
            }

            if (is_list_item_at(current, spaces) && spaces < indent) {
                stash_line(current);
                break;
            }

            if (collected_count >= collected_capacity) {
                size_t new_capacity = collected_capacity == 0 ? 16 : collected_capacity * 2;
                char **grown = realloc(collected, new_capacity * sizeof(*grown));

                if (grown == NULL) {
                    fprintf(stderr, "Out of memory.\n");
                    free(collected);
                    return 0;
                }

                collected = grown;
                collected_capacity = new_capacity;
            }

            collected_line = malloc(strlen(current) + 1);

            if (collected_line == NULL) {
                fprintf(stderr, "Out of memory.\n");
                {
                    size_t k;
                    for (k = 0; k < collected_count; k++) free(collected[k]);
                }
                free(collected);
                return 0;
            }

            strcpy(collected_line, current);
            collected[collected_count++] = collected_line;
        }

        success = write_list_level(collected, collected_count, &index, indent, out);

        if (index < collected_count) {
            stash_line(collected[index]);
        }

        for (i = 0; i < collected_count; i++) free(collected[i]);
        free(collected);
        return success;
    }
}


static char *wrap_rendered_text(const char *source)
{
    size_t source_length = strlen(source);
    size_t capacity = source_length + (source_length / 90) + 2;
    char *result = malloc(capacity);
    size_t result_length = 0;
    size_t position = 0;

    if (result == NULL) {
        return NULL;
    }

    while (position < source_length) {
        size_t visible = 0;
        size_t last_space = (size_t)-1;
        size_t last_visible = position;
        size_t index = position;

        while (index < source_length && visible < 90) {
            if (source[index] == '<') {
                while (index < source_length && source[index] != '>') {
                    index++;
                }

                if (index < source_length) {
                    index++;
                }

                continue;
            }

            if (source[index] == ' ') {
                last_space = index;
            }

            last_visible = index;
            visible++;
            index++;
        }

        if (index >= source_length) {
            size_t remaining = source_length - position;

            memcpy(result + result_length, source + position, remaining);
            result_length += remaining;
            break;
        }

        {
            size_t break_index;
            int skip_space;

            if (last_space != (size_t)-1 && last_space >= position) {
                break_index = last_space;
                skip_space = 1;
            } else {
                break_index = last_visible;
                skip_space = 0;
            }

            {
                size_t copy_length = skip_space
                    ? (break_index - position)
                    : (break_index - position + 1);

                memcpy(result + result_length, source + position, copy_length);
                result_length += copy_length;
            }

            result[result_length++] = '\n';
            position = break_index + 1;
        }
    }

    result[result_length] = '\0';
    return result;
}


static int process_paragraph(FILE *in, FILE *out, char *first_line)
{
    char paragraph[MAX_LINE];
    char line[MAX_LINE];
    int status;
    size_t used;

    char *content = trim(first_line);
    size_t length = strlen(content);

    if (length >= sizeof(paragraph)) {
        fprintf(stderr, "Paragraph exceeds maximum length.\n");
        return 0;
    }

    memcpy(paragraph, content, length + 1);
    used = length;

    for (;;) {
        char *next;

        status = next_line(in, line, sizeof(line));

        if (status < 0) {
            fprintf(stderr, "Input line exceeds maximum length.\n");
            return 0;
        }

        if (status == 0) {
            break;
        }

        next = trim(line);

        if (*next == '\0' || *next == '#' || *next == '|' || *next == '>' || is_fence_line(next) ||
            is_list_item(next) || strncmp(next, ":::", 3) == 0) {
            stash_line(line);
            break;
        }

        {
            size_t next_length = strlen(next);

            if (used + 1 + next_length >= sizeof(paragraph)) {
                fprintf(stderr, "Paragraph exceeds maximum length.\n");
                return 0;
            }

            paragraph[used++] = ' ';
            memcpy(paragraph + used, next, next_length + 1);
            used += next_length;
        }
    }

    fputs("<p class=\"doc-paragraph\">", out);

    {
        char *rendered = NULL;
        size_t rendered_length = 0;
        FILE *memory = open_memstream(&rendered, &rendered_length);

        if (memory != NULL) {
            write_inline(memory, paragraph);
            fclose(memory);

            char *wrapped = wrap_rendered_text(rendered);

            if (wrapped != NULL) {
                fputs(wrapped, out);
                free(wrapped);
            } else {
                fputs(rendered, out);
            }

            free(rendered);
        } else {
            write_inline(out, paragraph);
        }
    }

    fputs("</p>\n", out);

    return 1;
}



static void write_id(FILE *out, const char *id)
{
    if (id != NULL && *id != '\0') {
        fputs(" id=\"", out);
        write_escaped(out, id);
        fputs("\"", out);
    }
}


static void write_header(FILE *out, const char *title, const char *id)
{
    fputs("<header class=\"doc-header\">\n", out);
    fputs("  <h1", out);
    write_id(out, id);
    fputs(" class=\"doc-title\">", out);

    write_inline(out, title);

    fputs("</h1>\n</header>\n", out);
}


static void write_heading(FILE *out, const char *title, size_t level, const char *id)
{
    if (level == 1) {
        write_header(out, title, id);
        return;
    }

    fprintf(out, "<h%zu", level);
    write_id(out, id);
    fprintf(out, " class=\"doc-heading doc-h%zu\">", level);

    write_inline(out, title);

    fprintf(out, "</h%zu>\n", level);
}



static int write_document_start(FILE *out, FILE *css)
{
    int ch;

    fputs(
        "<!DOCTYPE html>\n"
        "<html lang=\"en\">\n"
        "<head>\n"
        "  <meta charset=\"UTF-8\">\n"
        "  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n"
        "  <title>BEM Documentation</title>\n",
        out
    );

    if (css != NULL) {
        fputs("  <style>\n", out);

        while ((ch = fgetc(css)) != EOF) {
            fputc(ch, out);
        }

        if (ferror(css)) {
            fprintf(stderr, "Cannot read CSS file.\n");
            return 0;
        }

        fputs("\n  </style>\n", out);
    } else {
        fputs("  <link rel=\"stylesheet\" href=\"styles.css\">\n", out);
    }

    fputs(
        "</head>\n"
        "<body class=\"doc-body\">\n"
        "  <div class=\"doc-container\">\n",
        out
    );

    return !ferror(out);
}


static int load_highlight_js(const char *path)
{
    FILE *file;
    long size;
    char *buffer;
    size_t read;

    file = fopen(path, "rb");

    if (file == NULL) {
        return 0;
    }

    if (fseek(file, 0, SEEK_END) != 0) {
        fclose(file);
        return 0;
    }

    size = ftell(file);

    if (size < 0) {
        fclose(file);
        return 0;
    }

    rewind(file);

    buffer = malloc((size_t)size + 1);

    if (buffer == NULL) {
        fclose(file);
        return 0;
    }

    read = fread(buffer, 1, (size_t)size, file);
    fclose(file);

    if (read != (size_t)size) {
        free(buffer);
        return 0;
    }

    buffer[size] = '\0';
    highlight_js_content = buffer;
    highlight_js_length = (size_t)size;
    return 1;
}


static void write_document_end(FILE *out)
{
    fputs("  <script>\n", out);

    if (highlight_js_content != NULL) {
        fwrite(highlight_js_content, 1, highlight_js_length, out);
        fputc('\n', out);
    }

    fputs(
        "function copyCode(button) {\n"
        "  const block = button.closest('.gb-code-block, .doc-code-block');\n"
        "  const code = block.querySelector('code');\n"
        "  navigator.clipboard.writeText(code.textContent);\n"
        "  button.textContent = 'Copied';\n"
        "  setTimeout(() => button.textContent = 'Copy', 1500);\n"
        "}\n"
        "function collapseDetails(button) {\n"
        "  const details = button.closest('details');\n"
        "  if (details) { details.open = false; }\n"
        "}\n"
        "document.querySelectorAll('[data-code-editor]').forEach((block) => {\n"
        "  const codeEl = block.querySelector('code');\n"
        "  const gutter = block.querySelector('.gb-gutter');\n"
        "  if (!codeEl) { return; }\n"
        "  if (window.hljs && !block.hasAttribute('data-no-highlight')) { hljs.highlightElement(codeEl); }\n"
        "  if (!gutter) { return; }\n"
        "  const lines = codeEl.textContent.split('\\n').length;\n"
        "  gutter.textContent = Array.from({ length: lines }, (_, i) => i + 1).join('\\n');\n"
        "});\n"
        "  </script>\n"
        "  </div>\n"
        "</body>\n"
        "</html>\n",
        out
    );
}



static int process_markdown(FILE *in, FILE *out);

static int line_is_quote(const char *line)
{
    while (*line == ' ' || *line == '\t') {
        line++;
    }

    return *line == '>';
}


static int line_is_blank(const char *line)
{
    while (*line == ' ' || *line == '\t') {
        line++;
    }

    return *line == '\0';
}


static void strip_quote_prefix(const char *line, char *output, size_t capacity)
{
    const char *p = line;

    while (*p == ' ' || *p == '\t') {
        p++;
    }

    if (*p == '>') {
        p++;
    }

    if (*p == ' ') {
        p++;
    }

    if (capacity == 0) {
        return;
    }

    snprintf(output, capacity, "%s", p);
}


static int process_quote(FILE *in, FILE *out, char *first_line)
{
    char **collected = NULL;
    size_t collected_count = 0;
    size_t collected_capacity = 0;
    char current[MAX_LINE];
    size_t i;
    int status;
    char first_inner[MAX_LINE];
    char alert_type[MAX_LINE];
    char *alert_rest;
    int is_alert = 0;
    FILE *temp;

    if (!line_is_quote(first_line)) {
        return process_paragraph(in, out, first_line);
    }

    /* Collect consecutive quoted lines. */
    {
        char *copy = malloc(strlen(first_line) + 1);

        if (copy == NULL) {
            fprintf(stderr, "Out of memory.\n");
            return 0;
        }

        strcpy(copy, first_line);

        if (collected_count >= collected_capacity) {
            size_t new_capacity = collected_capacity == 0 ? 16 : collected_capacity * 2;
            char **grown = realloc(collected, new_capacity * sizeof(*grown));

            if (grown == NULL) {
                fprintf(stderr, "Out of memory.\n");
                free(copy);
                free(collected);
                return 0;
            }

            collected = grown;
            collected_capacity = new_capacity;
        }

        collected[collected_count++] = copy;
    }

    for (;;) {
        status = next_line(in, current, sizeof(current));

        if (status < 0) {
            fprintf(stderr, "Input line exceeds maximum length.\n");
            for (i = 0; i < collected_count; i++) {
                free(collected[i]);
            }
            free(collected);
            return 0;
        }

        if (status == 0) {
            break;
        }

        if (line_is_blank(current)) {
            break;
        }

        if (!line_is_quote(current)) {
            stash_line(current);
            break;
        }

        {
            char *copy = malloc(strlen(current) + 1);

            if (copy == NULL) {
                fprintf(stderr, "Out of memory.\n");
                for (i = 0; i < collected_count; i++) {
                    free(collected[i]);
                }
                free(collected);
                return 0;
            }

            strcpy(copy, current);

            if (collected_count >= collected_capacity) {
                size_t new_capacity = collected_capacity == 0 ? 16 : collected_capacity * 2;
                char **grown = realloc(collected, new_capacity * sizeof(*grown));

                if (grown == NULL) {
                    fprintf(stderr, "Out of memory.\n");
                    free(copy);
                    for (i = 0; i < collected_count; i++) {
                        free(collected[i]);
                    }
                    free(collected);
                    return 0;
                }

                collected = grown;
                collected_capacity = new_capacity;
            }

            collected[collected_count++] = copy;
        }
    }

    strip_quote_prefix(collected[0], first_inner, sizeof(first_inner));

    alert_type[0] = '\0';
    alert_rest = NULL;

    if (strncmp(first_inner, "[!", 2) == 0) {
        char *end = strchr(first_inner + 2, ']');

        if (end != NULL && end > first_inner + 2) {
            size_t type_length = (size_t)(end - (first_inner + 2));

            if (type_length < sizeof(alert_type)) {
                memcpy(alert_type, first_inner + 2, type_length);
                alert_type[type_length] = '\0';

                alert_rest = end + 1;

                while (*alert_rest == ' ' || *alert_rest == '\t') {
                    alert_rest++;
                }

                if (strcmp(alert_type, "NOTE") == 0) {
                    is_alert = 1;
                }
            }
        }
    }

    temp = tmpfile();

    if (temp == NULL) {
        fprintf(stderr, "Cannot create temporary file.\n");
        for (i = 0; i < collected_count; i++) {
            free(collected[i]);
        }
        free(collected);
        return 0;
    }

    if (is_alert) {
        if (*alert_rest != '\0') {
            fputs(alert_rest, temp);
            fputc('\n', temp);
        }

        for (i = 1; i < collected_count; i++) {
            char inner[MAX_LINE];

            strip_quote_prefix(collected[i], inner, sizeof(inner));
            fputs(inner, temp);
            fputc('\n', temp);
        }
    } else {
        for (i = 0; i < collected_count; i++) {
            char inner[MAX_LINE];

            strip_quote_prefix(collected[i], inner, sizeof(inner));
            fputs(inner, temp);
            fputc('\n', temp);
        }
    }

    fflush(temp);
    rewind(temp);

    if (is_alert) {
        fputs("<blockquote class=\"doc-quote doc-quote-note\" role=\"alert\">\n", out);
        fputs("<p class=\"doc-quote-title\">Note</p>\n", out);
    } else {
        fputs("<blockquote class=\"doc-quote\">\n", out);
    }

    {
        char saved_pending[MAX_LINE];
        int saved_has_pending = has_pending_line;

        if (saved_has_pending) {
            strcpy(saved_pending, pending_line);
        }

        has_pending_line = 0;

        if (!process_markdown(temp, out)) {
            if (saved_has_pending) {
                strcpy(pending_line, saved_pending);
                has_pending_line = 1;
            }
            fclose(temp);
            for (i = 0; i < collected_count; i++) {
                free(collected[i]);
            }
            free(collected);
            return 0;
        }

        if (saved_has_pending) {
            strcpy(pending_line, saved_pending);
            has_pending_line = 1;
        }
    }

    fputs("</blockquote>\n", out);

    fclose(temp);

    for (i = 0; i < collected_count; i++) {
        free(collected[i]);
    }
    free(collected);

    return 1;
}


static int parse_details_directive(const char *line, char *title, size_t capacity);

static int process_details(FILE *in, FILE *out, const char *title)
{
    char line[MAX_LINE];
    int status;

    fputs("<details class=\"doc-details\">\n", out);
    fputs("  <summary class=\"doc-details-summary\">", out);
    write_escaped(out, title);
    fputs("</summary>\n", out);
    fputs("  <div class=\"doc-details-body\">\n", out);
    fputs("  <button type=\"button\" class=\"doc-details-fold doc-details-fold-side\" onclick=\"collapseDetails(this)\" aria-label=\"Collapse section\"></button>\n", out);
    fputs("  <button type=\"button\" class=\"doc-details-fold doc-details-fold-top\" onclick=\"collapseDetails(this)\" aria-label=\"Collapse section\"></button>\n", out);
    fputs("  <button type=\"button\" class=\"doc-details-fold doc-details-fold-bottom\" onclick=\"collapseDetails(this)\" aria-label=\"Collapse section\"></button>\n", out);

    for (;;) {
        char *content;
        char nested_title[MAX_LINE];

        if (has_pending_line) {
            strcpy(line, pending_line);
            has_pending_line = 0;
            status = 1;
        } else {
            status = read_line(in, line, sizeof(line));
        }

        if (status < 0) {
            fprintf(stderr, "Input line exceeds maximum length.\n");
            return 0;
        }

        if (status == 0) {
            fprintf(stderr, "Missing closing ::: for details block.\n");
            return 0;
        }

        content = trim(line);

        if (*content == '\0') {
            continue;
        }

        if (strcmp(content, ":::") == 0) {
            break;
        }

        if (parse_details_directive(content, nested_title, sizeof(nested_title))) {
            if (!process_details(in, out, nested_title)) {
                return 0;
            }
            continue;
        }

        if (content[0] == '#') {
            size_t level = 0;
            char *heading_title;
            char id[MAX_ID_LENGTH];
            int has_id;

            while (content[level] == '#') {
                level++;
            }

            if (level > 4 || content[level] != ' ') {
                fprintf(stderr, "Unsupported Markdown heading: %s\n", content);
                return 0;
            }

            heading_title = trim(content + level + 1);

            if (*heading_title == '\0') {
                fprintf(stderr, "Empty heading.\n");
                return 0;
            }

            if (!extract_heading_id(heading_title, id, &has_id)) {
                return 0;
            }

            write_heading(out, heading_title, level, has_id ? id : NULL);
            continue;
        }

        if (is_fence_line(content)) {
            if (!process_code_block(in, out, line)) {
                return 0;
            }
            continue;
        }

        if (is_list_item(content)) {
            if (!process_list(in, out, line)) {
                return 0;
            }
            continue;
        }

        if (is_table_line(content)) {
            if (!process_table(in, out, content)) {
                return 0;
            }
            continue;
        }

        if (line_is_quote(content)) {
            if (!process_quote(in, out, line)) {
                return 0;
            }
            continue;
        }

        if (!process_paragraph(in, out, line)) {
            return 0;
        }
    }

    fputs("  <button type=\"button\" class=\"doc-details-collapse\" onclick=\"collapseDetails(this)\">Collapse section</button>\n", out);
    fputs("  </div>\n", out);
    fputs("</details>\n", out);
    return 1;
}


static int process_markdown(FILE *in, FILE *out)
{
    char line[MAX_LINE];
    int status;

    for (;;) {
        char *content;

        if (has_pending_line) {
            strcpy(line, pending_line);
            has_pending_line = 0;
            status = 1;
        } else {
            status = read_line(in, line, sizeof(line));
        }

        if (status < 0) {
            fprintf(stderr, "Input line exceeds maximum length.\n");
            return 0;
        }

        if (status == 0) {
            break;
        }

        content = trim(line);

        if (*content == '\0') {
            continue;
        }

        if (content[0] == '#') {
            size_t level = 0;
            char *title;
            char id[MAX_ID_LENGTH];
            int has_id;

            while (content[level] == '#') {
                level++;
            }

            if (level > 4 || content[level] != ' ') {
                fprintf(stderr, "Unsupported Markdown heading: %s\n", content);
                return 0;
            }

            title = trim(content + level + 1);

            if (*title == '\0') {
                fprintf(stderr, "Empty heading.\n");
                return 0;
            }

            if (!extract_heading_id(title, id, &has_id)) {
                return 0;
            }

            write_heading(out, title, level, has_id ? id : NULL);

            continue;
        }

        if (strcmp(content, ":::") == 0) {
            continue;
        }

        {
            char details_title[MAX_LINE];

            if (parse_details_directive(content, details_title, sizeof(details_title))) {
                if (!process_details(in, out, details_title)) {
                    return 0;
                }

                continue;
            }
        }

        if (is_fence_line(content)) {
            if (!process_code_block(in, out, line)) {
                return 0;
            }

            continue;
        }

        if (is_list_item(content)) {
            if (!process_list(in, out, line)) {
                return 0;
            }

            continue;
        }

        if (is_table_line(content)) {
            if (!process_table(in, out, content)) {
                return 0;
            }

            continue;
        }

        if (line_is_quote(content)) {
            if (!process_quote(in, out, line)) {
                return 0;
            }

            continue;
        }

        {
            if (!process_paragraph(in, out, line)) {
                return 0;
            }

            continue;
        }
    }

    return 1;
}



static int parse_details_directive(const char *line, char *title, size_t capacity)
{
    const char *p = line;
    size_t i = 0;

    while (isspace((unsigned char)*p)) {
        p++;
    }

    if (strncmp(p, ":::", 3) != 0) {
        return 0;
    }

    p += 3;

    if (!isspace((unsigned char)*p)) {
        return 0;
    }

    while (isspace((unsigned char)*p)) {
        p++;
    }

    if (strncmp(p, "details", 7) != 0) {
        return 0;
    }

    p += 7;

    if (isalnum((unsigned char)*p) || *p == '_') {
        return 0;
    }

    while (isspace((unsigned char)*p)) {
        p++;
    }

    if (*p != '"') {
        return 0;
    }

    p++;

    while (*p != '\0' && *p != '"') {
        if (i + 1 < capacity) {
            title[i++] = *p;
        }
        p++;
    }

    if (*p != '"') {
        return 0;
    }

    p++;

    while (isspace((unsigned char)*p)) {
        p++;
    }

    if (*p != '\0') {
        return 0;
    }

    title[i] = '\0';
    return 1;
}


static int collect_heading_ids_stream(FILE *in, int stop_at_close)
{
    char line[MAX_LINE];
    int status;

    for (;;) {
        char *content;
        size_t level = 0;
        char *title;
        char id[MAX_ID_LENGTH];
        int has_id;
        char details_title[MAX_LINE];

        status = read_line(in, line, sizeof(line));

        if (status < 0) {
            fprintf(stderr, "Input line exceeds maximum length.\n");
            return 0;
        }

        if (status == 0) {
            if (stop_at_close) {
                fprintf(stderr, "Missing closing ::: for details block.\n");
                return 0;
            }
            break;
        }

        content = trim(line);

        if (is_fence_line(content)) {
            char *code_line = NULL;
            size_t code_capacity = 0;

            for (;;) {
                status = read_line_dynamic(in, &code_line, &code_capacity);

                if (status < 0) {
                    fprintf(stderr, "Cannot read code block.\n");
                    free(code_line);
                    return 0;
                }

                if (status == 0 || is_fence_line(code_line)) {
                    break;
                }
            }

            free(code_line);
            continue;
        }

        if (*content == '\0') {
            continue;
        }

        if (parse_details_directive(content, details_title, sizeof(details_title))) {
            if (!collect_heading_ids_stream(in, 1)) {
                return 0;
            }
            continue;
        }

        if (stop_at_close && strcmp(content, ":::") == 0) {
            break;
        }

        if (*content != '#') {
            continue;
        }

        while (content[level] == '#') {
            level++;
        }

        if (level > 4 || content[level] != ' ') {
            continue;
        }

        title = trim(content + level + 1);

        if (*title == '\0') {
            continue;
        }

        if (!extract_heading_id(title, id, &has_id)) {
            return 0;
        }

        if (has_id && !register_heading_id(id)) {
            return 0;
        }
    }

    return 1;
}


static int collect_heading_ids(FILE *in)
{
    heading_id_count = 0;
    return collect_heading_ids_stream(in, 0);
}



int main(int argc, char **argv)
{
    const char *input_path = NULL;
    const char *output_path = NULL;
    const char *css_path = NULL;
    const char *highlight_js_path = NULL;

    FILE *input;
    FILE *output;
    FILE *css = NULL;

    int i;
    int success;

    for (i = 1; i < argc; i++) {
        if (strcmp(argv[i], "-s") == 0 ||
            strcmp(argv[i], "--style") == 0) {

            if (css_path != NULL || i + 1 >= argc) {
                fprintf(
                    stderr,
                    "Usage: %s <input.md> <output.html> [-s <style.css>]\n",
                    argv[0]
                );
                return EXIT_FAILURE;
            }

            css_path = argv[++i];
            continue;
        }

        if (strcmp(argv[i], "-j") == 0 ||
            strcmp(argv[i], "--js") == 0 ||
            strcmp(argv[i], "--highlight") == 0) {

            if (highlight_js_path != NULL || i + 1 >= argc) {
                fprintf(
                    stderr,
                    "Usage: %s <input.md> <output.html> [-s <style.css>] [-j <highlight.js>]\n",
                    argv[0]
                );
                return EXIT_FAILURE;
            }

            highlight_js_path = argv[++i];
            continue;
        }

        if (input_path == NULL) {
            input_path = argv[i];
        } else if (output_path == NULL) {
            output_path = argv[i];
        } else {
            fprintf(
                stderr,
                "Usage: %s <input.md> <output.html> [-s <style.css>]\n",
                argv[0]
            );
            return EXIT_FAILURE;
        }
    }

    if (input_path == NULL || output_path == NULL) {
        fprintf(
            stderr,
            "Usage: %s <input.md> <output.html> [-s <style.css>]\n",
            argv[0]
        );
        return EXIT_FAILURE;
    }

    input = fopen(input_path, "r");

    if (input == NULL) {
        perror("Cannot open input");
        return EXIT_FAILURE;
    }

    if (css_path != NULL) {
        css = fopen(css_path, "r");

        if (css == NULL) {
            perror("Cannot open CSS file");
            fclose(input);
            return EXIT_FAILURE;
        }
    }

    if (highlight_js_path != NULL) {
        if (!load_highlight_js(highlight_js_path)) {
            fprintf(stderr, "Cannot open highlight.js file.\n");
            fclose(input);

            if (css != NULL) {
                fclose(css);
            }

            return EXIT_FAILURE;
        }
    } else {
        load_highlight_js("src/highlight.js");
    }

    output = fopen(output_path, "w");

    if (output == NULL) {
        perror("Cannot open output");
        fclose(input);

        if (css != NULL) {
            fclose(css);
        }

        return EXIT_FAILURE;
    }

    has_pending_line = 0;
    link_error = 0;

    if (!collect_heading_ids(input)) {
        fclose(input);

        if (css != NULL) {
            fclose(css);
        }

        fclose(output);
        remove(output_path);
        return EXIT_FAILURE;
    }

    rewind(input);


    success = write_document_start(output, css);

    if (success) {
        success = process_markdown(input, output);
    }

    if (link_error) {
        success = 0;
    }

    if (ferror(output)) {
        success = 0;
    }

    if (success) {
        write_document_end(output);
    }

    if (fclose(input) != 0) {
        success = 0;
    }

    if (css != NULL && fclose(css) != 0) {
        success = 0;
    }

    if (fclose(output) != 0) {
        success = 0;
    }

    if (!success) {
        remove(output_path);
        fprintf(stderr, "Documentation generation failed.\n");
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}


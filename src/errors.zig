//! The errors that one conversion can report.

pub const RenderError = error{
    /// A needed allocation failed.
    OutOfMemory,
    /// A line is longer than the reader accepts.
    LineTooLong,
    /// A paragraph grows past its limit.
    ParagraphTooLong,
    /// A heading ID has characters that are not allowed.
    InvalidHeadingId,
    /// A heading has no title.
    EmptyHeading,
    /// Two headings use the same ID.
    DuplicateHeadingId,
    /// The document has more heading IDs than the tool accepts.
    TooManyHeadingIds,
    /// A heading has more than four level markers.
    UnsupportedHeading,
    /// A table is not well formed.
    InvalidTable,
    /// One table row is not well formed.
    InvalidRow,
    /// A list item has no text.
    EmptyListItem,
    /// A nested list item has no parent item.
    OrphanListItem,
    /// A code block opening line is not well formed.
    InvalidCodeBlock,
    /// A details block has no closing ":::".
    MissingDetailsClose,
};

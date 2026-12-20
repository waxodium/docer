# BEM Language Manual {#bem-language-manual}

## Table of Contents {#table-of-contents}

- [Introduction](#introduction)
- [Definitions](#definitions)
- [Installation](#installation)
  - [Building from Source](#building-from-source)
- [Command-Line Interface](#command-line-interface)
  - [Compiler Commands](#compiler-commands)
  - [General Commands](#general-commands)
  - [Compilation Failures](#compilation-failures)
  - [Names and Diagnostics](#names-and-diagnostics)
- [Hello, World!](#hello-world)
  - [But can BEM build a real program?](#real-program)
- [Comments](#comments)
- [Bindings](#bindings)
  - [Reassignable Bindings](#rebindable)
  - [Fixed Bindings](#unrebindable)
- [Type Annotations](#type-annotations)
- [Integer Conversions](#integer-conversions)
- [String Literals](#string-literals)
- [Expressions and Operators](#expressions-and-operators)
  - [Integer Literals and Identifiers](#integer-literals-and-identifiers)
  - [Arithmetic Operators](#arithmetic-operators)
  - [Integer Width and Emission](#integer-width-and-emission)
  - [Comparison Operators](#comparison-operators)
  - [Logical Operators](#logical-operators)
  - [Bitwise Operators](#bitwise-operators)
  - [Operator Precedence](#operator-precedence)
- [Scopes](#scopes)
  - [Global Scope](#global-scope)
  - [Local Scope](#local-scope)
- [Functions](#functions)
  - [Function Calls](#function-calls)
  - [Return Values](#return-values)
  - [Functions and Output](#functions-and-output)
  - [Value Semantics](#value-semantics)
  - [Exported Functions](#exported-functions)
- [Control Flow](#control-flow)
  - [Conditional Statements](#conditional-statements)
  - [Repeat Loops](#repeat-loops)
  - [While Loops](#while-loops)
  - [For Loops](#for-loops)
- [Building Binary Output](#building-binary-output)
  - [Understanding Binary Data](#understanding-binary-data)
  - [Output File](#output-file)
  - [Writing Values](#writing-values)
  - [Writing Bits](#writing-bits)
  - [Output Position](#output-position)
  - [Working with Regions](#working-with-regions)
  - [Multi-Pass Compilation](#multi-pass-compilation)
- [Builtin Reference](#builtin-reference)
  - [bits(width, value)](#bits)
  - [bittell()](#bittell)
  - [seekbits(position)](#seekbits)
  - [readbit(position)](#readbit)
  - [offset(name)](#offset)
  - [size() and size(name)](#size)
  - [abort(code)](#abort)
  - [Region Behavior](#region-builtins)
  - [Compilation Limits](#compilation-control)
- [Namespaces](#namespaces)
- [Modules](#modules)
  - [Module Visibility](#module-visibility)
  - [Exporting Declarations](#exporting-declarations)
  - [Importing Declarations](#importing-declarations)
  - [Import Aliases](#import-aliases)
  - [Re-exporting Declarations](#re-exporting-declarations)
  - [Module Output](#module-output)
- [Includes](#includes)
  - [Statement Includes](#statement-includes)
  - [Binary Input Includes](#binary-input-includes)
  - [Import and Include](#import-and-include)
- [Implementation Notes and Unsupported Features](#implementation-notes)
  - [Expression statements and builtin return values](#expression-statements-and-builtin-return-values)
  - [Dependency and declaration details](#dependency-and-declaration-details)
- [Language Grammar (EBNF)](#language-grammar)
- [Constructing a Real Executable](#real-executable)
  - [Understanding the Executable](#understanding-the-executable)
  - [Constructing the Binary Layout](#constructing-the-binary-layout)
  - [Constructing Machine Instructions](#constructing-machine-instructions)
  - [Interacting with the Operating System](#interacting-with-the-operating-system)
  - [Building in Layers](#building-in-layers)

## Introduction {#introduction}

BEM is a compile-time programming language designed for binary construction.

BEM was created to make binary management programmable and reusable while preserving the traditions of **hand-assembling**, but more efficiently.

Unlike Assembly, which describes operations using a processor's instruction set, BEM focuses on constructing the binary representation itself. It provides a way to describe and produce bytes directly, without requiring a particular processor architecture or runtime environment.

A BEM program runs during compilation. The compiler evaluates its statements and constructs an output bit stream, which is finalized as bytes and written to a file. The resulting file is independent of the BEM compiler and can represent anything its format permits: raw data, an image, a file system structure, machine instructions, or a complete executable.

The process has three parts:

| Stage | What happens |
|:---|:---|
| Write | Describe the data and operations needed to construct a binary representation. |
| Compile | The compiler evaluates the program and performs its output operations. |
| Produce | The resulting bytes are written to the selected output file. |

BEM does not generate a runtime program of its own. There is no runtime environment, processor target, or required `main` function. The program exists to construct its output during compilation.

BEM is designed to be built upon layer by layer. Programmers can develop higher-level abstractions while retaining direct access to the underlying bit stream and binary representation.

This makes BEM suitable for small tasks, such as writing a file signature, as well as larger projects involving executable formats and machine instructions.

## Definitions {#definitions}

> [!NOTE] The following terms are used throughout this manual.

::: details "Glossary"

| Term | Definition |
|:---|:---|
| **BEM** | A compile-time programming language for binary construction. |
| **Compilation** | Evaluating a BEM program and producing its output file. |
| **Compiler** | The program that evaluates BEM source code and writes the result. |
| **Output** | The bit stream produced by a BEM program. |
| **Bit stream** | The ordered sequence of bits being constructed. |
| **Output cursor** | The current position in the output bit stream. |
| **Binding** | A named association between an identifier and a value. |
| **Reassignable binding** | A typed binding whose value can be replaced. |
| **Fixed binding** | A binding declared with `const`; it cannot be reassigned. |
| **Type** | One of BEM's declared value categories: `int`, `uint`, or `bool`. |
| **Expression** | A combination of values, operators, and calls that produces a result. |
| **Expression statement** | An expression followed by a semicolon; its result can be emitted. |
| **Scope** | A part of the program in which declarations are visible. |
| **Function** | A named block of statements that accepts arguments and can return a value. |
| **Namespace** | A name prefix used to group declarations. |
| **Module** | A BEM source file loaded through `import`. |
| **Include** | A statement that executes another source file or loads a binary input file. |
| **Bit** | A binary digit, either zero or one. |
| **Byte** | A group of eight bits. |
| **Endianness** | The byte order used when a multi-byte integer is written or read. |
| **Region** | A named section of output whose recorded offset and size are measured in completed bytes. |
| **Offset** | The starting byte position of a region. |
| **Size** | The recorded byte length of a region or the current output position, depending on the `size` form. |
| **Binary format** | A defined organization of bits and bytes used to represent data. |
| **Machine instruction** | A binary encoding of an operation understood by a processor. |
| **Executable** | A binary file structured so an operating system can load and run it. |
| **Runtime** | The environment in which a generated program executes. BEM itself has no runtime. |

:::

## Installation {#installation}

The BEM compiler is a small static executable designed to remain lightweight.

You can obtain the source code from the [BEM GitHub repository](https://github.com/waxodium/bem).

For additional information, see the [README](https://github.com/waxodium/bem/blob/master/README).

### Building from Source {#building-from-source}

Building BEM from source requires the following tools:

| Tool | Purpose |
|:---|:---|
| [Zig](https://ziglang.org/) | Compiles the BEM compiler. |
| [just](https://github.com/casey/just) | Runs the build recipe. |
| [UPX](https://upx.github.io/) | Compresses the resulting executable. |

Once these dependencies are installed, clone the repository and run the build recipe:

```sh:example-01.sh
git clone --depth 1 https://github.com/waxodium/bem.git
cd bem
just
```

The provided `just` recipe handles the build process.

## Command-Line Interface {#command-line-interface}

The BEM compiler is invoked using a command followed by its arguments.

```sh:example-02.sh
Usage: bem <command> [<args>]

Compiler Commands:
    build           Compile entry file; discover imports automatically
    compile         Compile entry file; use only explicitly supplied dependencies
    token           Dump Lexer tokens from source code
    uncomment       Remove comments from BEM source (keeps TODO)

General Commands:
    version         Display version and exit
    help            Display help and exit
```

### Compiler Commands {#compiler-commands}

| Command | Description |
|:---|:---|
| `build` | Compiles an entry file and discovers its imports automatically. |
| `compile` | Compiles an entry file using only explicitly supplied dependencies. Imported modules must be supplied on the command line. |
| `token` | Dumps lexer tokens from a BEM source file. |
| `uncomment` | Removes comments from BEM source while keeping TODO comments. |

### General Commands {#general-commands}

| Command | Description |
|:---|:---|
| `version` | Displays the compiler version and exits. |
| `help` | Displays command usage and exits. |

BEM does not provide a command-line flag for selecting the output filename. If the entry file has no `output` declaration, the compiler appends `.bin` to the source path. For example, `hello.bem` produces `hello.bem.bin` by default.

To select another path, use an `output` statement in the entry file. It must be the first statement in that file, and only one output declaration is allowed. It is normally rejected inside a block or namespace. There is one parser edge case: if a namespace is the first top-level statement in the entry file, an `output` statement directly inside that namespace is accepted but ignored; the compiler uses the default `.bin` output path. Output declarations in included or imported files are ignored:

```bem:example-01.bem
output "custom.bin";
```

`build` discovers imported `.bem` modules automatically. `compile` does not discover missing imports: supply the entry file and every imported module explicitly. Supplied module paths are matched by canonical file identity, so argument order does not determine import resolution. Use `bem version` to display the compiler version. A successful command exits with status `0`. Compilation failures, including an explicit `abort(...)`, exit with status `1`. Command-line usage errors and file-access or command setup errors exit with status `2`.

### Compilation Failures {#compilation-failures}

A compilation failure prevents the compiler from writing a successful output file. Errors can occur while reading source, resolving declarations, evaluating expressions, loading dependencies, or constructing output.

| Error | Typical cause |
|:---|:---|
| Unterminated string | A string literal has no closing quote. |
| Unknown escape | A string contains an unsupported escape sequence. |
| Unexpected token | A token cannot appear in the current expression or statement. |
| Unknown type | A declaration uses a type other than `int`, `uint`, or `bool`. |
| Duplicate declaration | A name is reused in the current or an enclosing scope. |
| Assignment to constant | Code attempts to reassign a fixed binding. |
| Undefined binding | A binding is used before it is visible or does not exist. |
| Undefined function | A function name cannot be resolved. |
| Wrong argument count | A call supplies a different number of arguments than the function declares. |
| Division by zero | An arithmetic expression divides by zero. |
| Invalid shift count | A shift count is outside the range 0 through 63. |
| Negative repeat count | A `repeat` statement receives a negative count. |
| Duplicate region | A region name is recorded more than once in a pass. |
| Unknown region | A region reference remains unresolved after pass 0. |
| No active input | `readbit()` or an input helper is used before loading a binary file. |
| Execution limit | Function recursion or loop execution exceeds its compiler limit. |

### Names and Diagnostics {#names-and-diagnostics}

Keywords are interpreted by statement position rather than being globally reserved. Their spellings can be used for declarations, but a keyword at the beginning of a statement may be parsed as syntax instead of as a name. In expression position, a keyword-named declaration can be referenced in many cases. `true` and `false` are always boolean literals in expressions.

Source-associated diagnostics normally include the source path, line, and column. File and command-line errors may not have a source location. Two current diagnostic limitations are documented in [Implementation Notes and Unsupported Features](#implementation-notes).

## Hello, World! {#hello-world}

The first program constructs a file containing a short message.

Create `hello.bem`:

```bem:hello.bem
output "hello.bin";

"Hello, World!";
```

Compile it:

```sh:example-03.sh
bem build hello.bem
```

BEM does not print the message to the terminal. The standalone string expression emits each character as eight bits, and the compiler writes the resulting bytes to `hello.bin`.

Inspect the file with `xxd`:

```sh:example-04.sh
$ xxd hello.bin
00000000: 4865 6c6c 6f2c 2057 6f72 6c64 21     Hello, World!
```

The output contains byte positions, hexadecimal byte values, and their printable character representations. For example, `48` is the hexadecimal representation of `H`, and `65` represents `e`.

The output is simply binary data. BEM does not interpret it as text, executable code, or any particular file format. That interpretation belongs to whichever program eventually reads the file.

### But can BEM build a real program? {#real-program}

Yes.

BEM does not provide operating-system functionality out of the box, but it can construct files that use it.

An executable must follow a format recognized by its operating system and contain machine instructions that its processor can execute. A Linux executable for x86-64, for example, uses the ELF file format.

These structures are binary data. BEM can construct them using its expressions, bit-stream operations, functions, regions, and reusable libraries. The operating system and processor do not need to know that BEM produced the file.

The repository's older example files may use syntax that is not supported by the current compiler. Verify an example against the current compiler before treating it as a working program.

The rest of this manual introduces the language features used to organize these construction processes.

## Comments {#comments}

Comments provide explanations inside source code without affecting program execution. BEM supports single-line and multi-line comments.

```bem:example-02.bem
// Single-line comment

/*
   Multi-line comment
*/
```

A single-line comment begins with `//` and continues until the end of the line.

A multi-line comment begins with `/*` and ends with `*/`. It can span multiple lines, but multi-line comments cannot be nested.

Whitespace, including newlines, separates tokens but does not terminate statements. Semicolons terminate simple statements. Identifiers begin with an ASCII letter or underscore and may contain ASCII letters, digits, and underscores. Keywords are recognized by the parser rather than reserved by the lexer; `true` and `false` are parsed as boolean literals.

## Bindings {#bindings}

Bindings associate names with values during compilation. They let you reuse calculated values without repeating expressions.

```bem:example-03.bem
int headerSize = 16;

bits(32, headerSize);
```

Here, `headerSize` identifies an integer value. The declaration does not allocate space in the generated file. The standalone `bits()` call creates a 32-bit result, which is emitted as an expression statement.

BEM has three declared value types:

| Type | Description |
|:---|:---|
| `int` | A 64-bit signed integer. |
| `uint` | A 64-bit unsigned integer. |
| `bool` | A boolean value, either `true` or `false`. |

BEM does not provide byte, bytes, array, pointer, floating-point, structure, or user-defined value types. Binary data is constructed through the output bit stream rather than stored in a general-purpose byte-array value.

BEM has no mutation. A reassignable binding can be given a new value, but values are not modified in place. Bindings are either reassignable or fixed.

### Reassignable Bindings {#rebindable}

A reassignable binding is declared by writing its type followed by its name. An initializer is optional.

```bem:example-04.bem
int count = 1;
uint flags = 0x80;
bool enabled = true;

int position;
bool ready;
```

An uninitialized binding begins with the zero value of its declared type.

The value associated with a reassignable binding can later be replaced:

```bem:example-05.bem
int count = 3;
count = 4;
count += 1;
```

Reassignment replaces the value associated with `count`. Compound assignment performs an operation and assigns its result back to the binding.

### Fixed Bindings {#unrebindable}

A fixed binding is declared with `const`. Its type annotation is optional; when omitted, the compiler infers the type from the initializer.

```bem:example-06.bem
const name = 0x42454D;
const headerSize: int = 64;
const magic = 0x464C457F;
```

A fixed binding cannot be reassigned. Attempting to assign a new value to it is an error.

Fixed bindings are useful for values that should remain consistent throughout compilation, such as file signatures, format identifiers, instruction constants, and predefined sizes.

**Related Sections:** [Type Annotations](#type-annotations), [Scopes](#scopes)

## Type Annotations {#type-annotations}

Type annotations describe the kind of value a declaration or parameter accepts.

For reassignable bindings, the type comes before the identifier:

```bem:example-07.bem
int count = 10;
uint flags = 0x0F;
bool enabled = true;
```

For constants, the optional type comes after the identifier, separated by a colon:

```bem:example-08.bem
const size: int = 64;
const enabled: bool = true;
```

When a constant's type is omitted, BEM infers it from the initial value. Function parameters use the same type names before their identifiers:

```bem:example-09.bem
fn add(int left, int right) {
    return left + right;
}
```

BEM's integer types are 64-bit. A type annotation does not specify the number of bits emitted to the output. For example, declaring `uint version` does not automatically write eight bytes. It only declares a value.

Use `bits(width, value)` when a value must be emitted with an explicit bit width:

```bem:example-10.bem
uint version = 1;
bits(16, version);
```

The declaration defines a value; the expression statement emits its selected-width representation.

Functions infer their return types automatically. Explicit return type annotations are not supported.

**Related Sections:** [Bindings](#bindings), [Integer Conversions](#integer-conversions), [Functions](#functions)

## Integer Conversions {#integer-conversions}

BEM performs implicit conversions when a value is stored in a typed binding, assigned to a typed binding, or passed to a typed function parameter. There is no explicit cast operator.

The declared integer types are always 64 bits. Conversion to `int` keeps the low 64 bits and interprets the result as signed. Conversion to `uint` keeps the low 64 bits and interprets the result as unsigned. Conversion to `bool` produces `false` for zero and `true` for any nonzero value.

| Destination type | Conversion |
|:---|:---|
| `int` | Keep the low 64 bits and interpret them as signed. |
| `uint` | Keep the low 64 bits and interpret them as unsigned. |
| `bool` | Zero becomes `false`; nonzero becomes `true`. |

```bem:example-11.bem
int signedValue = 0xFFFFFFFFFFFFFFFFu; // -1
uint unsignedValue = -1;               // 18446744073709551615
bool enabled = 7;                       // true
```

Untyped constants preserve the type, width, and signedness of their initializer. A typed constant applies the same conversion as a typed reassignable binding.

Integer literals also carry a width derived from their spelling. That literal width affects standalone emission and participates in expression type selection. It does not change the declared width of `int` or `uint` bindings.

**Related Sections:** [Type Annotations](#type-annotations), [Bindings](#bindings), [Functions](#functions), [Expressions and Operators](#expressions-and-operators)

## String Literals {#string-literals}

String literals are written between double quotation marks:

```bem:example-12.bem
"ABC";
```

A `b` prefix is also accepted:

```bem:example-13.bem
b"ABC";
```

The prefix must be adjacent to the opening quotation mark. `b"ABC"` and `"ABC"` are identical to the compiler. Both emit the literal bytes when used as standalone expression statements. The prefix is a visual marker for binary or byte-oriented text; it does not introduce a separate type.

A string literal is not a value. It cannot be stored in a binding, passed as a function argument, compared, concatenated, or used as an ordinary expression. It is accepted only in these contexts:

- As a standalone expression statement, where each source byte is emitted as eight bits.
- As the region-name argument to `offset` or `size`.
- As a path literal in an `include` or `import` statement.
- As the path argument to the entry file's `output` statement.

For example:

```bem:example-14.bem
"DATA";                    // Emits four bytes.

const start = offset("data");
const length = size("data");

include "header.bem";
include("input.bin");
import { encode } from "encoder.bem";
```

Using a string literal in another expression context is an evaluation error. In particular, `size("DATA")` refers to a region named `DATA`; it does not return the length of the text.

String contents are copied from the source as raw bytes. BEM does not validate or convert the source as UTF-8. Escape sequences each produce one byte:

| Escape | Meaning |
|:---|:---|
| `\n` | Line feed (`0x0A`) |
| `\r` | Carriage return (`0x0D`) |
| `\t` | Horizontal tab (`0x09`) |
| `\0` | NUL byte (`0x00`) |
| `\\` | Backslash (`0x5C`) |
| `\"` | Double quotation mark (`0x22`) |

An unescaped newline or carriage return is not permitted inside a literal. Unsupported escapes and unterminated strings are lexical errors.

## Expressions and Operators {#expressions-and-operators}

Expressions calculate values. When an expression appears as a standalone statement, its result can also be emitted to the output bit stream. This distinction is central to BEM: using a value in a calculation does not emit it, while writing the expression as a statement does.

```bem:example-15.bem
const headerSize = 64;
const tableSize = 3 * 16;

bits(16, headerSize);
bits(16, tableSize);
```

The constants are calculated values. The two standalone `bits()` calls emit their results.

### Integer Literals and Identifiers {#integer-literals-and-identifiers}

Integer literals support decimal, hexadecimal, binary, and octal notation:

```bem:example-16.bem
42;
0x2A;
0b0010_1010;
0o52;
```

A leading zero does not make a decimal literal octal. `007` is decimal seven. Prefixes are case-insensitive. An optional `u` or `U` suffix marks a literal as unsigned.

Underscores are ignored within the digit sequence. They may appear between digits, repeatedly, or at the end; at least one valid digit must still follow the base prefix.

```bem:example-17.bem
const mask = 0xFF_FF_00_00;
const flags = 0b0000_1111;
const maximum = 0xFFFF_FFFF_FFFF_FFFFu;
```

Integer literals carry a width based on their spelling:

| Literal form | Initial width |
|:---|:---|
| Decimal | 8 bits |
| Binary | Number of binary digits |
| Octal | Three times the number of octal digits |
| Hexadecimal | Four times the number of hexadecimal digits |

Leading zeroes count toward the width. Underscores do not. The calculated width is capped at 64 bits.

A standalone integer literal emits its value using this width:

```bem:example-18.bem
0x43;       // 8 bits
0b101;      // 3 bits
0x1234;     // 16 bits
42;         // 8 bits
```

The width and signedness are properties of the literal. Unsuffixed literals are signed. Append `u` to make a literal unsigned.

For non-decimal literals, the bit pattern is interpreted as signed when no unsigned suffix is present. For example, `0xFF` represents `-1`, while `0xFFu` represents `255`. The same rule applies to binary and octal literals. Decimal literals are 8-bit signed values, so values above 255 wrap to their low byte: `300` evaluates as `44`, and `1000` evaluates as `-24`.

Decimal literals without a suffix must not exceed the maximum signed 64-bit integer. Decimal literals with `u`, and non-decimal literals with or without `u`, may contain values up to the maximum unsigned 64-bit integer. A calculated literal width above 64 is capped at 64 bits. Invalid digits, out-of-range values, and identifier characters immediately following a literal are errors.

Identifiers begin with an ASCII letter or underscore and may contain ASCII letters, digits, and underscores. `true` and `false` are boolean literals in expression position. A standalone boolean emits one bit: `1` for `true` and `0` for `false`.

Keywords are interpreted by the parser according to their position. Their spellings are not universally reserved and can be used as declaration names, but a keyword at the start of a statement may be parsed as that statement form. `true` and `false` remain boolean literals in expressions, even if declarations use those names.

### Arithmetic Operators {#arithmetic-operators}

Arithmetic operators perform calculations on integer and boolean values:

| Operator | Operation |
|:---:|:---|
| `+` | Addition |
| `-` | Subtraction |
| `*` | Multiplication |
| `/` | Division |
| `%` | Remainder |

Binary arithmetic selects a common width and signedness from its operands. The common width is the greater operand width. If both operands are signed, the result is signed; if both are unsigned, the result is unsigned. For mixed signedness, the wider operand determines signedness; if widths are equal, the common type is unsigned. Operands are converted to that common type before the operation.

Arithmetic addition, subtraction, and multiplication wrap to the common width. Division truncates toward zero. Remainder has the sign of the dividend. Division or remainder by zero is an error. Signed division of the minimum signed value by `-1` reports integer overflow.

```bem:example-19.bem
const sum = 10 + 5;
const difference = 10 - 5;
const product = 10 * 5;
const quotient = 10 / 5;
const remainder = 10 % 3;
```

Boolean values participate in integer operations as signed 64-bit zero or one. A boolean result is still one bit when emitted directly.

### Integer Width and Emission {#integer-width-and-emission}

Integer values carry a width from 0 through 64 bits and a signedness. Untyped constants preserve these properties. Typed `int` and `uint` bindings are 64-bit; typed `bool` bindings are one bit.

A standalone integer expression emits its value using its resulting width. A width of zero emits no bits. Emission is most-significant-bit first. Use `bits(width, value)` when the output field needs a width independent of the expression's natural width.

Shift operations use the left operand's width and signedness. Shift counts must be between 0 and 63. Right shift is arithmetic for signed values and logical for unsigned values.

### Comparison Operators {#comparison-operators}

Comparison operators produce one-bit boolean values:

| Operator | Meaning |
|:---:|:---|
| `==` | Equal |
| `!=` | Not equal |
| `<` | Less than |
| `>` | Greater than |
| `<=` | Less than or equal |
| `>=` | Greater than or equal |

```bem:example-20.bem
const isValid = version == 1;
const hasPayload = payloadSize > 0;
```

The operands are converted to a common integer type using the same width and signedness rules as arithmetic operations.

### Logical Operators {#logical-operators}

Logical operators are `&&`, `||`, and unary `!`. AND and OR use short-circuit evaluation. Zero and `false` are false; nonzero integers and `true` are true. Logical operations produce boolean results.

```bem:example-21.bem
if (headerOk && payloadSize > 0) {
    "VALID";
}
```

### Bitwise Operators {#bitwise-operators}

Bitwise operators operate on the bits of integer values:

| Operator | Operation |
|:---:|:---|
| `&` | Bitwise AND |
| `|` | Bitwise OR |
| `^` | Bitwise XOR |
| `~` | Bitwise complement |
| `<<` | Left shift |
| `>>` | Right shift |

```bem:example-22.bem
const readWrite = 0b1100 | 0b0010;
const readOnly = readWrite & 0b1100;
const changed = readWrite ^ 0b0100;
const highByte = 0x12 << 24;
```

Unary `+`, `-`, and `~` preserve the operand's width and signedness. Shift counts outside 0 through 63 are errors. Left shift discards bits beyond the left operand's width. Right shift is arithmetic for signed values and logical for unsigned values.

### Operator Precedence {#operator-precedence}

Operators are listed from lowest to highest precedence:

| Precedence | Operators |
|:---:|:---|
| 1 | `||` |
| 2 | `&&` |
| 3 | `|` |
| 4 | `^` |
| 5 | `&` |
| 6 | `==` `!=` |
| 7 | `<` `>` `<=` `>=` |
| 8 | `<<` `>>` |
| 9 | `+` `-` |
| 10 | `*` `/` `%` |
| 11 | Unary `!` `~` `+` `-` |
| 12 | Primary expressions, names, and calls |

Binary operators at the same precedence level are grouped from left to right. Parentheses make grouping explicit:

```bem:example-23.bem
const total = (headerSize + entrySize) * entryCount;
```

Reassignable bindings support compound assignment:

```bem:example-24.bem
int mask = 0x0F;
mask <<= 4;
mask |= 0x03;
mask &= 0xFF;
```

The supported operators are `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, and `>>=`. Assignment operators are statements, not expressions.

**Related Sections:** [Bindings](#bindings), [Type Annotations](#type-annotations), [Integer Conversions](#integer-conversions), [Control Flow](#control-flow)

## Scopes {#scopes}

A scope determines where bindings and declarations are available. Blocks, branches, loops, regions, and function bodies introduce scopes for declarations.

### Global Scope {#global-scope}

The entry program's top-level scope contains its global declarations. Global bindings become visible after their declaration. Function declarations are collected during parsing, so a function can be called before its textual definition.

A declaration cannot reuse a name that is already visible in the same or an enclosing scope. BEM does not allow shadowing. Sibling blocks may each declare the same local name because neither declaration is visible in the other block.

```bem:example-25.bem
int count = 1;

increment();
bits(8, count);

fn increment() {
    count += 1;
}
```

The function can access `count` when it is called. Function lookup is dynamic: a call scope is nested under the caller's active scope, so a function can see caller-local bindings that are visible at the time of the call. Functions do not capture a lexical environment or form escaping closures.

### Local Scope {#local-scope}

A block `{ ... }` creates a local scope. The following constructs also introduce scopes:

| Construct | Scope |
|:---|:---|
| Block | Statements inside the block |
| `if` and `else` branch | The selected branch body |
| `repeat` | Loop body |
| `while` | Loop body |
| `for` | Initializer, condition, step, and body |
| `region` | Region body |
| Function | Parameters and function body |

An inner scope can access visible bindings from its caller or enclosing active scope. It can reassign an outer reassignable binding. Fixed bindings cannot be reassigned.

```bem:example-26.bem
int count = 1;

{
    count = 2;
    int localValue = 3;
}

bits(8, count);
// localValue is not visible here.
```

The declaration of `localValue` ends with its block. The assignment to `count` replaces the existing outer binding.

BEM does not allow shadowing. A declaration cannot reuse a name visible in the current or an enclosing scope. This rule applies to parameters and declarations in nested blocks as well. Two sibling blocks may use the same name.

The `for` initializer, condition, and step use the loop scope. Each iteration executes the body in a nested scope beneath that loop scope. Declarations made in the body are therefore not visible to the step or condition. A function's call scope is dynamically nested under the caller, rather than being a closure over the function's source location.

Namespaces are name prefixes, not runtime scopes. See [Namespaces](#namespaces) for qualified-name lookup.

**Related Sections:** [Functions](#functions), [Control Flow](#control-flow), [Namespaces](#namespaces)

## Functions {#functions}

Functions are named blocks of code that can be called from other parts of a program. They are declared with `fn`.

```bem:example-27.bem
fn add(int left, int right) {
    return left + right;
}
```

Each parameter has a declared type. Arguments are converted to the corresponding parameter types, and a call with the wrong number of arguments is an error. Parameters receive values; reassigning a parameter does not change a binding in the caller.

A function executes only when called. Declaring it does not execute its body. Function declarations are registered during parsing, so a function can be called before its definition appears in the source. At top level, duplicate function declarations are rejected. A definition inside a nested block or function body can replace the active function definition; the last parsed definition is used for calls. Recursive calls are supported, subject to the compiler's call-depth limit.

### Function Calls {#function-calls}

Call a function by writing its name followed by arguments in parentheses:

```bem:example-28.bem
const result = add(10, 20);
```

Arguments are supplied in the order of the function's parameters.

### Return Values {#return-values}

A function returns a value with `return`:

```bem:example-29.bem
fn square(int value) {
    return value * value;
}

const result = square(4);
```

Functions infer their return types automatically. Explicit return type annotations are not supported. A function that reaches its end, or executes `return;`, produces integer zero with zero emission width. A `return` at the top level ends program execution. Return values are not coerced to a declared return type because BEM has no return-type annotations.

### Functions and Output {#functions-and-output}

A function can emit output through standalone expressions in its body:

```bem:example-30.bem
fn emitMagic() {
    "ELF";
}

emitMagic();
```

The body emits the three characters. A function call used as a standalone expression statement also emits its returned value when that value has a nonzero emission width. A function with no explicit return value returns a zero-width integer, so the call adds no bits.

### Value Semantics {#value-semantics}

Function arguments and return values are values. BEM has no reference types, pointers, or aggregate byte-sequence values. Reassigning a parameter replaces the parameter's value and does not reassign the caller's binding. Function calls use dynamic scope: a function can resolve bindings from the caller's active scope. A function does not capture the local scope in which it was declared.

### Exported Functions {#exported-functions}

A function declared without `export` is private to its module. Use `export` to make it available to other modules:

```bem:example-31.bem
export fn add(int left, int right) {
    return left + right;
}
```

Exported functions are covered in the [Modules](#modules) section. A function remembers the namespace in which it was declared for unqualified name lookup, but its call scope is dynamically nested under the caller.

**Related Sections:** [Type Annotations](#type-annotations), [Integer Conversions](#integer-conversions), [Scopes](#scopes), [Modules](#modules)

## Control Flow {#control-flow}

Control flow determines which statements execute during compilation.

Conditions select between construction paths, while loops generate repeated output. These features are useful when a binary layout depends on calculated values, optional fields, version numbers, or repeated records.

### Conditional Statements {#conditional-statements}

Use `if`, `else if`, and `else` to select a block based on a condition.

```bem:example-32.bem
if (x > 0) {
    bits(8, 1);
} else if (x == 0) {
    bits(8, 0);
} else {
    bits(8, 2);
}
```

Only the selected branch executes. Each branch has its own scope.

Conditions in `if` statements must evaluate to an integer or boolean.

Zero and `false` are false. Any nonzero integer and `true` are true.

```bem:example-33.bem
int count = 1;

if (count) {
    "Nonzero";
}
```

A boolean expression can also be used as a condition.

### Repeat Loops {#repeat-loops}

`repeat` executes a block a specified number of times.

```bem:example-34.bem
repeat 4 {
    bits(8, 0xFF);
}
```

This writes four bytes, each containing `0xFF`.

The count expression is evaluated before the loop begins. It must produce a non-negative integer.

Use `repeat` when the number of iterations is already known before entering the loop. It is useful for generating fixed-size tables, reserved fields, repeated patterns, and sequences of records.

### While Loops {#while-loops}

A `while` loop continues as long as its condition is true.

```bem:example-35.bem
int i = 0;

while (i < 4) {
    bits(8, i);
    i = i + 1;
}
```

The condition is evaluated before each iteration. When it becomes false, execution continues after the loop.

Conditions in `while` statements must evaluate to an integer or boolean. Zero and `false` are false; any nonzero integer and `true` are true. 

Use a `while` loop when the number of iterations depends on a value that changes during execution.

### For Loops {#for-loops}

A `for` loop combines initialization, a condition, and an optional step. Its initializer can be a typed variable declaration or an assignment. The step, when present, must be an assignment statement; an arbitrary expression is not accepted.

```bem:example-36.bem
for (int i = 0; i < 4; i += 1) {
    bits(8, i);
}
```

The initializer executes once. The condition is checked before each iteration, and the assignment step executes after each iteration.

The initializer, condition, and step use the loop scope. Each iteration's body runs in a nested scope, so declarations made in the body are not visible in the condition or step.

The condition must evaluate to an integer or boolean. Zero and `false` are false; any nonzero integer and `true` are true. 

The initializer can be omitted. In that case, the loop does not declare or initialize a variable; it uses the condition and step with the names already available in the surrounding scope. The condition and step can also be omitted. For example, `i + 1` is not a valid step; use `i += 1` or `i = i + 1`.

```bem:example-37.bem
int i = 0;

for (; i < 4; i += 1) {
    bits(8, i);
}
```

BEM does not provide `break` or `continue`. Loop execution is subject to the compiler's execution limit.

**Related Sections:** [Expressions and Operators](#expressions-and-operators), [Integer Conversions](#integer-conversions), [Scopes](#scopes)

## Building Binary Output {#building-binary-output}

Building binary output is the central purpose of BEM. The compiler constructs one output bit stream and writes its completed contents to the selected file. The language's output model is bit-oriented. BEM does not define a built-in byte-array type or a separate byte-oriented writing interface.

### Understanding Binary Data {#understanding-binary-data}

A bit has one of two values: `0` or `1`. Eight bits form one byte. For example:

```text:example-01.txt
01000001
```

This is one byte, `0x41`, which represents `A` in ASCII.

Binary formats define how their bits and bytes are organized. A format might specify a signature, version field, payload offset, and payload data. BEM does not automatically know what those fields mean. You describe their layout and emit the corresponding values.

### Output File {#output-file}

Use `output` to select the destination file:

```bem:example-38.bem
output "out.bin";
```

The output declaration belongs in the entry source file and must appear first. An included source file cannot select or replace the output path. If no explicit output path is supplied, the compiler appends `.bin` to the entry source path. For example, `hello.bem` produces `hello.bem.bin`.

### Writing Values {#writing-values}

A standalone expression statement emits its result. Integer literals emit using their literal width; string literals emit each character as eight bits; booleans emit one bit. The `bits(width, value)` intrinsic creates an integer result with an explicit emission width.

```bem:example-39.bem
output "fields.bin";

0x41;                 // 8 bits
"BC";                 // 16 bits
true;                 // 1 bit
bits(12, 0xABC);       // 12 bits
```

The result of an expression used only inside an initializer is calculated but not emitted:

```bem:example-40.bem
const total = 3 * 16;  // no output
bits(16, total);      // emits 16 bits
```

### Writing Bits {#writing-bits}

The `bits(width, value)` intrinsic creates a value carrying the requested emission width. As a standalone expression, it emits that many bits, most-significant-bit first.

```bem:example-41.bem
bits(3, 0b101);
bits(5, 0b11010);
```

The two expressions combine into one byte. The first supplies the high three bits; the second supplies the following five bits. Width must be between 0 and 64. A width of zero emits nothing. BEM does not insert alignment between ordinary expression statements.

The requested width controls direct emission; it does not mask the numeric value when the value is created. For example:

```bem:example-42.bem
const value = bits(3, 0xFF);
bits(8, value);
```

The second expression emits `0xFF`, and `value == 7` is false. Arithmetic and comparisons follow the normal value conversion rules described in [Expressions and Operators](#expressions-and-operators).

### Output Position {#output-position}

The compiler tracks the current output cursor in bits and retains the output's high-water mark. The `bittell()` intrinsic reports the absolute bit position, including pending bits. The `seekbits(position)` intrinsic sets the absolute output bit position.

```bem:example-43.bem
bits(8, 0x41);
const position = bittell();
seekbits(0);
bits(8, 0x42);
```

Moving forward creates zero-filled output. Moving backward positions subsequent output at the requested location and overwrites existing output without reducing the high-water mark. Seeking affects pending bits according to the direction and byte boundary. A forward seek within the same byte preserves the pending accumulator and zero-extends the skipped bit positions. A backward seek discards pending bits. A forward seek past the current byte commits the pending partial byte, padding its remaining low-order positions with zeroes, before advancing.

The output is finalized by padding any remaining low-order positions of the last partial byte with zeroes. For example, emitting five bits `10101` produces the byte `0xA8`. The `size()` intrinsic reports completed output bytes and does not count pending bits.

### Working with Regions {#working-with-regions}

A region marks a named section of output. BEM records its starting byte position and size when the region closes.

```bem:example-44.bem
region header {
    "HI";
}

bits(8, offset(header));
bits(8, size(header));
```

`offset(name)` returns a region's starting byte position. `size(name)` returns its recorded size in bytes. Region boundaries are byte-aligned, and pending bits are committed when entering and leaving a region. Regions can be nested; region names must be unique within a pass.

Regions are useful when one part of a file refers to another part. For example, a header can contain the offset and size of a payload that appears later:

```bem:example-45.bem
bits(32, offset(payload));
bits(32, size(payload));

region payload {
    "DATA";
}
```

The values can be resolved through multi-pass compilation.

### Multi-Pass Compilation {#multi-pass-compilation}

Some binary layouts contain values that depend on positions or sizes not known until later in the output. BEM executes the program in multiple passes to resolve these references.

Each pass starts with a fresh output stream, executes the source again, and records the regions it encounters. The compiler compares the region tables between passes: region count, name, offset, size, and table order must match. The output bytes themselves are not compared. At least two passes run, including when the program declares no regions. Compilation stops when the region layout is stable or after eight passes.

If the layout does not stabilize within eight passes, the compiler reports a warning and writes the eighth pass output. This warning does not fail compilation. Each pass reconstructs the output; BEM does not patch an earlier output buffer in place. A compilation error prevents a successful output write.

## Builtin Reference {#builtin-reference}

This section documents the operations provided directly by the BEM compiler. It does not describe functions supplied by source libraries. The compiler-provided operations are `bits`, `bittell`, `seekbits`, `readbit`, `offset`, `size`, and `abort`.

### `bits(width, value)` {#bits}

Creates an integer value with the requested emission width. The width must be between 0 and 64. The result is unsigned and carries the requested width. Constructing the value does not mask its numeric value to that width, including when the requested width is zero. The width controls how many bits are emitted when the value is emitted directly. Comparisons can observe the full value, and re-emitting it through a wider `bits()` call can expose bits above the original width. Arithmetic with an unsigned operand applies the normal common-width conversion and masking rules. A zero-width operand uses the evaluator's 64-bit signed fallback when participating in arithmetic.

```bem:example-46.bem
const value = bits(3, 0xFF);
bits(8, value); // Emits 0xFF.
```

Here, `value == 7` is false.

### `bittell()` {#bittell}

Returns the current output cursor position in bits, including pending bits in the partial-byte accumulator. The result is a signed 64-bit integer. Used as a standalone expression statement, the result is emitted as eight bytes.

```bem:example-47.bem
const bitPosition = bittell();
```

### `seekbits(position)` {#seekbits}

Moves the output cursor to an absolute bit position. The position must be non-negative. Moving forward within the same byte preserves pending bits and zero-extends the skipped positions. Moving forward past the current byte commits the pending partial byte with zero padding. Moving backward discards pending bits. The intrinsic returns the new bit position as a signed 64-bit integer.

```bem:example-48.bem
const newPosition = seekbits(128); // Stores the result without emitting it.
seekbits(128);                       // Emits the returned position as 8 bytes.
```

### `readbit(position)` {#readbit}

Reads one bit from the active input buffer at an absolute bit position. The active input is established by a binary include statement:

```bem:example-49.bem
include("flags.bin");

const first = readbit(0);
const second = readbit(1);
```

Bits are read most-significant-bit first within each byte. The result is a signed 64-bit integer: `0` or `1` for a position inside the input, and `-1` when the position is outside the input. The operation does not advance an input cursor. Calling it before loading an input file is an error. Used as a standalone expression statement, the result is emitted as eight bytes.

### `offset(name)` {#offset}

Returns the byte offset of a named region. The argument can be a region identifier or a string containing the region name. The result is a signed 64-bit integer. Used as a standalone expression statement, the result is emitted as eight bytes.

```bem:example-50.bem
const start = offset(payload);
const otherStart = offset("payload");
```

An unknown region returns zero in pass 0. In later passes, an unknown region is an error. The current implementation can print a garbled region name for this error when the argument is a string literal; this is a diagnostic bug.

### `size()` and `size(name)` {#size}

`size()` returns the current completed output byte position. `size(regionName)` or `size("regionName")` returns the recorded region size in bytes. The forms `size(0)` and `size(-1)` also return the current completed output byte position. The result is a signed 64-bit integer. Used as a standalone expression statement, the result is emitted as eight bytes.

An unknown region returns zero in pass 0. In later passes, an unknown region is an error. The current implementation can print a garbled region name for this error when the argument is a string literal; this is a diagnostic bug.

### `abort(code)` {#abort}

Stops compilation with an error identified by the supplied integer code. The code appears in the diagnostic; it is not used as the process exit status. `abort()` never returns and emits no value.

```bem:example-51.bem
if (version != 1) {
    abort(1);
}
```

Use `abort()` when a program detects an invalid configuration or unsupported format condition.

### Region Behavior {#region-builtins}

A region is declared with `region name { ... }`. The compiler records its byte offset and size for use by `offset(name)` and `size(name)`.

```bem:example-52.bem
region payload {
    "DATA";
}

const payloadStart = offset(payload);
const payloadSize = size(payload);
```

Entering and leaving a region commits any pending partial byte, so region offsets and sizes are measured in completed bytes. A region's size is the difference between the completed byte position at exit and its recorded offset. Regions may be nested; the inner region is recorded before the outer region closes. Region names are global to the region table and must be unique within a pass, even when declarations appear in different blocks. Declaring the same region more than once, such as from a loop that executes repeatedly, is an error. Conditional region declarations can make the region table differ between passes and prevent convergence.

### Compilation Limits {#compilation-control}

The compiler enforces limits to prevent unbounded compile-time execution and excessive layout state:

| Limit | Maximum |
|:---|---:|
| Nested function-call depth | 128 |
| Loop-body executions per pass | 100,000,000 |
| Regions recorded per pass | 256 |
| Compilation passes | 8 |

Exceeding the function-call or loop-execution limit fails compilation. The pass limit is handled by the layout-convergence behavior described above.

## Namespaces {#namespaces}

A namespace groups related declarations under a shared name. Declare one with `as`:

```bem:example-53.bem
as Math {
    fn add(int left, int right) {
        return left + right;
    }

    const name = 0x42454D;
}
```

Top-level declarations inside the namespace receive its name as a prefix. Access them using dot notation:

```bem:example-54.bem
const sum = Math.add(2, 3);
bits(24, Math.name);
```

A namespace is a name prefix, not an object. It does not create a runtime value or a separate output buffer. Its purpose is to organize declarations and avoid naming collisions. Namespaces can be nested.

Namespace declarations execute at their position in the source and share the enclosing program context. Declarations inside nested blocks remain local to those blocks.

**Related Sections:** [Modules](#modules)

## Modules {#modules}

A module is a `.bem` file loaded with `import`.

Modules organize reusable functions and constants into separate source files. Only exported declarations are visible to importing files. Other declarations remain private to their module.

A module can expose a small public interface while keeping its internal implementation separate. For example, a binary-format module might export functions for writing headers while keeping helper functions and internal constants private.

### Module Visibility {#module-visibility}

`export` makes a function or constant publicly accessible to other modules. It can also precede a namespace declaration (`export as Name { ... }`), which exports all functions, constants, and nested namespace members in that namespace. Declarations without `export` remain private unless included by an exported namespace.

```bem:example-55.bem
const internalValue = 10;

export const publicValue = 20;

fn helper() {
    return internalValue;
}

export fn calculate() {
    return helper() + publicValue;
}
```

The exported declarations can access private declarations in their own module. A module does not need to expose every helper or internal value to its users.

Imported functions are registered during parsing and can be called before the import statement's textual position. Imported constants are bound only when the import statement executes, in the scope where it appears. An import inside a block or function therefore binds its constants in that local scope; the module is evaluated in its isolated context each time the import is reached.

### Exporting Declarations {#exporting-declarations}

A module can export functions and constants. An exported namespace declaration can expose all of its members at once.

Create a file named `hello.bem`:

```bem:hello.bem
export fn hello() {
    "Hello, World!\n";
}
```

The `hello` function is available to other modules because it is exported.

A module can also export constants:

```bem:math.bem
export const base = 10;

fn double(int value) {
    return value * 2;
}

export fn calculate(int value) {
    return double(value) + base;
}
```

Here, `base` and `calculate` are public declarations. `double` remains private, but the exported function can still call it because private declarations remain accessible inside their own module.

### Importing Declarations {#importing-declarations}

Use `import` to bring exported declarations into the current scope.

```bem:main.bem
output "hello.bin";

import { hello } from "./hello.bem";

hello();
```

The import makes the exported `hello` function available to the importing file.

You can import multiple declarations from one module:

```bem:example-56.bem
import { calculate, base } from "./math.bem";
```

An import only makes the requested exported declarations available. Private declarations cannot be imported directly. An import list cannot contain duplicate items, and qualified and unqualified items cannot be mixed in the same list.

Importing does not make every declaration inside the module part of the importing scope. Only the declarations selected by the import are made available.

### Import Aliases {#import-aliases}

Different modules may export declarations with the same name.

Use `as` to assign an alias and avoid naming conflicts. For a qualified import, the alias replaces the common root namespace:

```bem:example-57.bem
import { value } as A from "./moduleA.bem";
import { value } as B from "./moduleB.bem";

bits(8, A.value);
bits(8, B.value);
```

The aliases provide namespaces for the imported declarations. For example, `import { Codec.encode } as X from "codec.bem";` exposes the member as `X.encode`; it does not expose `Codec`.

This is useful when working with multiple libraries that expose similar names. For example, two architecture modules might both export a function named `encode`. An alias allows both declarations to be used without creating a naming conflict.

### Re-exporting Declarations {#re-exporting-declarations}

A module can import functions and expose them through its own interface. Imported functions retain their exported status and can be re-exported. Imported constants are runtime bindings rather than export declarations; to expose one, declare a new exported constant initialized from the imported value. This allows a module to provide a smaller public interface over several internal modules.

For example, consider a module that combines declarations from other modules:

```bem:binary.bem
import { magic } from "./header.bem";
import { encode } from "./encoder.bem";

export const fileMagic = magic;

export fn writeInstruction(int instruction) {
    encode(instruction);
}
```

The module exposes `fileMagic` and `writeInstruction` to importing files without requiring them to import the underlying modules directly.

A module can also be imported more than once, provided the imported names do not collide in the receiving scope.

Importing two declarations with the same unqualified name into one scope is an error.

### Module Output {#module-output}

A module's top-level statements execute in an isolated context.

Any output produced there is discarded and is not passed to the importing file. A module executes with an isolated output buffer, region table, scope, input state, and return state. Its output is discarded. Functions are registered for use by the importing program; they do not become closures over the module's execution scope.

This allows modules to contain top-level code without unintentionally adding bytes to the importer's output.

Imported functions retain the namespace prefix under which they were declared, but BEM functions do not capture a lexical environment. Function calls use dynamic scope and resolve bindings through the active caller scope. Unqualified lookup tries the exact name, then the declaration namespace and its parent namespace prefixes.

Modules can import other modules. Circular module imports are errors.

Importing a module provides access to its exported declarations, not its emitted output. 

**Related Sections:** [Namespaces](#namespaces), [Functions](#functions), [Includes](#includes)

## Includes {#includes}

`include` has two statement forms. One executes another BEM source file in the current compilation context; the other loads a binary file as the active input buffer.

### Statement Includes {#statement-includes}

Use the source form to execute another BEM source file:

```bem:example-58.bem
include "header.bem";
```

The included file is parsed and its statements execute as part of the current program. Its output contributes to the same output bit stream, and declarations become available after the include. The included file cannot select or replace the entry file's output path.

Source inclusion is useful for shared declarations and source fragments that should participate in the same output construction process. It executes at the include site, shares the current output stream and scope, and introduces declarations into that scope. Its path must be a string literal. Paths are resolved relative to the source file containing the include; if that candidate does not exist, the compiler retries the supplied path relative to the process working directory. The same path-resolution rule applies to binary input includes and imports. Import paths must end in `.bem` (case-insensitive); filesystem lookup itself remains case-sensitive on Linux. Top-level source includes participate in dependency discovery. An include containing executable statements is executed when reached; a top-level include containing declarations only may be pruned when none of those declarations are needed. Includes inside namespaces are loaded when execution reaches them. Declarations from a source include, including functions, become available only when the `include` statement executes. A function cannot be called before that point; doing so can fail with `undefined function`. A circular include is an error.

### Binary Input Includes {#binary-input-includes}

Binary input uses parentheses:

```bem:example-59.bem
include("image.bin");
```

This is a statement, not an expression. It loads the file as the active input resource for `readbit`. It does not return bytes, emit output, or produce a value, and it cannot be assigned to a binding. Its argument must be a string literal.

A later binary include replaces the active input buffer. The `readbit()` intrinsic inspects that active buffer. The input buffer is reset at the beginning of each compilation pass, so the program must include the file again on every pass before reading it. If a program needs information from several files, it must read the required data from one file before loading the next.

The parenthesized form loads raw input regardless of the filename extension; it does not compile a `.bem` file as a module. Only `import` loads a BEM module. The string argument is a path literal, not an expression.

### Import and Include {#import-and-include}

`import` and `include` serve different purposes.

| Form | Purpose | Context |
|:---|:---|:---|
| `include "file.bem";` | Execute source as part of the current program. | Shares the current output and declaration context. |
| `include("file.bin");` | Load a binary file for input operations. | Replaces the active input buffer. |
| `import { name } from "module.bem";` | Load selected exported declarations. | Evaluates the module in an isolated context. |

Use source inclusion when another source file should participate directly in the current output construction. Use binary inclusion when a file must be inspected or copied. Use modules when a library should expose a defined interface while keeping other declarations private.

**Related Sections:** [Modules](#modules), [Building Binary Output](#building-binary-output), [Builtin Reference](#builtin-reference)

## Implementation Notes and Unsupported Features {#implementation-notes}

This section distinguishes current compiler behavior from features that may appear in older examples or drafts. The current compiler accepts only the language described in this manual.

### Expression statements and builtin return values {#expression-statements-and-builtin-return-values}

A standalone expression statement emits its result. This applies to integer expressions, booleans, strings, sized values returned by `bits`, and function calls. Builtin calls are not exempt.

The builtins `bittell`, `seekbits`, `readbit`, `offset`, and `size` return 64-bit integers. A bare call emits that return value as eight bytes. `abort(code)` is different: it terminates compilation with an error and never returns or emits a value.

```bem:example-60.bem
bittell();                 // Emits the current bit position as 8 bytes.
int position = bittell();  // Stores it without emitting it.
```

`abort(code)` includes the supplied code in the diagnostic; the compiler process exits with its normal failure status.

### Dependency and declaration details {#dependency-and-declaration-details}

Top-level include dependency discovery and runtime inclusion are separate mechanisms. The dependency graph uses resolved path strings rather than canonical filesystem identity, so differently spelled paths to the same file may evade a static circularity check. Runtime include checks use the active include stack. Import module matching uses filesystem identity for module matching. Circular-import detection instead normalizes path strings without resolving filesystem identity. Symlinks or distinct absolute and relative spellings can therefore evade circular-import detection even though module matching recognizes the same underlying file.

The parser rejects declarations that reuse a name visible in the current or an enclosing scope. Sibling blocks can each declare the same local name. One implementation exception is nested function redefinition: a function declared inside a nested block or function body can replace the active global function definition. Top-level duplicate functions remain errors.

## Language Grammar (EBNF) {#language-grammar}

This appendix gives a formal description of the syntax accepted by the current BEM compiler. It complements the preceding sections: the grammar defines syntactic forms, while the main text defines their evaluation, typing, scope, output, and compilation behavior.

The grammar describes the parser's accepted forms, including contextual keyword handling. It does not imply that every syntactically valid expression is valid in every semantic context. In particular, string literals are accepted by the expression grammar but are only valid in the contexts described in [String Literals](#string-literals).

### Notation {#grammar-notation}

| Notation | Meaning |
|:---|:---|
| `=` | Defines a production |
| `;` | Ends a production |
| `,` | Sequence |
| `\|` | Alternative |
| `[ ... ]` | Optional item |
| `{ ... }` | Zero or more repetitions |
| `( ... )` | Grouping |
| `"..."` | Literal terminal |
| `(* ... *)` | Grammar comment |
| `? ... ?` | Special sequence describing a character class or lexical condition |

Escape notation inside quoted terminals follows the source spelling: `\\` denotes one backslash and `\"` denotes one double quote. Other quoted escapes denote the single character they name.

Keyword spellings are not separate lexer token kinds. The lexer emits each keyword spelling as an identifier token. A quoted keyword terminal such as `"if"` therefore means an identifier token whose text is exactly `if`, recognized in that position by the parser. [Contextual Keyword Rules](#contextual-keyword-rules) describes the relevant parser positions and identifier exceptions.

### 1. Lexical Elements {#grammar-lexical-elements}

#### 1.1 Whitespace and comments {#grammar-whitespace-comments}

```ebnf
whitespace = { whitespaceCharacter } ;

whitespaceCharacter = " " | "\t" | "\r" | "\n" ;

lineComment = "//" , { lineCommentCharacter } , ( "\n" | endOfFile ) ;

lineCommentCharacter = ? any byte except line feed ? ;

blockComment = "/*" , { blockCommentCharacter } , "*/" ;

blockCommentCharacter = ? any byte; the first "*/" ends the comment ? ;
```

Whitespace and comments are ignored between tokens. Block comments do not nest. An unterminated block comment is a lexical error.

#### 1.2 Identifiers {#grammar-identifiers}

```ebnf
identifier = identifierStart , { identifierContinue } ;

identifierStart = letter | "_" ;

identifierContinue = identifierStart | decimalDigit ;

letter = ? an ASCII letter: "A" through "Z" or "a" through "z" ? ;
```

Identifier tokens include all keyword spellings. There are no reserved identifier token kinds at the lexical level. Their interpretation depends on parser position.

#### 1.3 Integer literals {#grammar-integer-literals}

```ebnf
integerLiteral =
    decimalIntegerLiteral
  | hexadecimalIntegerLiteral
  | binaryIntegerLiteral
  | octalIntegerLiteral ;

decimalIntegerLiteral =
    decimalDigit , { decimalDigit | "_" } , [ "u" | "U" ] ;

hexadecimalIntegerLiteral =
    "0" , ( "x" | "X" ) , { "_" } , hexadecimalDigit ,
    { hexadecimalDigit | "_" } , [ "u" | "U" ] ;

binaryIntegerLiteral =
    "0" , ( "b" | "B" ) , { "_" } , binaryDigit ,
    { binaryDigit | "_" } , [ "u" | "U" ] ;

octalIntegerLiteral =
    "0" , ( "o" | "O" ) , { "_" } , octalDigit ,
    { octalDigit | "_" } , [ "u" | "U" ] ;

decimalDigit = ? an ASCII digit: "0" through "9" ? ;

hexadecimalDigit = decimalDigit | "a" | "b" | "c" | "d" | "e" | "f"
                 | "A" | "B" | "C" | "D" | "E" | "F" ;

binaryDigit = "0" | "1" ;

octalDigit = "0" | "1" | "2" | "3" | "4" | "5" | "6" | "7" ;
```

Lexical restrictions:

- Underscores are ignored within the digit sequence. At least one valid digit is required after a base prefix. A literal cannot begin with an underscore.
- A `u` or `U` suffix marks the literal as unsigned.
- After the optional suffix, another identifier-continuation character produces an invalid-suffix error.
- The accumulated value must fit in 64 bits. A decimal literal without an unsigned suffix must not exceed the signed 64-bit maximum. A decimal literal with an unsigned suffix, and every hexadecimal, binary, and octal literal, must not exceed the unsigned 64-bit maximum.
- Leading zeroes in decimal literals do not select another base. Decimal literals are decimal regardless of leading zeroes.
- The literal width is 8 bits for decimal, the digit count for binary, three times the digit count for octal, and four times the digit count for hexadecimal. Leading zeroes count; underscores do not. A computed width greater than 64 is clamped to 64.
- Unsuffixed non-decimal literals are signed values at their literal width. The `u` suffix selects unsigned interpretation.
- A leading minus sign is a unary operator, not part of the integer-literal token. It preserves the operand's width and signedness.

#### 1.4 String literals {#grammar-string-literals}

```ebnf
stringLiteral = [ "b" ] , "\"" , { stringCharacter } , "\"" ;

stringCharacter = stringDataCharacter | escapeSequence ;

escapeSequence = "\\" , ( "n" | "r" | "t" | "0" | "\\" | "\"" ) ;

stringDataCharacter =
    ? any source byte except double quote, backslash, line feed, carriage return, and NUL ? ;
```

Lexical restrictions:

- Both `"..."` and `b"..."` produce the same string token kind. The prefix must be a lowercase `b` immediately before the opening quote.
- Supported escapes are `\n`, `\r`, `\t`, `\0`, `\\`, and `\"`.
- A literal cannot contain a raw line feed or carriage return. An unterminated string is a lexical error.
- The `b` prefix is recognized only immediately before a double quote; otherwise `b` begins an identifier.
- Source string contents are byte sequences. The compiler does not perform UTF-8 validation or character encoding.
- A string literal is not a general value. It is valid as a standalone expression statement, as a region-name argument to `offset` or `size`, and as a path in `output`, `include`, or `import`. Other expression uses are rejected during evaluation.

#### 1.5 Symbols and punctuation {#grammar-symbols}

```ebnf
assignmentOperator =
    "=" | "+=" | "-=" | "*=" | "/=" | "%="
  | "&=" | "|=" | "^=" | "<<=" | ">>=" ;

symbol =
    assignmentOperator
  | "==" | "!=" | "<=" | ">=" | "<<" | ">>" | "&&" | "||"
  | "(" | ")" | "{" | "}" | "[" | "]" | "," | ";" | ":" | "."
  | "+" | "-" | "*" | "/" | "%" | "&" | "|" | "^" | "~"
  | "<" | ">" | "!" ;
```

The lexer selects the longest matching symbol. For example, `<<=` is one token, not `<<` followed by `=`. Square brackets are tokenized but are not accepted by any current grammatical production.

#### 1.6 End of input {#grammar-end-of-input}

```ebnf
endOfFile = ? end of the source token stream ? ;
```

### 2. Program Structure {#grammar-program-structure}

```ebnf
program = { statement } , endOfFile ;
```

Any statement form can appear at the top level, including declarations, blocks, control flow, and `return`. Positional restrictions, including the entry-file `output` rule and assignment-before-declaration checks, are described in [Grammar Restrictions and Contextual Rules](#grammar-restrictions).

### 3. Declarations {#grammar-declarations}

```ebnf
constantDeclaration =
    "const" , identifier , [ ":" , type ] , "=" , expression , ";" ;

variableDeclaration =
    type , identifier , [ "=" , expression ] , ";" ;

variableDeclarationWithoutSemicolon =
    type , identifier , [ "=" , expression ] ;

functionDeclaration =
    "fn" , identifier , "(" , [ parameterList ] , ")" , block ;

parameterList = parameter , { "," , parameter } ;

parameter = type , identifier ;

type = "int" | "uint" | "bool" ;

namespaceDeclaration = "as" , identifier , "{" , { statement } , "}" ;

exportDeclaration =
    "export" ,
    ( namespaceDeclaration | functionDeclaration | constantDeclaration ) ;

importDeclaration =
    "import" , "{" , [ importItemList ] , "}"
    , [ "as" , identifier ] , "from" , stringLiteral , [ ";" ] ;

importItemList = importItem , { "," , importItem } ;

importItem = qualifiedName ;
```

Declaration restrictions:

- A constant declaration requires a name, an initializer expression, and a semicolon. Its type annotation is optional.
- A variable declaration requires a type and a name. Its initializer is optional. The semicolon is omitted only in the `for` initializer form.
- Function bodies must be blocks. A semicolon after a function body is not accepted.
- `export` accepts only a namespace, function, or constant declaration.
- Import items are qualified names. Trailing commas are not accepted. Additional import-item restrictions are described below.
- The semicolon after an import declaration is optional.
- Only `int`, `uint`, and `bool` are valid type names. Types have no width parameter.

### 4. Statements {#grammar-statements}

```ebnf
statement =
    block
  | constantDeclaration
  | variableDeclaration
  | functionDeclaration
  | exportDeclaration
  | importDeclaration
  | namespaceDeclaration
  | assignmentStatement
  | expressionStatement
  | ifStatement
  | repeatStatement
  | whileStatement
  | forStatement
  | regionDeclaration
  | outputDeclaration
  | sourceIncludeStatement
  | binaryIncludeStatement
  | returnStatement ;

block = "{" , { statement } , "}" ;

controlBody = block | statement ;
```

#### 4.1 Assignment and expression statements {#grammar-assignment-statements}

```ebnf
assignmentStatement = qualifiedName , assignmentOperator , expression , ";" ;

assignmentWithoutSemicolon = qualifiedName , assignmentOperator , expression ;

expressionStatement = expression , ";" ;
```

Assignment operators are statements, not expressions.

#### 4.2 Block statements {#grammar-block-statements}

A block is a statement and can appear wherever `statement` is allowed. A block has no terminating semicolon.

#### 4.3 Control flow {#grammar-control-flow}

```ebnf
ifStatement =
    "if" , "(" , expression , ")" , controlBody ,
    [ "else" , controlBody ] ;

repeatStatement = "repeat" , expression , controlBody ;

whileStatement = "while" , "(" , expression , ")" , controlBody ;

forStatement =
    "for" , "(" , [ forInitializer ] , ";" , [ expression ] , ";"
    , [ forStep ] , ")" , controlBody ;

forInitializer = variableDeclarationWithoutSemicolon | assignmentWithoutSemicolon ;

forStep = assignmentWithoutSemicolon ;
```

The two semicolons inside a `for` header are mandatory, including when a field is omitted. A `for` initializer is a typed variable declaration or assignment; it is not an arbitrary expression or constant declaration. A `for` step is an assignment. A `repeat` count has no surrounding parentheses. `if` and `while` conditions require parentheses. Control-flow bodies accept either a block or one statement.

#### 4.4 Regions {#grammar-regions}

```ebnf
regionDeclaration = "region" , identifier , block ;
```

A region body must be a block, not a single statement.

#### 4.5 Output {#grammar-output}

```ebnf
outputDeclaration = "output" , stringLiteral , ";" ;
```

The parser recognizes an output declaration only when the token after `output` is a string literal. Placement restrictions are described in section 7.3.

#### 4.6 Includes {#grammar-includes}

```ebnf
sourceIncludeStatement = "include" , stringLiteral , [ ";" ] ;

binaryIncludeStatement = "include" , "(" , stringLiteral , ")" , [ ";" ] ;
```

The source form executes another BEM source file in the current compilation context. The parenthesized form loads raw bytes as the active input resource for `readbit`. Both forms require a string literal path and accept an optional semicolon. Binary inclusion is a statement and has no value.

#### 4.7 Return {#grammar-return}

```ebnf
returnStatement = "return" , [ expression ] , ";" ;
```

The semicolon is mandatory. A return statement is accepted at top level as well as inside functions and blocks.

### 5. Expressions {#grammar-expressions}

```ebnf
expression = logicalOrExpression ;

logicalOrExpression = logicalAndExpression , { "||" , logicalAndExpression } ;

logicalAndExpression = bitwiseOrExpression , { "&&" , bitwiseOrExpression } ;

bitwiseOrExpression = bitwiseXorExpression , { "|" , bitwiseXorExpression } ;

bitwiseXorExpression = bitwiseAndExpression , { "^" , bitwiseAndExpression } ;

bitwiseAndExpression = equalityExpression , { "&" , equalityExpression } ;

equalityExpression = comparisonExpression , { ( "==" | "!=" ) , comparisonExpression } ;

comparisonExpression = shiftExpression , { ( "<" | ">" | "<=" | ">=" ) , shiftExpression } ;

shiftExpression = additiveExpression , { ( "<<" | ">>" ) , additiveExpression } ;

additiveExpression = multiplicativeExpression , { ( "+" | "-" ) , multiplicativeExpression } ;

multiplicativeExpression = unaryExpression , { ( "*" | "/" | "%" ) , unaryExpression } ;

unaryExpression = unaryOperator , unaryExpression | primaryExpression ;

unaryOperator = "!" | "~" | "+" | "-" ;

primaryExpression =
    integerLiteral
  | stringLiteral
  | booleanLiteral
  | functionCall
  | qualifiedName
  | parenthesizedExpression ;

booleanLiteral = "true" | "false" ;

parenthesizedExpression = "(" , expression , ")" ;
```

Binary operators are left-associative. Unary operators associate from right to left. The precedence order, from lowest to highest, is:

1. `||`
2. `&&`
3. `|`
4. `^`
5. `&`
6. `==` and `!=`
7. `<`, `>`, `<=`, and `>=`
8. `<<` and `>>`
9. `+` and `-`
10. `*`, `/`, and `%`
11. Unary `!`, `~`, `+`, and `-`
12. Primary expressions, calls, and parentheses

The grammar includes string literals as primary expressions because the parser accepts the token in expression position. Their permitted uses are restricted semantically; see [String Literals](#string-literals).

### 6. Names and Calls {#grammar-names-and-calls}

```ebnf
qualifiedName = identifier , { "." , identifier } ;

functionCall = qualifiedName , "(" , [ argumentList ] , ")" ;

argumentList = expression , { "," , expression } ;
```

A qualified name consists of one identifier or multiple identifiers separated by dots. The parser scans the qualified name and checks for an opening parenthesis to distinguish a call from a name expression. Calls accept zero or more comma-separated arguments. Trailing commas are not accepted.

User functions and compiler builtins use the same call syntax. The compiler-provided names are `bits`, `bittell`, `seekbits`, `readbit`, `abort`, `offset`, and `size`. Builtin arity is checked during evaluation. `size` accepts zero or one argument; the other builtins have fixed argument counts. Builtins are resolved by call name and do not introduce additional grammar productions.

`include` is not a compiler builtin function in expression position. Its two statement forms are defined in section 4.5. Standard-library functions are ordinary BEM functions and add no grammar productions.

### 7. Grammar Restrictions and Contextual Rules {#grammar-restrictions}

#### 7.1 Keyword spellings {#keyword-spellings}

The keyword table contains these twenty spellings:

```text
int  uint  bool  true  false  include  const  fn  if  else
repeat  while  for  region  output  return  import  export  as  from
```

The lexer does not reserve these spellings. Each is emitted as an identifier token. The parser checks keyword text only in specific positions. Declaration names, qualified-name components, and parameter names are accepted by identifier-reading routines without excluding keyword spellings. A spelling being accepted as a declaration name does not guarantee that it can be read as an expression name.

#### 7.2 Contextual keyword rules {#contextual-keyword-rules}

| Spelling | Parser interpretation |
|:---|:---|
| `int`, `uint`, `bool` | Type names in type positions. At statement start they select the variable-declaration branch before expression parsing. In expression positions they are ordinary identifier tokens. They may be declaration names, but at statement start they select type parsing. |
| `true`, `false` | Boolean literals at the start of a primary expression. They are checked before qualified-name parsing, so they cannot be read or called as expression names. Identifier-reading routines still accept them as declaration names or assignment targets, but such bindings cannot be read back as ordinary identifiers. |
| `const` | Starts a constant declaration at statement start or immediately after `export`. Elsewhere it is ordinary identifier text. |
| `fn` | Starts a function declaration at statement start or immediately after `export`. Elsewhere it is ordinary identifier text. |
| `if` | Starts an if statement at statement start. Elsewhere it is ordinary identifier text. |
| `else` | Recognized by the if parser after its body when the next token text is `else`. Elsewhere it is ordinary identifier text. |
| `repeat` | Starts a repeat statement at statement start. Elsewhere it is ordinary identifier text. |
| `while` | Starts a while statement at statement start. Elsewhere it is ordinary identifier text. |
| `for` | Starts a for statement at statement start. Elsewhere it is ordinary identifier text. |
| `region` | Starts a region declaration at statement start. Elsewhere it is ordinary identifier text. |
| `output` | Starts an output declaration at statement start only when followed by a string literal. Otherwise parsing falls through to ordinary name, assignment, or expression handling. If followed by a string literal, it is always treated as output syntax; an invalid position or duplicate is an error, not a fallback. |
| `include` | Starts source inclusion at statement start when followed by a string literal. Starts binary inclusion when followed by `(` and then a string literal. Otherwise it is an ordinary name or call. In expression position it is always an ordinary name or call. |
| `return` | Starts a return statement at statement start. Elsewhere it is ordinary identifier text. |
| `import` | Starts an import declaration at statement start. Elsewhere it is ordinary identifier text. |
| `export` | Starts an export declaration at statement start and then requires `as`, `fn`, or `const`. Elsewhere it is ordinary identifier text. |
| `as` | Starts a namespace declaration at statement start; also introduces an import alias after the import item list and an exported namespace after `export`. Elsewhere it is ordinary identifier text. |
| `from` | Recognized only inside an import declaration after the optional alias. Elsewhere it is ordinary identifier text. |

An `else if` chain is parsed as an `else` branch whose body begins with another `if` statement.

#### 7.3 Parser restrictions and semantic constraints {#parser-restrictions}

**Output placement.** In the entry file, an output declaration is valid only as the first top-level statement and only once. It is rejected inside an ordinary block. A parser edge case permits an output declaration directly inside a namespace when that namespace is the first top-level statement; the declaration is ignored and the default output path is used. Output declarations in included or imported files do not select the output path.

**Declarations and assignments.** Duplicate declarations of constants, variables, functions, namespaces, parameters, and imported names are rejected in the active declaration list. A declaration cannot reuse a name visible in an enclosing scope. Function parameter names must be unique. An assignment to a name that is declared later as a variable or constant in the same body is rejected during parsing. Assigning to a constant, reading an undefined variable, calling an undefined function, and calling a function with the wrong number of arguments are evaluation errors. Nested function redefinition has the implementation exception described in [Dependency and Declaration Details](#dependency-and-declaration-details).

**Functions.** Arguments are evaluated and coerced to declared parameter types. Recursion is limited to a maximum call depth of 128. A function that reaches its end or executes `return;` produces a zero-width integer value. A return statement is also accepted at top level.

**Imports.** Import paths must end in `.bem` (case-insensitive) and cannot contain an embedded NUL byte. Import item lists cannot repeat an item, mix qualified and unqualified items, or contain qualified items with different root namespaces. An alias cannot duplicate an already declared name. Namespace objects themselves are not importable; selected exported members are imported. A qualified import such as `import { A.B } as X` exposes `X.B`; the original root namespace is not exposed through the alias. Circular imports and missing exported members are errors. In explicit compile mode, every imported module must be supplied on the command line.

**Includes.** Source and binary include paths must be nonempty and cannot contain an embedded NUL byte. Source paths are resolved relative to the containing file, with a fallback relative to the process working directory when the relative candidate does not exist. Source inclusion is checked for circularity. Binary inclusion loads raw bytes and replaces the active input resource. `readbit` requires an input resource to have been loaded.

**Regions.** Region names are unique within a compilation pass. At most 256 regions are recorded per pass. Region boundaries flush pending partial bits. Region offsets and sizes are measured in completed bytes. Forward references use the preceding pass's region table.

**Expressions and evaluation.** Division and modulo by zero are errors. Signed division of the minimum signed value by negative one is an overflow error; signed modulo of that pair yields zero. Shift counts must be between 0 and 63. Logical `&&` and `||` short-circuit. Unary `!` and comparisons produce boolean values. A repeat count cannot be negative. Loop-body executions are limited per pass. Arithmetic width, signedness propagation, integer masking, and emission are defined in the main text, not by additional grammar productions.

#### 7.4 Semicolon summary {#semicolon-summary}

| Form | Semicolon rule |
|:---|:---|
| Constant declaration | Required |
| Variable declaration in statement position | Required |
| Assignment statement | Required |
| Expression statement | Required |
| Output declaration | Required |
| Return statement | Required |
| Both separators in a `for` header | Required |
| Import declaration | Optional |
| Source include statement | Optional |
| Binary include statement | Optional |
| Exported constant declaration | Required, as for a constant declaration |
| Block, function, namespace, region, if, repeat, while, and for statements | No semicolon after the closing brace or body; an export of a function or namespace follows the same rule |

#### 7.5 Names that are not syntax {#names-that-are-not-syntax}

Compiler builtins are resolved from call expressions and do not add keyword or expression productions. Standard-library names are ordinary user code and are not part of the language grammar. The two include forms are distinct statements and must not be treated as a single construct.

### 8. Behavior Not Fully Specified by the Grammar {#grammar-unspecified-behavior}

The grammar defines accepted syntax. It cannot, by itself, specify every implementation detail. The following behaviors require separate semantic rules and should not be inferred from the productions:

- **Minimum signed integer negation.** Unary negation preserves the operand's width and signedness. The exact result or diagnostic when negating the minimum signed value at a width boundary must be taken from the compiler implementation; it is not determined by the grammar.
- **Zero-width arithmetic.** `bits(0, value)` retains the supplied numeric value but emits no bits when emitted directly. When a zero-width value participates in arithmetic, the evaluator treats its width as 64 bits and its signedness as signed for the operation. This fallback does not change the value's original emission width or unsigned flag when it is emitted directly or inspected outside that operation.
- **Declaration-only include pruning.** A top-level source include containing declarations only may be pruned when none of its declarations are required. The exact conditions under which an unused included file is still parsed, and whether errors or other compile-time effects in a pruned file are observed, are implementation behavior rather than grammar. Do not assume that an unused include is equivalent to an unconditional runtime execution.
- **Namespace and dynamic-scope lookup collisions.** Functions retain the namespace prefix of their declaration, while calls use a dynamic caller scope. Unqualified lookup considers the exact name and declaration namespace prefixes as well as active caller bindings. The precise precedence when a caller-local name collides with a declaration-namespace name is not fully expressed by this grammar and must be treated as an implementation-specific lookup rule.

These points are separated from syntax intentionally. They should be specified from the current compiler's evaluation code before being presented as normative language rules.


## Constructing a Real Executable {#real-executable}

The first Hello World example produced a file containing text, not a program the operating system could execute.

To build an executable, BEM must construct the structures expected by the target platform. This brings together the concepts introduced throughout the manual.

A real executable is not simply a sequence of machine instructions. It is a binary file organized according to a format that tells the operating system how to load and execute it.

For Linux on x86-64, that format is ELF.

### Understanding the Executable {#understanding-the-executable}

An ELF executable contains several important components:

| Component | Purpose |
|:---|:---|
| ELF header | Identifies the file as an ELF binary and describes its general properties. |
| Program headers | Describe the segments that the operating system needs to load. |
| Machine instructions | Contain the operations that the processor executes. |
| Data | Contains values and other information used by the program. |

These components occupy specific positions in the file. Their sizes, offsets, and required properties must agree with the format specification.

This is why binary construction requires more than writing the correct values. Those values must also be placed in the correct locations.

### Constructing the Binary Layout {#constructing-the-binary-layout}

BEM provides the operations needed to build such a layout.

| Operation | Use |
|:---|:---|
| Standalone string expressions | Emit signatures and fixed byte sequences. |
| `bits(width, value)` | Emit numeric fields with an explicit bit width. |
| `seekbits` | Position the output cursor at a bit position. |
| `region` | Identify sections of output. |
| `offset` and `size` | Resolve layout-dependent values. |
| Functions | Organize reusable structures. |

An ELF header contains a fixed signature and several fields describing the executable. Those fields can be constructed individually using BEM's output operations.

As the executable becomes more complex, functions and modules can organize the construction process into reusable components.

### Constructing Machine Instructions {#constructing-machine-instructions}

The processor does not execute the source code of a BEM program. It executes machine instructions represented by bytes in the generated executable.

For x86-64, instructions have binary encodings defined by the processor architecture.

An instruction such as a register-to-register move is not represented by the word `mov` in the executable. It is represented by its corresponding instruction encoding.

BEM can construct these encodings directly using integer expressions, `bits()`, and output-position operations. Higher-level functions can then provide convenient interfaces for constructing instructions.

For example, an instruction library can expose operations such as:

```bem:example-61.bem
mov(rax, rbx);
add(rax, rcx);
ret();
```

These are library functions, not BEM language builtins. They are abstractions over the actual binary encodings and ultimately write machine-instruction bytes into the output.

This is one way BEM can be built upon layer by layer without losing access to its low-level foundation.

### Interacting with the Operating System {#interacting-with-the-operating-system}

Machine instructions alone do not provide operating-system services.

An executable that needs to write text to a terminal must communicate with the operating system using an interface supported by its target platform.

On Linux, this can be done through system calls. The executable must construct the appropriate instructions and provide the required arguments according to the operating system's calling convention.

BEM does not provide these services automatically. The generated machine instructions and executable structures must describe the desired behavior.

This is why the real executable example differs from the initial Hello World example.

The initial example constructs a file containing bytes. The executable example constructs a file that the operating system can load and whose instructions can interact with the system.

### Building in Layers {#building-in-layers}

The process can be organized into reusable layers:

| Layer | Responsibility |
|:---|:---|
| Binary encoding | Constructs individual fields, bytes, and bit sequences. |
| Executable format | Defines structures required by the target operating system, such as ELF headers. |
| Architecture encoding | Constructs machine instructions for the target processor. |
| Operating-system interface | Handles instructions and conventions for communicating with the operating system. |
| Higher-level interfaces | Provides convenient functions for common instructions and structures. |

Each layer builds upon the previous one.

A programmer can begin with direct output operations and gradually introduce functions, namespaces, and modules to organize increasingly complex binary structures.

The result is still an ordinary binary file, independent of the BEM compiler once generated.

The repository's older example files may use syntax that is not supported by the current compiler. Verify an example against the current compiler before treating it as a working program.

**Related Sections:** [Builtin Reference](#builtin-reference), [Modules](#modules)

